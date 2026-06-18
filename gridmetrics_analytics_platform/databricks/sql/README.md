# Databricks SQL scripts

## Production run order

| Step | Script | Role |
|------|--------|------|
| 1 | `01_unity_catalog_setup.sql` | Catalog, schemas, owners, base grants |
| 2 | `05_governed_tags_and_abac.sql` | Governed tags + **ABAC policies** |
| 3 | `notebooks/bronze_to_silver.py` | Silver tables + column `policy_anchor` |
| 4 | `dbt build` | Gold/Semantic + governed tags + `policy_anchor` |
| 5 | `04_pii_access_controls.sql` | Schema SELECT + PII table/view grants |
| 6 | `02_certified_assets.sql` | Optional semantic view |

See `docs/TAG_TAXONOMY.md` for the full policy list.

## How to see tag enforcement

After setup, as `bi_analysts`:

| Query | Tag enforced | Result |
|-------|--------------|--------|
| `gold.fct_sales` | `certification=certified` | Rows returned |
| `silver.stg_sales_orders` | `layer=silver` | 0 rows (ABAC) |
| `gold.dim_customer` | `pii=restricted` | Permission denied |
| `gold.dim_customer_analyst` | `pii=false`, `certification=certified` | Rows returned |

Tags are evaluated by Unity Catalog when the query runs — not only via manual grant lists.

## Demo only

| Script | Why skip |
|--------|----------|
| `03_lineage_demo.sql` | Duplicates dbt + notebook |
