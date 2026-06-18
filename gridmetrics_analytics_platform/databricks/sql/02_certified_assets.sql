-- Certified assets in Unity Catalog.
-- Unity Catalog does not require a special table type called "certified".
-- A common implementation is to use governed tags, table comments, owners, and permissions.

ALTER TABLE gridmetrics_dev.gold.fct_sales
SET TAGS (
  'certification' = 'certified',
  'data_product' = 'revenue_analytics',
  'domain' = 'sales',
  'owner' = 'analytics_engineering',
  'pii' = 'false'
);

COMMENT ON TABLE gridmetrics_dev.gold.fct_sales IS
'CERTIFIED: Official sales fact table for completed orders, revenue, product cost, and gross margin. Use this table for financial and commercial reporting.';

ALTER TABLE gridmetrics_dev.gold.dim_customer
SET TAGS (
  'certification' = 'certified',
  'data_product' = 'customer_analytics',
  'domain' = 'customer',
  'owner' = 'analytics_engineering',
  'pii' = 'restricted'
);

COMMENT ON TABLE gridmetrics_dev.gold.dim_customer IS
'CERTIFIED: Official customer dimension for analytics. PII fields are masked or excluded from analyst-facing views.';

ALTER TABLE gridmetrics_dev.gold.fct_device_uptime
SET TAGS (
  'certification' = 'certified',
  'data_product' = 'device_reliability',
  'domain' = 'operations',
  'owner' = 'analytics_engineering',
  'pii' = 'false'
);

COMMENT ON TABLE gridmetrics_dev.gold.fct_device_uptime IS
'CERTIFIED: Official device uptime fact table for operational reliability analytics.';

-- Semantic metric assets can also be represented as views for BI discovery.
CREATE OR REPLACE VIEW gridmetrics_dev.semantic.metric_total_revenue
COMMENT 'CERTIFIED SEMANTIC METRIC: Total completed sales revenue. Prefer this metric or the dbt Semantic Layer over ad hoc SQL.'
AS
SELECT
  order_date,
  SUM(revenue) AS total_revenue
FROM gridmetrics_dev.gold.fct_sales
GROUP BY order_date;

ALTER VIEW gridmetrics_dev.semantic.metric_total_revenue
SET TAGS (
  'certification' = 'certified',
  'metric' = 'total_revenue',
  'owner' = 'analytics_engineering',
  'business_definition' = 'completed_order_revenue'
);
