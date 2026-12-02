
use olist_ecommerce_db;

-- checking query before and after indexing
explain select count(*), sum(price)
from olist_orders o
join olist_order_items oi on o.order_id = oi.order_id
where o.order_status = 'delivered'
and o.order_purchase_timestamp >= '2018-01-01';

-- creating index for frequent on the most common filters for optimization
create index idx_orders_status_purchase_ts
on olist_orders (order_status, order_purchase_timestamp);

-- ====================================================================================================
-- state level report using stored procedures which takes 2 letter state code and returns 2 results
-- first that particular state kpis and top 5 product category of that state
-- ====================================================================================================

delimiter $$

drop procedure if exists sp_get_state_performance_report$$

create procedure sp_get_state_performance_report(in target_state char(2))
begin
	-- state revenue, customer count and delivery sla summary
    select
		target_state as state_code,
        count(distinct order_id) as total_delivered_orders,
        count(distinct customer_unique_id) as unique_customers,
        round(sum(order_total_revenue), 2) as total_revenue,
        round(avg(order_total_revenue), 2) as avg_order_value,
        round(avg(datediff(order_delivered_customer_date, order_purchase_timestamp)), 1) as avg_delivery_days,
        round(
				sum(case when order_delivered_customer_date > order_estimated_delivery_date then 1 else 0 end)
                / count(order_id) * 100,
		2) as late_delivery_pct
	from clean_orders_view
	where customer_state = target_state
    and order_status = 'delivered'
    and order_delivered_customer_date is not null;
    
    -- top 5 revenue generating categories in that state
    select
		coalesce(ct.product_category_name_english, p.product_category_name, 'Uncategorized') as category_english,
        count(distinct o.order_id) as total_orders,
        round(sum(oi.price), 2) as category_revenue
	from olist_orders o
    join olist_customers c on o.customer_id = c.customer_id
    join olist_order_items oi on o.order_id = oi.order_id
    join olist_products p on oi.product_id = p.product_id
    left join olist_product_category_translation ct on p.product_category_name = ct.product_category_name
    where c.customer_state = target_state
	and o.order_status = 'delivered'
    group by 1
    order by category_revenue DESC
    limit 5;
end$$

delimiter ;

-- test and call
call sp_get_state_performance_report('SP');
call sp_get_state_performance_report('AC');