# Tag taxonomy and enforcement

Tags are enforced at **query time** via Unity Catalog ABAC policies in `05_governed_tags_and_abac.sql`, plus catalog boundaries and grants in `01` / `04`.

## ABAC policies (automatic at query time)

| Tag | Policy name | What happens to `bi_analysts` |
|-----|-------------|-------------------------------|
| `layer=bronze` | `enforce_layer_bronze` | Zero rows from Bronze tables |
| `layer=silver` | `enforce_layer_silver` | Zero rows from Silver tables |
| `certification=candidate` | `enforce_certification_candidate` | Zero rows |
| `certification≠certified` (Gold) | `enforce_certification_certified_only` | Zero rows on uncertified Gold tables |
| `business_facing=false` | `enforce_business_facing_false` | Zero rows |
| `data_product` missing (Gold) | `enforce_data_product_required` | Zero rows |
| `pii=restricted` (column) | `enforce_pii_restricted_columns` | Column masked as `***` |

Row-filter policies require `policy_anchor=true` on a key column (set in dbt `post_hook`).

## Other enforcement

| Tag | How enforced |
|-----|--------------|
| `project`, `environment` | Catalog boundary (`gridmetrics_dev` only) |
| `domain` | Governed allowed values + table tags in dbt `post_hook` |
| `owner` | `ALTER OWNER` in `01` + governed ASSIGN |
| `certification_scope` | Gold schema tagged; certification ABAC on tables |
| `metric`, `business_definition` | Governed allowed values on semantic views (`02`) |
| `pii=restricted` (table) | `REVOKE` on `dim_customer` + analyst view in `04` |

## Run order

```text
01 → 05 → notebook + dbt build → 04 → 02 (optional)
```

## Verify as `bi_analysts`

```sql
SELECT * FROM gridmetrics_dev.gold.fct_sales;           -- works (certified)
SELECT * FROM gridmetrics_dev.silver.stg_sales_orders;  -- 0 rows (layer=silver)
SELECT * FROM gridmetrics_dev.gold.dim_customer;        -- denied (REVOKE)
SELECT * FROM gridmetrics_dev.gold.dim_customer_analyst; -- works
```

## Requirements

- Databricks Runtime **16.4+**
- Account admin to run `05` (CREATE GOVERNED TAG, CREATE POLICY)
- Grant **ASSIGN** on governed tags to `analytics_engineering` (Catalog UI)
