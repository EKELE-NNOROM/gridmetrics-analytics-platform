-- =============================================================================
-- 03_lineage_demo.sql
-- Purpose: STANDALONE DEMO ONLY — illustrates Unity Catalog lineage in the UI
-- Run:     Only for learning/demos. Do NOT run in the production pipeline.
--
-- Conflicts with:
--   - databricks/notebooks/bronze_to_silver.py  (also builds silver.stg_sales_orders)
--   - dbt models/gold/fct_sales.sql             (also builds gold.fct_sales)
--   - dbt models/semantic/metric_views.sql      (similar semantic output)
--
-- If you use dbt + the notebook, skip this file entirely.
-- =============================================================================

CREATE OR REPLACE TABLE gridmetrics_dev.silver.stg_sales_orders AS
SELECT
  CAST(order_id AS STRING) AS order_id,
  CAST(customer_id AS STRING) AS customer_id,
  CAST(product_id AS STRING) AS product_id,
  CAST(order_ts AS TIMESTAMP) AS order_ts,
  DATE(order_ts) AS order_date,
  CAST(quantity AS INT) AS quantity,
  CAST(unit_price AS DECIMAL(18,2)) AS unit_price,
  LOWER(TRIM(order_status)) AS order_status,
  CAST(ingested_at AS TIMESTAMP) AS ingested_at
FROM gridmetrics_dev.bronze.raw_sales_orders
WHERE order_id IS NOT NULL;

CREATE OR REPLACE TABLE gridmetrics_dev.gold.fct_sales AS
SELECT
  s.order_id,
  s.customer_id,
  s.product_id,
  s.order_ts,
  s.order_date,
  s.quantity,
  s.quantity * s.unit_price AS revenue,
  p.unit_cost,
  s.quantity * p.unit_cost AS product_cost,
  (s.quantity * s.unit_price) - (s.quantity * p.unit_cost) AS gross_margin
FROM gridmetrics_dev.silver.stg_sales_orders s
LEFT JOIN gridmetrics_dev.silver.stg_products p
  ON s.product_id = p.product_id
WHERE s.order_status = 'completed';

CREATE OR REPLACE VIEW gridmetrics_dev.semantic.metric_gross_margin AS
SELECT
  order_date,
  SUM(gross_margin) AS gross_margin
FROM gridmetrics_dev.gold.fct_sales
GROUP BY order_date;

-- Expected lineage in Catalog Explorer:
-- bronze.raw_sales_orders -> silver.stg_sales_orders -> gold.fct_sales -> semantic.metric_gross_margin
-- bronze.raw_products -> silver.stg_products -> gold.fct_sales -> semantic.metric_gross_margin
