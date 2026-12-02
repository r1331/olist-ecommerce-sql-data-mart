# Project Documentation: Olist E-Commerce SQL Data Mart

## 1. About 
The project takes raw, messy CSV files from a Brazilian e-commerce platform (Olist) from Kaggle and turns them into an organized and reliable database using **MySQL**. 
Instead of cleaning data manually, all the data cleaning, business calculations, and performance tuning is done directly inside SQL to create a data-mart then Power BI is used to connect to the final SQL views to render a executive dashboard.

---

## 2. Data-Mart Architecture

* **Fact Tables :**
  * `olist_orders`: Tracks every order's lifecycle—when it was placed, approved, shipped, and delivered.
  * `olist_order_items`: Tracks each order item, including the item price and shipping cost.
  * `olist_order_payments`: Tracks customers payment methods(credit card, boleto, installments, and payment amount).
* **Dimension Tables :**
  * `olist_customers`: Stores customer details such as (city and state) and links multiple orders back to the (`customer_unique_id`).
  * `olist_products`: Stores product details like category name, weight, and size.
  * `olist_product_category_translation`: Translates the Portuguese product category names into English.

---

## 3. Step-by-Step Guide to the SQL Scripts

### Script 1: `01_setup_and_load.sql` (Building & Loading the Database)
* **About:** Creates the database from scratch, builds all 6 tables with Primary and Foreign Keys, and loads over 100,000 rows from CSV files in seconds.
* **Approach I Used:**
  * **Repeatable (`DROP DATABASE IF EXISTS`):** To avoid getting duplicate data or errors.
  * **Safe Truncation (`SET FOREIGN_KEY_CHECKS`):** To avoid errors this temporarily turns off foreign keys to empty tables cleanly, then turns them back on before loading new data.
  * **Fixing Blank Dates (`@` variables + `NULLIF`):** The CSV files contains blank values and to handle this approach is used and proper null values are assigned to the data. 

### Script 2: `02_analytical_views.sql`
To create consolidated reports (**Views**) are used for this.

1. **`clean_orders_view` (The Foundation):**
   * **About:** Filters out `canceled` and `unavailable` orders and totals up item prices per order.
   * **Reasoning:** All other views read from this single clean view so every report uses the exact same revenue numbers.
2. **`vw_monthly_growth_revenue` (Sales Trends):**
   * **About:** Groups sales by month and uses the `LAG()` window function to compare each month against the previous month.
   * **Reasoning:** Assuming Late 2016 was a soft launch period with only `$10.90` in December sales. Comparing `$10.90` to `$120,098` in January 2017 created a misleading **1.1 million percent** jump which flattened the rest of the graph. Filtering out 2016 in this specific view keeps the trend line readable while keeping 2016 orders intact for all time totals.
3. **`vw_customer_rfm` & `vw_customer_segments_report` (Customer Segmentation):**
   * **About:** Scores every customer on **Recency** (how recently they bought), **Frequency** (how many orders they placed), and **Monetary** (how much they spent).
   * **Reasoning:** Exploratory checks showed **96.96%** of customers only ever bought once. Standard quartile splitting (`NTILE`) would randomly put any one-time buyers into top VIP buckets. Using custom `CASE` rules (`1`, `2`, `3`, `4+` orders) ensures only true repeat buyers get top loyalty scores.
4. **`vw_logistics_performance` (Shipping Delays):**
   * **About:** Calculates average delivery days by state and measures how often packages arrive after the estimated delivery date.
5. **`vw_category_revenue_share` (Top Products):**
   * **About:** Joins orders, items, products, and English translations to rank every product category by total revenue and percentage share of those categories.

### Script 3: `03_optimization_and_automation.sql` (Speed & Automation)
* **Composite Index (`idx_orders_status_purchase_ts`):**
  * **About:** Creates a quick-lookup index on `order_status` and `order_purchase_timestamp`.
  * **Reasoning:** Without an index, MySQL takes longer time in the orders table to filter delivered orders. Using `EXPLAIN`, we can check that this index cuts down the rows scanned and speeds up view execution.
* **Stored Procedure (`sp_get_state_performance_report`):**
  * **About:** When you run `CALL sp_get_state_performance_report('SP');`, it automatically returns two reports for São Paulo: overall state KPIs and the top 5 product categories in that state.

---

## 4. How Power BI Connects to This
* Power BI connects directly to the `vw_*` views created in MySQL
* No complex formulas (DAX) are therefore required in Power BI as MySQL has already done heavy-calculation for growth rates, customer segments, and late-delivery percentages.
