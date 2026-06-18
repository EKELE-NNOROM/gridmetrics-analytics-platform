# Data Contracts

## raw_sales_orders contract

| Field | Type | Required | Rule |
|---|---|---:|---|
| order_id | string | yes | unique order identifier |
| customer_id | string | yes | must map to customer source |
| product_id | string | yes | must map to product source |
| order_ts | timestamp | yes | cannot be future dated |
| quantity | integer | yes | greater than zero |
| unit_price | numeric | yes | non-negative |
| order_status | string | yes | completed, cancelled, returned |

## Enforcement

- Bronze schema validation during ingestion
- Silver deduplication and standardization
- dbt tests for uniqueness, not-null, accepted values, and relationships
- Source freshness checks
- Certified Gold assets only published after tests pass
