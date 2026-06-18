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

## 2. Discovery

Discovery answers: "How do users find the right data?"

This project supports discovery using:

- Clear catalog/schema/table names
- Table comments
- Column descriptions in dbt
- Unity Catalog tags
- dbt docs
- Certified semantic views

Example:

```sql
ALTER TABLE gridmetrics_dev.gold.fct_sales
SET TAGS ('certification' = 'certified', 'domain' = 'sales');

COMMENT ON TABLE gridmetrics_dev.gold.fct_sales IS
'CERTIFIED: Official sales fact table for completed orders, revenue, product cost, and gross margin.';
```

Now analysts can search for `revenue`, `sales`, or `certified` and find the trusted table.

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
| `gold.dim_customer` | Official customer dimension |
| `gold.fct_device_uptime` | Official device reliability table |
| `semantic.metric_views` | Official daily revenue and margin semantic view |
| `total_revenue` | Official dbt semantic metric |

## 4. Staff-level interview explanation

"I implemented Unity Catalog as the governance plane for the lakehouse. Catalogs and schemas organize Bronze, Silver, Gold, and Semantic layers. Permissions restrict raw data access while allowing analysts to consume certified Gold and Semantic assets. Tags and comments make trusted datasets discoverable, and Unity Catalog lineage shows dependencies from raw source tables through dbt models and semantic metrics. This allows impact analysis, faster incident response, and consistent self-service analytics."
