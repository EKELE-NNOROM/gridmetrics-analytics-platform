-- =============================================================================
-- 01_unity_catalog_setup.sql
-- Purpose: One-time environment bootstrap (catalog, schemas, owners, base grants)
-- Run:     Once per environment, before anything else
-- =============================================================================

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

ALTER CATALOG gridmetrics_dev OWNER TO `analytics_platform_admins`;
ALTER SCHEMA gridmetrics_dev.bronze OWNER TO `data_engineering`;
ALTER SCHEMA gridmetrics_dev.silver OWNER TO `analytics_engineering`;
ALTER SCHEMA gridmetrics_dev.gold OWNER TO `analytics_engineering`;
ALTER SCHEMA gridmetrics_dev.semantic OWNER TO `analytics_engineering`;

-- Tag: project, environment, layer (enforced by catalog/schema boundary + 05 REVOKEs)
ALTER CATALOG gridmetrics_dev SET TAGS ('project' = 'gridmetrics', 'environment' = 'dev');
ALTER SCHEMA gridmetrics_dev.bronze SET TAGS ('layer' = 'bronze');
ALTER SCHEMA gridmetrics_dev.silver SET TAGS ('layer' = 'silver');
ALTER SCHEMA gridmetrics_dev.gold SET TAGS ('layer' = 'gold', 'certification_scope' = 'official_reporting');
ALTER SCHEMA gridmetrics_dev.semantic SET TAGS ('layer' = 'semantic', 'business_facing' = 'true');

-- bi_analysts: USE only on Gold/Semantic. SELECT is granted per certified asset in 04 (not schema-wide).
GRANT USE CATALOG ON CATALOG gridmetrics_dev TO `analytics_engineering`, `bi_analysts`;
GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.gold TO `bi_analysts`;
GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.semantic TO `bi_analysts`;

GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.bronze TO `data_engineering`;
GRANT SELECT, MODIFY ON SCHEMA gridmetrics_dev.bronze TO `data_engineering`;

GRANT USE SCHEMA ON SCHEMA gridmetrics_dev.silver TO `analytics_engineering`;
GRANT SELECT, MODIFY ON SCHEMA gridmetrics_dev.silver TO `analytics_engineering`;

GRANT SELECT, MODIFY ON SCHEMA gridmetrics_dev.gold TO `analytics_engineering`;
GRANT SELECT, MODIFY ON SCHEMA gridmetrics_dev.semantic TO `analytics_engineering`;
