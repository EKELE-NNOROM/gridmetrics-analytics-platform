-- =============================================================================
-- 02_certified_assets.sql
-- Purpose: Optional semantic view for BI discovery (not built by dbt)
-- Run:     After dbt build, if you want this extra published metric view
-- Does NOT: Tag Gold tables or build dim_customer_analyst (dbt owns those)
-- =============================================================================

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
  'business_definition' = 'completed_order_revenue',
  'business_facing' = 'true',
  'layer' = 'semantic',
  'pii' = 'false'
);

ALTER VIEW gridmetrics_dev.semantic.metric_total_revenue
ALTER COLUMN order_date SET TAGS ('policy_anchor' = 'true', 'pii' = 'false');

GRANT SELECT ON VIEW gridmetrics_dev.semantic.metric_total_revenue TO `bi_analysts`;
