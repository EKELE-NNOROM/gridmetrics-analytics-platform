# Governance, Lineage, Discovery, and Certified Assets

## 1. Lineage

Lineage answers: "Where did this data come from, and what depends on it?"

In this project, lineage is created by using governed Unity Catalog tables and table-to-table transformations:

```text
gridmetrics_dev.bronze.raw_sales_orders
  -> gridmetrics_dev.silver.stg_sales_orders
  -> gridmetrics_dev.gold.fct_sales
  -> gridmetrics_dev.semantic.metric_views
```

How to see it in Databricks:

1. Open Catalog Explorer.
2. Search for `fct_sales`.
3. Open the table.
4. Click the Lineage tab.
5. Review upstream sources and downstream consumers.

Why this matters:

- Impact analysis before changing a source column
- Root-cause analysis when a dashboard is wrong
- Auditability for regulated or sensitive data

## 2. Data discovery

### What it is

**Data discovery** is how people who did not build the data platform can **find, understand, and choose** the right tables, columns, and metrics for their work.

Imagine a new analyst joins the company and needs to build a revenue dashboard. They know the business question ("show me completed order revenue by day") but they do not know:

- Which catalog or schema holds sales data
- Which table is the official one versus a work-in-progress copy
- What `order_id` means, or whether `revenue` is gross or net
- Who owns the dataset if something looks wrong

Without discovery, that analyst asks around in Slack, copies SQL from an old dashboard, or queries the wrong table. Discovery is the set of **labels, descriptions, and search tools** that let them answer those questions themselves.

Discovery is about **visibility and understanding**. It does not, by itself, guarantee that data is correct, up to date, or approved for reporting — that is what [certified assets](#3-certified-assets) are for.

### Who is looking for what

| Person | What they are trying to find | Typical question |
|--------|------------------------------|------------------|
| **BI analyst** (`bi_analysts`) | Certified facts, dimensions, and metrics for dashboards | "What table has official daily revenue?" |
| **Analytics engineer** (`analytics_engineering`) | Silver sources, Gold models, and lineage when building or fixing pipelines | "Which upstream table feeds `fct_sales`?" |
| **Data engineer** (`data_engineering`) | Bronze raw tables and ingestion boundaries | "Where does raw sales land?" |
| **Business stakeholder** (via BI tools or catalog UI) | A metric name and plain-language definition | "What does `total_revenue` mean?" |
| **Platform admin** | Ownership, tags, and access on any layer | "Who owns customer data and is it tagged PII?" |

### Where they look

In this project, discovery happens in **three places**:

1. **Databricks Catalog Explorer** — primary UI for analysts and engineers. Search by table name, browse `gridmetrics_dev` → `gold` / `semantic`, read table comments, filter by Unity Catalog tags, and open the Lineage tab.
2. **dbt docs** — generated documentation site (`dbt docs generate`) with model descriptions, column definitions, and the dbt dependency graph. Used heavily by analytics engineering and in CI/Airflow.
3. **BI / semantic tools** — analysts often discover metrics by name in Looker, Sigma, or similar tools that point at `semantic.metric_views` or dbt Semantic Layer metrics (`total_revenue`, `gross_margin`).

```text
Analyst need: "official revenue by day"
        │
        ├─► Catalog Explorer: search "revenue" or filter tag certification=certified
        │         └─► gold.fct_sales  OR  semantic.metric_views
        │
        ├─► dbt docs: open fct_sales model → read description + column docs
        │
        └─► BI tool: pick metric "total_revenue" (defined in models/semantic/metrics.yml)
```

### How this repo achieves discovery

Discovery is not a single product feature. It is the **combination of naming, metadata, and documentation** applied consistently when assets are created:

| Mechanism | What it adds | Where it is set in this repo |
|-----------|--------------|------------------------------|
| **Layered catalog layout** | Users know Bronze = raw, Silver = cleaned, Gold = reporting, Semantic = metrics | `01_unity_catalog_setup.sql` (schemas + comments) |
| **Consistent table names** | `fct_` = fact, `dim_` = dimension, `stg_` = staging | dbt models, notebook, naming convention |
| **Table/view comments** | Plain-language purpose on the object itself | dbt `post_hook` `COMMENT ON TABLE/VIEW` |
| **Column descriptions** | Field-level meaning in documentation | `models/gold/schema.yml`, `models/silver/sources.yml` |
| **Unity Catalog tags** | Searchable labels: `domain`, `layer`, `certification`, `data_product`, `pii` | dbt `post_hook`, `bronze_to_silver.py`, `01` / `02` SQL |
| **Semantic metric names** | Canonical metric identifiers with business definitions | `models/semantic/metrics.yml`, `02_certified_assets.sql` |
| **Lineage graph** | See upstream/downstream without reading code | Unity Catalog Lineage tab + dbt docs graph |

Example — when dbt builds `fct_sales`, the post-hook makes the table discoverable in Catalog Explorer:

```sql
ALTER TABLE gridmetrics_dev.gold.fct_sales
SET TAGS ('certification' = 'certified', 'domain' = 'sales', 'data_product' = 'revenue_analytics');

COMMENT ON TABLE gridmetrics_dev.gold.fct_sales IS
'CERTIFIED: Official sales fact table for completed orders, revenue, product cost, and gross margin.';
```

An analyst can now:

1. Open Catalog Explorer and search **"revenue"** or **"sales"** (comment text and table name).
2. Filter objects tagged **`domain = sales`** or **`certification = certified`**.
3. Open the table and read the comment to confirm it matches their use case.
4. Check column descriptions in dbt docs or the catalog UI before writing SQL.

### Discovery vs. certification (preview)

- **Discovery** helps you **find and understand** what exists.
- **Certification** marks which of those objects are **approved for official business use** (tested, owned, access-controlled).

Every certified asset should be easy to discover, but not everything that is discoverable is certified. For example, `silver.stg_sales_orders` is tagged and documented so engineers can find it, but it is not a certified reporting table for BI analysts.

## 3. Certified Assets

Certified assets answer: "Which table or metric should the business trust?"

A certified asset has:

- A clear owner
- A business definition
- Quality tests
- Freshness expectations
- Access controls
- Documentation
- Tags marking it as certified

Example certified assets:

| Asset | Certification Purpose |
|---|---|
| `gold.fct_sales` | Official completed sales revenue table |
| `gold.dim_customer` | Official customer dimension (PII; restricted) |
| `gold.dim_customer_analyst` | Analyst-safe customer dimension (no PII) |
| `gold.fct_device_uptime` | Official device reliability table |
| `semantic.metric_views` | Official daily revenue and margin semantic view |
| `total_revenue` | Official dbt semantic metric |

## 4. PII and tag enforcement

Governed tags are registered in `05_governed_tags_and_abac.sql`. Invalid tag values are rejected; ABAC policies and grants enforce access.

### Pattern A — analyst-safe view

| Object | Who can access | What they see |
|--------|----------------|---------------|
| `gold.dim_customer` | `analytics_engineering`, `pii_authorized` | Full row including `customer_name` |
| `gold.dim_customer_analyst` | `bi_analysts` | `customer_id`, `region`, `customer_created_at` only |

```sql
-- 04_pii_access_controls.sql
REVOKE SELECT ON TABLE gridmetrics_dev.gold.dim_customer FROM `bi_analysts`;
GRANT SELECT ON VIEW gridmetrics_dev.gold.dim_customer_analyst TO `bi_analysts`;
```

### Pattern B — ABAC column mask (tag-driven)

When a column is tagged `pii = restricted`, Unity Catalog applies a mask automatically:

```sql
-- 05_governed_tags_and_abac.sql
CREATE OR REPLACE POLICY enforce_pii_restricted_columns
ON CATALOG gridmetrics_dev
COLUMN MASK gridmetrics_dev.gold.mask_sensitive_string
TO `All account users`
EXCEPT `analytics_engineering`, `pii_authorized`
FOR TABLES
MATCH COLUMNS has_tag_value('pii', 'restricted') AS pii_col
ON COLUMN pii_col;
```

**Tag enforcement map:** see `docs/TAG_TAXONOMY.md`. **Run order:** see `databricks/sql/README.md`.

## 5. Staff-level interview explanation

"I implemented Unity Catalog as the governance plane for the lakehouse. Catalogs and schemas organize Bronze, Silver, Gold, and Semantic layers. Permissions restrict raw data access while allowing analysts to consume certified Gold and Semantic assets. Tags and comments make trusted datasets discoverable, and Unity Catalog lineage shows dependencies from raw source tables through dbt models and semantic metrics. This allows impact analysis, faster incident response, and consistent self-service analytics."
