-- =============================================================================
-- 04_pii_access_controls.sql
-- Purpose: Grants that complement ABAC tag policies in 05
-- Run:     After 01, 05, and dbt build
-- =============================================================================
--
-- Tag policies in 05 enforce layer, certification, business_facing, data_product,
-- domain, and pii at query time. This script grants schema access so those
-- policies are the gate, plus PII-specific table/view rules.

-- Analysts can query Gold/Semantic; ABAC blocks non-certified / wrong-layer assets
GRANT SELECT ON SCHEMA gridmetrics_dev.gold TO `bi_analysts`;
GRANT SELECT ON SCHEMA gridmetrics_dev.semantic TO `bi_analysts`;

-- pii=restricted: block base table; use analyst-safe view (no customer_name column)
REVOKE SELECT ON TABLE gridmetrics_dev.gold.dim_customer FROM `bi_analysts`;
GRANT SELECT ON VIEW gridmetrics_dev.gold.dim_customer_analyst TO `bi_analysts`;

GRANT SELECT ON TABLE gridmetrics_dev.gold.dim_customer TO `analytics_engineering`;
GRANT SELECT ON TABLE gridmetrics_dev.gold.dim_customer TO `pii_authorized`;

-- Optional: after 02_certified_assets.sql
-- GRANT SELECT ON VIEW gridmetrics_dev.semantic.metric_total_revenue TO `bi_analysts`;

-- Verification as bi_analysts:
--   SELECT * FROM gold.fct_sales;              -- OK (certification=certified)
--   SELECT * FROM silver.stg_sales_orders;     -- blocked (layer=silver policy)
--   SELECT customer_name FROM gold.dim_customer; -- blocked (REVOKE + mask)
--   SELECT * FROM gold.dim_customer_analyst;   -- OK
