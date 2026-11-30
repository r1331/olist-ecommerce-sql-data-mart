# Olist E-Commerce SQL Data Mart

## Project Overview
An end-to-end relational data mart built in **MySQL** using the Olist Brazilian E-Commerce dataset (~100k+ orders). All the ETL cleaning, data modeling, RFM segmentation, and performance indexing are engineered directly inside this database layer.

## Database Architecture & ERD
![Database ERD](assets/erd_schema.png)
* **Automated ETL (`init_database.sql`):** Built Reproducible ETL (Extract, Transform, Load) setup script, handled data anomalies and null values during bulk ingestion
* **Layered Analytical Views (`analytical_views.sql`):** Created a foundational `clean_orders_view` and Built high impact downstream business views such as Monthly Revenue Growth Trends(uses CTEs & LAG window functions), RFM Customer Segmentation(uses NTILE and CASE logic), Delivery SLA & Logistics performance(uses date functions and conditional aggregation), Product Category Revenue(uses coalesce, joins, dense rank)
* **Query Optimization & Automation (`optimization_and_automation.sql`):** Added composite indexing on `(order_status, order_purchase_timestamp)` for optimization, alongside a Stored Procedure (`sp_get_state_performance_report`) for on-demand regional reporting that takes 2-letter state as parameter.

## Key Business Insights


## Power BI Executive Summary
