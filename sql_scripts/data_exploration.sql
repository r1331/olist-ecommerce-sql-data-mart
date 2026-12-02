/* 
exploring tables and columns
*/

select 
	table_catalog,
    table_schema,
    table_name,
    table_type
from information_schema.tables;

select 
	column_name,
    table_name,
    data_type,
    is_nullable,
    character_maximum_length
from information_schema.columns
-- where table_name = 'olist_customers'
where table_name = 'olist_order_items'
-- where table_name = 'olist_orders'
;


/*
exploring the dimensions of the data
*/

-- customers
select 
	distinct customer_state 
from olist_customers 
order by customer_state;

-- orders
select 
    distinct order_status
from olist_orders;

-- products
select
	distinct product_category_name
from olist_products;

-- category translated
select 
	p.product_category_name,
	pc. product_category_name_english
from olist_products as p
left join olist_product_category_translation as pc
on p.product_category_name = pc.product_category_name
group by p.product_category_name;




/* 
exploring the measures of the data
*/
-- customers table
select 
	count(distinct customer_state) as total_states, -- 27 states
    count(distinct customer_city) as total_cities -- 4119 cities
from olist_customers;

select 
	customer_state, 
    count(distinct customer_city) as city_count 
from olist_customers 
group by customer_state 
order by city_count desc;
-- 27 states, MG state having the highest distinct city count

select count(distinct customer_unique_id) as total_unique_customers from olist_customers; -- 96096 unique customers 

-- orders
select count(order_id) from olist_orders; -- 99441 orders placed

select count(distinct product_id) from olist_order_items; -- 32951

select count(product_id) from olist_products; -- 32951

-- order_items
select 
	sum(price) as items_revenue,
	sum(price + freight_value) as gross_revenue 
from olist_order_items as oi
join olist_orders  as o 
on oi.order_id = o.order_id
where order_status = 'delivered';


