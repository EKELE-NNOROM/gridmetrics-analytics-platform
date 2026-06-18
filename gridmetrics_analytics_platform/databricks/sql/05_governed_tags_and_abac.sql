-- =============================================================================
-- 05_governed_tags_and_abac.sql
-- Purpose: Governed tags + ABAC policies that enforce tags at query time
-- Run:     After 01, before dbt build
-- Requires: Account admin; MANAGE on gridmetrics_dev; Runtime 16.4+ for policies
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Governed tags
-- -----------------------------------------------------------------------------

CREATE GOVERNED TAG project
  DESCRIPTION 'GridMetrics project identifier'
  VALUES ('gridmetrics');

CREATE GOVERNED TAG environment
  DESCRIPTION 'Deployment environment'
  VALUES ('dev', 'prod');

CREATE GOVERNED TAG layer
  DESCRIPTION 'Medallion architecture layer'
  VALUES ('bronze', 'silver', 'gold', 'semantic');

CREATE GOVERNED TAG certification
  DESCRIPTION 'Data certification status'
  VALUES ('certified', 'candidate');

CREATE GOVERNED TAG certification_scope
  DESCRIPTION 'Scope of official reporting assets'
  VALUES ('official_reporting');

CREATE GOVERNED TAG business_facing
  DESCRIPTION 'Whether assets are intended for business users'
  VALUES ('true', 'false');

CREATE GOVERNED TAG owner
  DESCRIPTION 'Owning team for the asset'
  VALUES ('analytics_engineering', 'data_engineering', 'analytics_platform_admins');

CREATE GOVERNED TAG domain
  DESCRIPTION 'Business domain'
  VALUES ('sales', 'customer', 'operations');

CREATE GOVERNED TAG data_product
  DESCRIPTION 'Data product grouping'
  VALUES ('revenue_analytics', 'customer_analytics', 'device_reliability');

CREATE GOVERNED TAG pii
  DESCRIPTION 'PII classification; restricted triggers column mask'
  VALUES ('false', 'restricted');

CREATE GOVERNED TAG metric
  DESCRIPTION 'Published semantic metric name'
  VALUES ('total_revenue', 'gross_margin');

CREATE GOVERNED TAG business_definition
  DESCRIPTION 'Canonical business definition key for a metric'
  VALUES ('completed_order_revenue', 'completed_order_margin');

CREATE GOVERNED TAG policy_anchor
  DESCRIPTION 'Anchor column for ABAC row-filter policies'
  VALUES ('true');

-- -----------------------------------------------------------------------------
-- 2. Schema REVOKEs — layer=bronze/silver; analysts cannot write Gold/Semantic
-- -----------------------------------------------------------------------------

REVOKE USE SCHEMA ON SCHEMA gridmetrics_dev.bronze FROM `bi_analysts`;
REVOKE USE SCHEMA ON SCHEMA gridmetrics_dev.silver FROM `bi_analysts`;
REVOKE SELECT ON SCHEMA gridmetrics_dev.bronze FROM `bi_analysts`;
REVOKE SELECT ON SCHEMA gridmetrics_dev.silver FROM `bi_analysts`;
REVOKE MODIFY ON SCHEMA gridmetrics_dev.gold FROM `bi_analysts`;
REVOKE MODIFY ON SCHEMA gridmetrics_dev.semantic FROM `bi_analysts`;

-- -----------------------------------------------------------------------------
-- 3. ABAC row-filter policies for bi_analysts
--    Template: WHEN <tag condition> blocks all rows via deny_all_rows()
--    Requires policy_anchor=true on a key column (set in dbt post_hook)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION gridmetrics_dev.gold.deny_all_rows(val STRING)
RETURN FALSE;

-- layer
CREATE OR REPLACE POLICY enforce_layer_bronze ON CATALOG gridmetrics_dev
ROW FILTER gridmetrics_dev.gold.deny_all_rows TO `bi_analysts` FOR TABLES
WHEN has_tag_value('layer', 'bronze')
MATCH COLUMNS has_tag_value('policy_anchor', 'true') AS anchor USING COLUMNS (anchor);

CREATE OR REPLACE POLICY enforce_layer_silver ON CATALOG gridmetrics_dev
ROW FILTER gridmetrics_dev.gold.deny_all_rows TO `bi_analysts` FOR TABLES
WHEN has_tag_value('layer', 'silver')
MATCH COLUMNS has_tag_value('policy_anchor', 'true') AS anchor USING COLUMNS (anchor);

-- certification
CREATE OR REPLACE POLICY enforce_certification_candidate ON CATALOG gridmetrics_dev
ROW FILTER gridmetrics_dev.gold.deny_all_rows TO `bi_analysts` FOR TABLES
WHEN has_tag_value('certification', 'candidate')
MATCH COLUMNS has_tag_value('policy_anchor', 'true') AS anchor USING COLUMNS (anchor);

CREATE OR REPLACE POLICY enforce_certification_certified_only ON CATALOG gridmetrics_dev
ROW FILTER gridmetrics_dev.gold.deny_all_rows TO `bi_analysts` FOR TABLES
WHEN has_tag_value('layer', 'gold') AND NOT has_tag_value('certification', 'certified')
MATCH COLUMNS has_tag_value('policy_anchor', 'true') AS anchor USING COLUMNS (anchor);

-- business_facing + data_product
CREATE OR REPLACE POLICY enforce_business_facing_false ON CATALOG gridmetrics_dev
ROW FILTER gridmetrics_dev.gold.deny_all_rows TO `bi_analysts` FOR TABLES
WHEN has_tag_value('business_facing', 'false')
MATCH COLUMNS has_tag_value('policy_anchor', 'true') AS anchor USING COLUMNS (anchor);

CREATE OR REPLACE POLICY enforce_data_product_required ON CATALOG gridmetrics_dev
ROW FILTER gridmetrics_dev.gold.deny_all_rows TO `bi_analysts` FOR TABLES
WHEN has_tag_value('layer', 'gold') AND NOT has_tag('data_product')
MATCH COLUMNS has_tag_value('policy_anchor', 'true') AS anchor USING COLUMNS (anchor);

-- domain: governed tag + table tags in dbt post_hooks (no ABAC for bi_analysts)

-- -----------------------------------------------------------------------------
-- 4. ABAC column mask — pii = restricted
-- -----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION gridmetrics_dev.gold.mask_sensitive_string(val STRING)
RETURN CASE
  WHEN is_account_group_member('pii_authorized')
    OR is_account_group_member('analytics_engineering') THEN val
  ELSE '***'
END;

CREATE OR REPLACE POLICY enforce_pii_restricted_columns ON CATALOG gridmetrics_dev
COLUMN MASK gridmetrics_dev.gold.mask_sensitive_string
TO `All account users` EXCEPT `analytics_engineering`, `pii_authorized`
FOR TABLES
MATCH COLUMNS has_tag_value('pii', 'restricted') AS pii_col
ON COLUMN pii_col;

-- -----------------------------------------------------------------------------
-- 5. Post-run: Catalog → Govern → Governed Tags → ASSIGN → analytics_engineering
-- -----------------------------------------------------------------------------
