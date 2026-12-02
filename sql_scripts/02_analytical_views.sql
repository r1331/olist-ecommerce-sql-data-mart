use olist_ecommerce_db;

drop index indx_customer_unique_id on olist_customers;
create index indx_customer_unique_id on olist_customers (customer_unique_id);

-- =====================================================================================
-- 1) creating main cleaned orders view excluding canceled and unavailable order status
-- =====================================================================================

create or replace view clean_orders_view as
select 
	o.order_id, 
    c.customer_unique_id, 
    c.customer_state,
	o.order_status, 
    o.order_purchase_timestamp, 
    o.order_delivered_customer_date, 
    o.order_estimated_delivery_date,
	sum(oi.price) as order_total_revenue, 
    sum(oi.freight_value) as order_total_freight,
	count(oi.order_item_id) as items_count
from olist_orders as o
join olist_customers as c on o.customer_id = c.customer_id
join olist_order_items as oi on o.order_id = oi.order_id
where o.order_status not in ('canceled', 'unavailable')
group by 
	o.order_id, c.customer_unique_id, c.customer_state, o.order_status, 
    o.order_purchase_timestamp, o.order_delivered_customer_date, o.order_estimated_delivery_date;


select distinct order_status from clean_orders_view;
/*
=========================================================================================================
2) Month over Month (MoM) analysis
finding monthly sales and growth, creating view for it
=========================================================================================================
*/

create or replace view vw_monthly_growth_revenue as
with monthly_sales as(
select 
	date_format(order_purchase_timestamp, '%Y-%m') as sales_month,
    count(distinct order_id) as total_orders,
    sum(order_total_revenue) as total_revenue
from clean_orders_view
where order_purchase_timestamp >= '2017-01-01' and order_purchase_timestamp < '2018-09-01'
group by 1
)
select
	sales_month,
    total_orders,
    total_revenue,
    lag(total_revenue) over(order by sales_month) as prev_month_revenue,
    round(
    (
    (total_revenue - lag(total_revenue) over(order by sales_month))
    /lag(total_revenue) over(order by sales_month)
    ) * 100, 2) as mom_growth_pct
from monthly_sales
order by sales_month;

select * from vw_monthly_growth_revenue;

/*
=========================================================================================================
3) customer rfm segmentation
creating customer detailed view and assigning scores acc to their recency, frequency and monetary values
=========================================================================================================
*/

 -- =================================================================
 -- checking the distribution of frequency of purchases by customers
 -- 96% of the customers are 1 time buyers, 2.7% customers purchased twice, 0.20% customers purchased thrice
 -- =================================================================
with customer_orders_frequency_details as (
select 
distinct customer_orders_frequency, 
count(customer_unique_id) as total_customers_under_this_frequency
from (
select 
	customer_unique_id,
	count(distinct order_id) as customer_orders_frequency 
from clean_orders_view 
group by customer_unique_id
) as main
group by customer_orders_frequency
)
select 
	*, 
	round((
    total_customers_under_this_frequency / 
    (select sum(total_customers_under_this_frequency) from customer_orders_frequency_details)) * 100 , 2) 
    as frequency_dist
from customer_orders_frequency_details
order by frequency_dist desc;

create or replace view vw_customer_rfm as
with customer_metrics as (
select 
    customer_unique_id,
    datediff((select max(order_purchase_timestamp) from clean_orders_view),
		max(order_purchase_timestamp)) as customer_recency_days,
    count(distinct order_id) as customer_orders_frequency,
    round(sum(order_total_revenue),2) as monetary_val_by_customers
from clean_orders_view
group by customer_unique_id
),
rfm_scores as (
select 
	*,
	ntile(4) over (order by customer_recency_days DESC) as r_score, -- higher score = lower days/ more recent
    case 
		when customer_orders_frequency = 1 then 1
        when customer_orders_frequency = 2 then 2
        when customer_orders_frequency = 3 then 3
        else 4
	end as f_score,
    ntile(4) over (order by monetary_val_by_customers ASC) as m_score
from customer_metrics
)
select
	customer_unique_id,
    customer_recency_days,
    customer_orders_frequency,
    monetary_val_by_customers,
    concat(r_score, f_score, m_score) as rfm_cell,
	case 
		-- top tier: bought recently, has 2+ orders, high spend
		when r_score >= 3 and f_score >= 2 and m_score >= 3 then 'VIPs'
        
        -- only repeat buyers 2+ orders
        when f_score >= 2 then 'Loyal repeat customers'
        
        -- bought recently, one time buyers and has spend big
        when r_score >= 3 and f_score = 1 and m_score >= 3 then 'Low frequency High Value'
        
        -- not bought recently in long time, has spend big
        when r_score <=2 and m_score >= 3 then 'At Risk High Value'
        
        -- not bought recently in long time has one order
        when r_score <= 2 and f_score = 1 then 'Low engagement'
        
        else 'Regular'
	end as customer_segments
from rfm_scores;

select * from vw_customer_rfm;
-- ================================================
-- 3.1) creating a summarize customer segment view 
-- ================================================

create or replace view vw_customer_segments_report as
select 
	customer_segments,
    count(*) as customer_count,
    round(avg(monetary_val_by_customers), 2) as avg_spend,
    round(sum(monetary_val_by_customers), 2) as total_segment_revenue
from vw_customer_rfm
group by customer_segments
order by total_segment_revenue DESC;


-- =========================================================================================================
-- 4) delivery sla and logistics performance
-- creating view for logistics performance
-- =========================================================================================================

create or replace view vw_logistics_performance as
select 
	customer_state,
    count(order_id) as delivered_orders,
    round(avg(datediff(order_delivered_customer_date, order_purchase_timestamp)), 1) as avg_delivery_days,
    round(avg(datediff(order_estimated_delivery_date, order_delivered_customer_date)), 1) as avg_days_ahead_of_estimate,
    sum(case when order_delivered_customer_date > order_estimated_delivery_date then 1 else 0 end) as total_late_orders,
    round(sum(case when order_delivered_customer_date > order_estimated_delivery_date then 1 else 0 end) 
    / count(order_id) * 100, 2) as late_dlv_pct
from clean_orders_view
where order_status = "delivered" and order_delivered_customer_date is not null
group by customer_state
order by late_dlv_pct DESC;


-- =========================================================================================================
-- 5) product category view
-- =========================================================================================================

create or replace view vw_category_revenue_share as 
with category_sales as (
select 
	coalesce(ct.product_category_name_english, p.product_category_name, 'Uncategorized') as category_english,
    count(distinct oit.order_id) as total_orders,
    count(oit.order_item_id) as total_units_sold,
    sum(oit.price) as category_revenue,
    round(avg(oit.price), 2) as avg_item_price
from olist_order_items oit
join olist_orders o on oit.order_id = o.order_id
join olist_products p on oit.product_id = p.product_id
left join olist_product_category_translation ct on p.product_category_name = ct.product_category_name
where o.order_status = 'delivered'
group by 1
)
select 
	*,
    ROUND((category_revenue/ sum(category_revenue) over())* 100, 2) as revenue_share_pct,
    dense_rank() over (order by category_revenue DESC) as revenue_rank
from category_sales;


