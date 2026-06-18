"""Generate docs/DATA_GOVERNANCE.xlsx. Run: python docs/build_governance_spreadsheet.py"""
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill
from openpyxl.utils import get_column_letter

OUT = Path(__file__).parent / "DATA_GOVERNANCE.xlsx"

SHEETS = {
    "Overview": [
        ["Governance Domain", "What It Controls", "Primary Tool", "Repo Artifact"],
        ["Catalog structure", "Bronze / Silver / Gold / Semantic boundaries", "Unity Catalog", "databricks/sql/01_unity_catalog_setup.sql"],
        ["Access control (RBAC)", "Who can USE/SELECT/MODIFY schemas and tables", "Unity Catalog GRANT/REVOKE", "01, 04_pii_access_controls.sql"],
        ["Access control (ABAC)", "Query-time row/column enforcement from tags", "Unity Catalog ABAC policies", "databricks/sql/05_governed_tags_and_abac.sql"],
        ["Tag taxonomy", "Allowed tag keys/values; invalid values rejected", "Unity Catalog Governed Tags", "05_governed_tags_and_abac.sql"],
        ["Tag application", "Table/column tags on built assets", "dbt post_hook + PySpark notebook", "models/gold/*.sql, models/semantic/*.sql, notebooks/bronze_to_silver.py"],
        ["PII protection", "Restrict PII columns and tables", "REVOKE + analyst-safe view + column mask", "04, 05, dim_customer*.sql"],
        ["Data quality", "Schema tests, relationships, freshness", "dbt", "models/gold/schema.yml, models/silver/sources.yml"],
        ["Certification", "Mark trusted business assets", "Tags + comments + tests", "dbt post_hooks, 02_certified_assets.sql"],
        ["Semantic metrics", "Centralized metric definitions", "dbt Semantic Layer (MetricFlow)", "models/semantic/metrics.yml"],
        ["Lineage", "Upstream/downstream dependencies", "Unity Catalog + dbt", "Catalog Explorer Lineage tab; dbt docs generate"],
        ["Data discovery", "Help users find, understand, and choose the right data", "UC Catalog Explorer + tags/comments + dbt docs + BI tools", "GOVERNANCE_LINEAGE_DISCOVERY.md §2; dbt post_hooks"],
        ["Orchestration", "Scheduled builds and freshness checks", "Apache Airflow", "airflow/dags/gridmetrics_dbt_databricks_dag.py"],
        ["CI validation", "Parse/compile on PR", "GitHub Actions", ".github/workflows/dbt_ci.yml"],
    ],
    "Tools": [
        ["Tool", "Governance Role", "When It Runs", "Repo Location"],
        ["Unity Catalog", "Catalog, schemas, owners, grants, governed tags, ABAC, lineage UI", "SQL scripts at bootstrap + query time", "databricks/sql/"],
        ["Databricks (PySpark)", "Bronze→Silver ingestion; Silver table/column tags", "Notebook job (step 3 in run order)", "databricks/notebooks/bronze_to_silver.py"],
        ["dbt", "Gold/Semantic transforms; tests; tags via post_hook; semantic metrics", "dbt build (step 4); Airflow daily", "models/, dbt_project.yml"],
        ["dbt Semantic Layer", "Certified metric definitions (total_revenue, gross_margin, etc.)", "dbt build --select tag:semantic", "models/semantic/metrics.yml"],
        ["Apache Airflow", "Orchestrate deps, freshness, gold/semantic builds, docs", "Daily schedule 06:00 UTC", "airflow/dags/gridmetrics_dbt_databricks_dag.py"],
        ["GitHub Actions", "Validate dbt project compiles on PR", "On pull_request to models/", ".github/workflows/dbt_ci.yml"],
        ["Delta Lake", "ACID storage underlying all UC tables", "Always (storage format)", "All layers in gridmetrics_dev catalog"],
    ],
    "Groups & Roles": [
        ["Group", "Purpose", "Typical Access", "Defined In"],
        ["analytics_platform_admins", "Catalog owner", "MANAGE catalog gridmetrics_dev", "01_unity_catalog_setup.sql"],
        ["data_engineering", "Bronze ingestion", "SELECT/MODIFY bronze schema", "01"],
        ["analytics_engineering", "Silver/Gold/Semantic build + tag ASSIGN", "SELECT/MODIFY silver, gold, semantic; full PII", "01, 04, 05 post-run ASSIGN"],
        ["bi_analysts", "Self-service BI consumers", "Gold/Semantic SELECT; ABAC filters; no PII table", "01, 04, 05"],
        ["pii_authorized", "Users cleared for restricted PII", "SELECT dim_customer; unmasked PII columns", "04, 05 column mask EXCEPT"],
    ],
    "Run Order": [
        ["Step", "Action", "Tool", "Script / Command", "Governance Outcome"],
        ["1", "Bootstrap catalog", "Unity Catalog SQL", "01_unity_catalog_setup.sql", "Catalog, schemas, owners, layer tags, base grants"],
        ["2", "Register tags + ABAC", "Unity Catalog SQL", "05_governed_tags_and_abac.sql", "Governed tags; row/column policies; schema REVOKEs"],
        ["3", "Build Silver", "Databricks notebook", "notebooks/bronze_to_silver.py", "Silver tables tagged layer=silver, policy_anchor on PK"],
        ["4", "Build Gold + Semantic", "dbt", "dbt build", "Certified assets tagged; quality tests; comments"],
        ["5", "PII grants", "Unity Catalog SQL", "04_pii_access_controls.sql", "Analyst schema SELECT; dim_customer REVOKE; analyst view GRANT"],
        ["6 (optional)", "Extra semantic view", "Unity Catalog SQL", "02_certified_assets.sql", "metric_total_revenue view for BI discovery"],
    ],
    "Governed Tags": [
        ["Tag Key", "Allowed Values", "Object Level", "Enforcement Mechanism", "Applied By"],
        ["project", "gridmetrics", "Catalog", "Catalog boundary", "01"],
        ["environment", "dev, prod", "Catalog", "Catalog boundary", "01"],
        ["layer", "bronze, silver, gold, semantic", "Schema / Table", "ABAC row filter (bi_analysts blocked from bronze/silver)", "01 schemas; dbt/notebook on tables"],
        ["certification", "certified, candidate", "Table/View", "ABAC row filter", "dbt post_hook"],
        ["certification_scope", "official_reporting", "Schema", "Metadata (Gold schema scope)", "01"],
        ["business_facing", "true, false", "Table/View", "ABAC row filter (false = 0 rows)", "dbt post_hook"],
        ["owner", "analytics_engineering, data_engineering, analytics_platform_admins", "Table/View", "ALTER OWNER + governed ASSIGN", "01 owners; dbt post_hook"],
        ["domain", "sales, customer, operations", "Table", "Governed values only (metadata/discovery)", "dbt post_hook; notebook"],
        ["data_product", "revenue_analytics, customer_analytics, device_reliability", "Table", "ABAC row filter if missing on Gold", "dbt post_hook"],
        ["pii", "false, restricted", "Table/Column", "Column mask (restricted); table REVOKE", "dbt post_hook; 04"],
        ["metric", "total_revenue, gross_margin", "View", "Governed values only", "02 (optional view)"],
        ["business_definition", "completed_order_revenue, completed_order_margin", "View", "Governed values only", "02 (optional view)"],
        ["policy_anchor", "true", "Column", "Required for ABAC row filters to attach", "dbt post_hook; notebook"],
    ],
    "ABAC Policies": [
        ["Policy Name", "Trigger Condition", "Effect on bi_analysts", "Requires policy_anchor", "Defined In"],
        ["enforce_layer_bronze", "layer = bronze", "0 rows from table", "Yes", "05"],
        ["enforce_layer_silver", "layer = silver", "0 rows from table", "Yes", "05"],
        ["enforce_certification_candidate", "certification = candidate", "0 rows from table", "Yes", "05"],
        ["enforce_certification_certified_only", "layer = gold AND certification != certified", "0 rows from table", "Yes", "05"],
        ["enforce_business_facing_false", "business_facing = false", "0 rows from table", "Yes", "05"],
        ["enforce_data_product_required", "layer = gold AND data_product missing", "0 rows from table", "Yes", "05"],
        ["enforce_pii_restricted_columns", "column pii = restricted", "Column masked as ***", "No (column-level)", "05"],
    ],
    "Certified Assets": [
        ["Asset", "Layer", "Domain", "PII", "Discoverable", "Certified for BI", "bi_analysts Access", "Built By", "Key Tags"],
        ["bronze.raw_sales_orders", "Bronze", "—", "—", "Yes (engineers)", "No", "No schema access", "Ingestion (external)", "layer=bronze (schema)"],
        ["silver.stg_sales_orders", "Silver", "sales", "false", "Yes (engineers)", "No", "0 rows (ABAC layer=silver)", "bronze_to_silver.py", "layer=silver; policy_anchor on order_id"],
        ["gold.fct_sales", "Gold", "sales", "false", "Yes", "Yes", "Full read (certified)", "dbt", "certification=certified; data_product=revenue_analytics"],
        ["gold.dim_customer", "Gold", "customer", "restricted", "Yes (restricted)", "Yes (PII)", "REVOKE (no access)", "dbt", "pii=restricted; customer_name column tagged"],
        ["gold.dim_customer_analyst", "Gold", "customer", "false", "Yes", "Yes", "Full read (no customer_name)", "dbt", "certification=certified; analyst-safe view"],
        ["gold.fct_device_uptime", "Gold", "operations", "false", "Yes", "Yes", "Full read (certified)", "dbt", "data_product=device_reliability"],
        ["semantic.metric_views", "Semantic", "sales", "false", "Yes", "Yes", "Full read", "dbt", "business_facing=true; certification=certified"],
        ["semantic.metric_total_revenue", "Semantic", "sales", "false", "Yes", "Yes", "Full read (if 02 run)", "02 SQL (optional)", "metric=total_revenue; business_definition=completed_order_revenue"],
    ],
    "dbt Quality": [
        ["Model / Source", "Governance Metadata", "Tests", "Tag Application (post_hook)"],
        ["fct_sales", "owner, certification, data_product in schema.yml", "not_null, unique order_id; relationships to dim_customer", "certified, domain=sales, data_product, policy_anchor"],
        ["dim_customer", "pii=restricted in schema.yml meta", "not_null, unique customer_id; region accepted_values", "pii=restricted table; customer_name column pii tag"],
        ["dim_customer_analyst", "Analyst-safe; pii=false", "not_null, unique customer_id", "certified, domain=customer, pii=false"],
        ["fct_device_uptime", "certification certified", "not_null device_id/event_date; uptime_rate 0-1", "certified, domain=operations, data_product"],
        ["metric_views", "Semantic certified view", "—", "certified, layer=semantic, business_facing=true"],
        ["silver.stg_sales_orders (source)", "Silver contract", "not_null, unique order_id; order_status values", "Tagged by notebook not dbt"],
        ["metrics.yml", "total_revenue, gross_margin semantic metrics", "MetricFlow compile in dbt parse", "N/A (metric definitions)"],
    ],
    "Data Discovery": [
        ["Data Discovery — Summary"],
        ["Definition", "How people who did not build the platform find, understand, and choose the right tables, columns, and metrics"],
        ["Core question", "What exists, where is it, and what does it mean?"],
        ["What it is NOT", "Does not guarantee correctness, freshness, or approval for reporting (that is certification)"],
        ["Repo reference", "docs/GOVERNANCE_LINEAGE_DISCOVERY.md §2"],
        [],
        ["Who Is Looking for What"],
        ["Person / Group", "What They Need", "Typical Question", "Primary Discovery Surface"],
        ["BI analyst (bi_analysts)", "Certified facts, dimensions, metrics for dashboards", "What table has official daily revenue?", "Catalog Explorer (gold/semantic); BI tools"],
        ["Analytics engineer (analytics_engineering)", "Silver sources, Gold models, pipeline lineage", "Which upstream table feeds fct_sales?", "Catalog Explorer Lineage tab; dbt docs"],
        ["Data engineer (data_engineering)", "Bronze raw tables and ingestion boundaries", "Where does raw sales land?", "Catalog Explorer (bronze schema)"],
        ["Business stakeholder", "Metric name and plain-language definition", "What does total_revenue mean?", "BI tools; semantic.metric_views; metrics.yml"],
        ["Platform admin (analytics_platform_admins)", "Ownership, tags, access on any layer", "Who owns customer data; is it tagged PII?", "Catalog Explorer tags + grants UI"],
        [],
        ["Where They Look (Discovery Surfaces)"],
        ["Surface", "Primary Users", "What They Can Do", "Repo / Tool"],
        ["Databricks Catalog Explorer", "Analysts, engineers, admins", "Search by name; browse schemas; read comments; filter by UC tags; view lineage", "gridmetrics_dev catalog; Unity Catalog UI"],
        ["dbt docs", "Analytics engineering", "Model/column descriptions; dbt dependency graph", "dbt docs generate (Airflow DAG); models/*/schema.yml"],
        ["BI / semantic tools", "BI analysts, stakeholders", "Discover metrics by name (total_revenue, gross_margin)", "semantic.metric_views; models/semantic/metrics.yml"],
        [],
        ["How This Repo Achieves Discovery"],
        ["Mechanism", "What It Adds for Users", "Where Set in Repo"],
        ["Layered catalog layout", "Bronze=raw, Silver=cleaned, Gold=reporting, Semantic=metrics", "databricks/sql/01_unity_catalog_setup.sql"],
        ["Consistent naming (fct_, dim_, stg_)", "Object type obvious from table name", "dbt models; bronze_to_silver.py"],
        ["Table/view comments", "Plain-language purpose on the object in catalog UI", "dbt post_hook COMMENT ON TABLE/VIEW"],
        ["Column descriptions", "Field-level meaning in documentation", "models/gold/schema.yml; models/silver/sources.yml"],
        ["Unity Catalog tags", "Searchable labels: domain, layer, certification, data_product, pii", "dbt post_hook; bronze_to_silver.py; 01/02 SQL"],
        ["Semantic metric names", "Canonical metric IDs with business definitions", "models/semantic/metrics.yml; 02_certified_assets.sql"],
        ["Lineage graph", "Upstream/downstream without reading code", "Catalog Explorer Lineage tab; dbt docs graph"],
        [],
        ["Example: Analyst Finds Official Revenue Data"],
        ["Step", "Action", "Result"],
        ["1", "Open Catalog Explorer; search revenue or sales", "Surfaces gold.fct_sales and semantic.metric_views"],
        ["2", "Filter tag domain=sales or certification=certified", "Narrows to official reporting assets"],
        ["3", "Read COMMENT ON TABLE on fct_sales", "Confirms: completed orders, revenue, margin"],
        ["4", "Open dbt docs or catalog column list", "Understands order_id, revenue column meanings"],
        ["5 (optional)", "Use BI tool metric total_revenue", "Uses canonical semantic definition from metrics.yml"],
        [],
        ["Discovery vs Certification"],
        ["Aspect", "Data Discovery", "Certified Assets"],
        ["Question answered", "What exists and where?", "What should the business trust?"],
        ["Scope", "All catalog objects (any layer)", "Vetted Gold/Semantic subset only"],
        ["Mechanism", "Names, tags, comments, docs, search", "Tests + tags + grants + ABAC + ownership"],
        ["Enforcement", "Informational only", "Query-time ABAC blocks uncertified Gold for bi_analysts"],
        ["Example", "silver.stg_sales_orders is discoverable by engineers", "gold.fct_sales is certified for BI reporting"],
    ],
    "Lineage": [
        ["Capability", "Question Answered", "Tool", "How to Use", "Repo Reference"],
        ["Table lineage", "Where did this data come from; what depends on it?", "Unity Catalog Lineage tab", "Catalog Explorer → table → Lineage", "GOVERNANCE_LINEAGE_DISCOVERY.md §1"],
        ["Transform lineage", "Which dbt models depend on each other?", "dbt", "dbt docs generate; manifest.json", "Airflow dbt_docs task"],
        ["Impact analysis", "What breaks if Silver or a source column changes?", "UC lineage + dbt graph", "Lineage tab + dbt docs", "docs + Catalog UI"],
        ["Audit trail", "Trace sensitive data from raw to report", "UC lineage across layers", "bronze → silver → gold → semantic chain", "01–05 + dbt models"],
    ],
    "CI & Operations": [
        ["Pipeline Step", "Tool", "Governance Check", "Trigger", "Repo File"],
        ["dbt deps", "dbt", "Resolve packages for valid compile", "PR / Airflow", "packages.yml"],
        ["dbt parse", "dbt", "Semantic layer + project validity", "PR CI", ".github/workflows/dbt_ci.yml"],
        ["dbt compile", "dbt", "SQL compiles without warehouse run", "PR CI", ".github/workflows/dbt_ci.yml"],
        ["dbt source freshness", "dbt", "Silver sources not stale", "Airflow daily", "sources.yml freshness (if configured)"],
        ["dbt build tag:gold", "dbt", "Run tests; apply gold tags", "Airflow daily", "dbt_project.yml gold config"],
        ["dbt build tag:semantic", "dbt", "Build semantic views/metrics", "Airflow daily", "models/semantic/"],
        ["dbt docs generate", "dbt", "Refresh lineage documentation artifact", "Airflow daily", "airflow DAG"],
    ],
}


SECTION_FILL = PatternFill("solid", fgColor="D6E4F0")
HEADER_FILL = PatternFill("solid", fgColor="1F4E79")
HEADER_FONT = Font(bold=True, color="FFFFFF")
SECTION_FONT = Font(bold=True, color="1F4E79")

SECTION_TITLES = {
    "Data Discovery — Summary",
    "Who Is Looking for What",
    "Where They Look (Discovery Surfaces)",
    "How This Repo Achieves Discovery",
    "Example: Analyst Finds Official Revenue Data",
    "Discovery vs Certification",
}

TABLE_HEADERS = {
    "Data Discovery": {
        "Person / Group",
        "Surface",
        "Mechanism",
        "Step",
        "Aspect",
    },
}


def style_sheet(ws, header_row=1):
    for row in ws.iter_rows(min_row=1, max_row=ws.max_row):
        values = [c.value for c in row]
        non_empty = [v for v in values if v not in (None, "")]
        if not non_empty:
            continue
        if len(non_empty) == 1 and isinstance(non_empty[0], str):
            text = non_empty[0]
            if text.endswith("— Summary") or text in SECTION_TITLES:
                for cell in row:
                    if cell.value is not None:
                        cell.fill = SECTION_FILL
                        cell.font = SECTION_FONT
            continue
        if non_empty[0] in TABLE_HEADERS.get(ws.title, set()):
            for cell in row:
                if cell.value is not None:
                    cell.fill = HEADER_FILL
                    cell.font = HEADER_FONT
            continue
        if row[0].row == header_row and ws.title != "Data Discovery":
            for cell in row:
                if cell.value is not None:
                    cell.fill = HEADER_FILL
                    cell.font = HEADER_FONT

    for col in ws.columns:
        max_len = max(len(str(c.value or "")) for c in col)
        ws.column_dimensions[get_column_letter(col[0].column)].width = min(max_len + 2, 60)
    ws.freeze_panes = "A2"


def main():
    wb = Workbook()
    wb.remove(wb.active)
    for name, rows in SHEETS.items():
        ws = wb.create_sheet(title=name)
        for r in rows:
            ws.append(r)
        style_sheet(ws)
    wb.save(OUT)
    print(f"Wrote {OUT}")


if __name__ == "__main__":
    main()
