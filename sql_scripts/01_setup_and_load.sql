drop database if exists olist_ecommerce_db;
create database olist_ecommerce_db;
use olist_ecommerce_db;

-- create relational tables (ddl) --

-- 1. customers table
create table olist_customers (
	customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix INT,
    customer_city VARCHAR(100),
    customer_state CHAR(2)
);

-- 2. orders table
CREATE TABLE olist_orders (
	order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50),
    order_status VARCHAR(50),
    order_purchase_timestamp datetime,
    order_approved_at datetime,
    order_delivered_carrier_date datetime,
    order_delivered_customer_date datetime,
    order_estimated_delivery_date datetime,
    FOREIGN KEY (customer_id) references olist_customers(customer_id)
);

-- 3. products table ( products details)
CREATE TABLE olist_products (
	product_id VARCHAR(50) PRIMARY KEY,
	product_category_name VARCHAR(100),
	product_name_lenght INT,
	product_description_lenght INT,
	product_photos_qty INT,
	product_weight_gms INT,
	product_length_cm INT,
	product_height_cm INT,
	product_width_cm INT
);

-- 4. order items table (transactional details)
CREATE TABLE olist_order_items (
	order_id VARCHAR(50),
    order_item_id INT,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    shipping_limit_date VARCHAR(50),
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2),
    PRIMARY KEY (order_id, order_item_id),
    FOREIGN KEY (order_id) references olist_orders(order_id),
	FOREIGN KEY (product_id) REFERENCES olist_products(product_id)
);

-- 5. product category translation table
CREATE TABLE olist_product_category_translation (
	product_category_name VARCHAR(100) PRIMARY KEY,
	product_category_name_english VARCHAR(100)
);

-- 6. order payments table
CREATE TABLE olist_order_payments (
	order_id VARCHAR(50),
	payment_sequential INT,
	payment_type VARCHAR(30),
	payment_installments INT,
	payment_value DECIMAL(10,2),
	PRIMARY KEY (order_id, payment_sequential),
	FOREIGN KEY (order_id) REFERENCES olist_orders(order_id)
);

-- One-time setup: allow loading local files
SET GLOBAL local_infile = 1;

-- BULK DATA INGESTION WITH NULL HANDLING (ETL) --
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE olist_order_items;
TRUNCATE TABLE olist_orders;
TRUNCATE TABLE olist_customers;
TRUNCATE TABLE olist_order_payments;
TRUNCATE TABLE olist_products;
TRUNCATE TABLE olist_product_category_translation;

SET FOREIGN_KEY_CHECKS = 1;

-- LOAD CUSTOMERS
LOAD DATA LOCAL INFILE 'C:/pj/olist ecommerce dataset/datasets/olist_customers_dataset.csv'
INTO TABLE olist_customers
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- LOAD ORDERS (make blanks in date columns into nulls)
LOAD DATA LOCAL INFILE 'C:/pj/olist ecommerce dataset/datasets/olist_orders_dataset.csv'
INTO TABLE olist_orders
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, customer_id, order_status, @order_purchase_timestamp,
@order_approved_at, @order_delivered_carrier_date,
@order_delivered_customer_date, @order_estimated_delivery_date)
SET
	order_purchase_timestamp = NULLIF(@order_purchase_timestamp, ''),
    order_approved_at = NULLIF(@order_approved_at, ''),
    order_delivered_carrier_date = NULLIF(@order_delivered_carrier_date, ''),
    order_delivered_customer_date = NULLIF(@order_delivered_customer_date, ''),
    order_estimated_delivery_date = NULLIF(@order_estimated_delivery_date, '');

-- LOAD ORDER ITEMS
LOAD DATA LOCAL INFILE 'C:/pj/olist ecommerce dataset/datasets/olist_order_items_dataset.csv'
INTO TABLE olist_order_items
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- LOAD category translation table
LOAD DATA LOCAL INFILE 'C:/pj/olist ecommerce dataset/datasets/product_category_name_translation.csv'
INTO TABLE olist_product_category_translation
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- LOAD products table
LOAD DATA LOCAL INFILE 'C:/pj/olist ecommerce dataset/datasets/olist_products_dataset.csv'
INTO TABLE olist_products
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(product_id, @cat_name, @name_len, @desc_len, @photos_qty, @weight, @length, @height, @width)
SET
	product_category_name = NULLIF(@cat_name, ''),
	product_name_lenght = NULLIF(@name_len, ''),
	product_description_lenght = NULLIF(@desc_len, ''),
	product_photos_qty = NULLIF(@photos_qty, ''),
	product_weight_gms = NULLIF(@weight, ''),
	product_length_cm = NULLIF(@length, ''),
	product_height_cm = NULLIF(@height, ''),
	product_width_cm = NULLIF(@width, '')
;

-- LOAD ORDER PAYMENTS table
LOAD DATA LOCAL INFILE 'C:/pj/olist ecommerce dataset/datasets/olist_order_payments_dataset.csv'
INTO TABLE olist_order_payments
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;


-- show warnings