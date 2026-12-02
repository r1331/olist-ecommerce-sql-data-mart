# Olist E-Commerce SQL Data Mart & Executive BI Engine

## Project Overview
An end-to-end relational e-commerce analytics data mart built in **MySQL** using the Olist Brazilian E-Commerce dataset (~100,000 orders across normalized tables). 

This project prioritizes **SQL-first engineering (~80%)** supported by **focused Power BI executive dashboard (~20%)**. All schema modeling, ETL sanitization, customer RFM segmentation, query indexing, and stored procedures are done inside MySQL so further reporting stays quick and free from front end transformation.

---

## Tech Stack & Architecture
* **Database Engine:** MySQL 8.0+
* **Database IDE & Modeling:** MySQL Workbench (DDL/DML execution, `EXPLAIN` profiling, Reverse Engineer ERD)
* **BI & Visualization:** Power BI Desktop (connected directly to SQL analytical views)
* **Version Control:** Git & GitHub

### High-Level Data Flow
1. **Ingestion & Sanitization (`01_setup_and_load.sql`):** Reproducible database creation, relational constraints, and bulk CSV ingestion using `LOAD DATA LOCAL INFILE` with `@` variables and `NULLIF()` for handling null values.
2. **Staging & Analytical Views (`02_analytical_views.sql`):** A centralized `clean_orders_view` that feeds downstream analytical views built with CTEs, window functions (`LAG`, `NTILE`, `DENSE_RANK`, `SUM() OVER`), and `CASE` logic.
3. **Optimization & Programmability (`03_optimization_and_automation.sql`):** Composite indexing, alongside a Stored Procedure (`sp_get_state_performance_report`) with parameters for on-demand state reporting.
4. **Presentation Layer:** Power BI reads pre-consolidated SQL views to provide a single page executive summary.

---

## Data Mart Architecture
The underlying schema is modeled as a normalized **relational OLTP-style schema** (with category lookup normalization), while the analytical views expose denormalized, reporting-ready structures grouped into transactional event tables/views and descriptive entities.

![Database Entity Relationship Diagram](assets/erd_schema.png)

### Fact Tables
Transactional and event-driven tables capturing measurable business activity:
* **`olist_order_items`:** Order Line item including item `price`, `freight_value`, `order_item_id`, and `shipping_limit_date`.
* **`olist_orders`:** Order lifecycle (`order_purchase_timestamp`, `order_approved_at`, `order_delivered_carrier_date`, `order_delivered_customer_date`, `order_estimated_delivery_date`) and `order_status`.
* **`olist_order_payments`:** Payment transaction records including `payment_type`, `payment_installments`, and `payment_value`.

### Dimension Tables
Descriptive tables providing business context for filtering, grouping, and segmentation:
* **`olist_customers`:** Customer records (`customer_id` per order and `customer_unique_id` per buyer) along with `customer_zip_code_prefix`, `customer_city`, and `customer_state`.
* **`olist_products`:** Products attributes (`product_category_name`, dimensions, weight, and listing metadata).
* **`olist_product_category_translation`:** Lookup dimension mapping Portuguese `product_category_name` values to `product_category_name_english`.

---

## ETL and Data Cleaning Pipeline
* **Reproducible Bulk Loading:** Used `DROP DATABASE IF EXISTS` / `CREATE DATABASE`, controlled `FOREIGN_KEY_CHECKS` during table truncation in child-to-parent order, and `LOAD DATA LOCAL INFILE` for fast, repeatable loads.
* **Empty String to`NULL` Sanitization:** Used `@` session variables and applied `NULLIF(@col, '')` during ingestion of raw csv files so blank timestamps or missing numeric product dimensions load correctly as `NULL` rather than causing type errors.
* **Order Status Filtering:** `clean_orders_view` excludes `'canceled'` and `'unavailable'` orders and aggregates line items to the `order_id` grain to prevent redundancy in script in downstream views.
* **Isolating Revenue Growth Outliers:** While `clean_orders_view` retains all valid historical orders for accurate cumulative and customer-level metrics, `vw_monthly_growth_revenue` filters out pre 2017 months (such as the `$10.90` December 2016) so a `1,101,718.99%` early-stage spike does not flatten 2017–2018 MoM trend lines.
* **Data-driven RFM Frequency:** Because exploratory checks showed **96.96%** of customers have 1 order (`2.79%` have 2 orders, `0.20%` have 3, `0.03%` have 4, and `0.05%` total have 3+), `f_score` uses explicit `CASE` buckets (`1` to `4+` orders) instead of `NTILE(4)` so one-time buyers are not misclassified as repeat VIPs.
* **Query Optimization & Stored Procedure:** Added composite index `idx_orders_status_purchase_ts` on `olist_orders(order_status, order_purchase_timestamp)` (validated via `EXPLAIN` before/after row scans) and created a parameterised store procedure `sp_get_state_performance_report(IN target_state CHAR(2))` to return state KPIs and top 5 categories on demand.

---

## Key Analytical Queries, Insights & Business Recommendations

![Power BI Executive Dashboard](assets/powerbi_executive_dashboard.pdf)

1. **Total Revenue and MoM growth trends (`vw_monthly_growth_revenue`)**
   * **Insight:** Tracks monthly delivered order volume, total revenue, prior-month revenue (`LAG()`), and MoM growth percentage across commercial operating months (`[Insert Peak Month & Revenue]`).
   * **Recommendation:** Align inventory replenishment and promotional ad spend ahead of peak demand months while investigating dips in softer months.

2. **Customer RFM Segmentation (`vw_customer_rfm` & `vw_customer_segments_report`) - Total Segment Revenue**
   * **Insight:** With **96.96%** single-order buyers, retention depends on converting first-time buyers and protecting high-value repeaters (`[ First high value segment are VIPs that have a revenue share of 402,087, have high recency and has brought twice while the next high value segment are one time buyers, have high recency and has higher revenue of 5,259,632]`).
   * **Recommendation:** Trigger targeted post-delivery incentives for *Low Frequency High Value* to drive a second purchase, and run proactive retention outreach for *At Risk High Value* customers.

3. **State Logistics Performance & Late Delivery SLA (`vw_logistics_performance`)**
   * **Insight:** Compares actual transit time against estimated delivery dates by state to highlight late delivery rates (`[AL - Alagoas has the Highest Late-Delivery with 23.93 %]`).
   * **Recommendation:** Review carrier performance in high-delay states and refine estimated delivery windows at checkout to reduce SLA misses.

4. **Product Category Revenue Share (`vw_category_revenue_share`)**
   * **Insight:** Translates categories to English (`COALESCE` with fallback) and ranks revenue concentration (`SUM() OVER ()` and `DENSE_RANK()`), showing top-performing categories (`[Health and Beauty with revenue 1.2M+ and watches and gifts with revenue 1.1M+]`).
   * **Recommendation:** Prioritize stock availability and merchandising placement for top-revenue categories while auditing low-contributing categories.

---

## Repository Structure
```text
olist-ecommerce-sql-data-mart/
├── assets/
│   ├── erd_schema.png
│   └── powerbi_executive_dashboard.png
├── datasets/
│   ├── olist_customers_dataset.csv
│   ├── olist_order_items_dataset.csv
│   ├── olist_order_payments_dataset.csv
│   ├── olist_orders_dataset.csv
│   ├── olist_products_dataset.csv
│   ├── product_category_name_translation.csv
├── docs/
│   ├── documentation.md
├── sql_scripts/
│   ├── 01_setup_and_load.sql
│   ├── data_exploration.sql
│   ├── 02_analytical_views.sql
│   └── 03_optimization_and_automation.sql
└── README.md
```

---

## How to Reproduce Locally
1. **Download Dataset:** Download the Olist E-Commerce CSV files from Kaggle and extract them to a local folder.
2. **Enable Local Infile in MySQL Workbench:** Open your connection settings -> **Connection** -> **Advanced** -> add `OPT_LOCAL_INFILE=1` under **Others**, then reconnect.
3. **Update CSV Paths:** In `sql_scripts/01_setup_and_load.sql`, replace the placeholder file paths with your local CSV directory path (using forward slashes `/`).
4. **Run SQL Scripts in Order:**
   * Execute `sql_scripts/01_setup_and_load.sql` to create the database, tables, and load data.
   * Execute `sql_scripts/02_analytical_views.sql` to create `clean_orders_view` and the analytical views.
   * Execute `sql_scripts/03_optimization_and_automation.sql` to create the composite index, inspect `EXPLAIN`, and create `sp_get_state_performance_report`.
5. **Connect Power BI (Optional):** Open Power BI Desktop, connect to your local MySQL database, select the `vw_*` views, and refresh visuals.
