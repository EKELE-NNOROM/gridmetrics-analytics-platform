-- Unity Catalog setup for GridMetrics.
-- This file demonstrates catalog-aligned governance: organization, ownership, access control,
-- lineage-readiness, discovery metadata, and certified data assets.

CREATE CATALOG IF NOT EXISTS gridmetrics_dev
COMMENT 'Development catalog for GridMetrics analytics platform. Governed by Unity Catalog.';

CREATE SCHEMA IF NOT EXISTS gridmetrics_dev.bronze
COMMENT 'Raw Delta tables loaded from source systems. Minimal transformation. Restricted access.';

CREATE SCHEMA IF NOT EXISTS gridmetrics_dev.silver
COMMENT 'Cleaned and standardized Delta tables. Owned by Analytics Engineering.';

CREATE SCHEMA IF NOT EXISTS gridmetrics_dev.gold
COMMENT 'Certified facts and dimensions for BI, reporting, and semantic metrics.';

CREATE SCHEMA IF NOT EXISTS gridmetrics_dev.semantic
COMMENT 'Business-facing semantic assets, governed metric definitions, and published metric views.';

-- Example ownership model. Replace group names with actual Databricks account groups.
ALTER CATALOG gridmetrics_dev OWNER TO `analytics_platform_admins`;
ALTER SCHEMA gridmetrics_dev.bronze OWNER TO `data_engineering`;
ALTER SCHEMA gridmetrics_dev.silver OWNER TO `analytics_engineering`;
ALTER SCHEMA gridmetrics_dev.gold OWNER TO `analytics_engineering`;
ALTER SCHEMA gridmetrics_dev.semantic OWNER TO `analytics_engineering`;

-- Access model: analysts should consume Gold/Semantic, not Bronze.
GRANT USE CATALOG ON CATALOG gridmetrics_dev TO `analytics_engineering`, `bi_analysts`;
GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.gold TO `bi_analysts`;
GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.semantic TO `bi_analysts`;
GRANT SELECT ON SCHEMA gridmetrics_dev.gold TO `bi_analysts`;
GRANT SELECT ON SCHEMA gridmetrics_dev.semantic TO `bi_analysts`;

-- Engineering-only access to raw data.
GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.bronze TO `data_engineering`;
GRANT SELECT, MODIFY ON SCHEMA gridmetrics_dev.bronze TO `data_engineering`;

GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.silver TO `analytics_engineering`;
GRANT SELECT, MODIFY ON SCHEMA gridmetrics_dev.silver TO `analytics_engineering`;

-- Catalog/schema tags help discovery and governance.
ALTER CATALOG gridmetrics_dev SET TAGS ('project' = 'gridmetrics', 'environment' = 'dev');
ALTER SCHEMA gridmetrics_dev.gold SET TAGS ('layer' = 'gold', 'certification_scope' = 'official_reporting');
ALTER SCHEMA gridmetrics_dev.semantic SET TAGS ('layer' = 'semantic', 'business_facing' = 'true');
