{{ config(
    materialized='table',
    tags=['gold', 'certified_candidate', 'customer'],
    post_hook=[
      "ALTER TABLE {{ this }} SET TAGS ('certification' = 'certified', 'domain' = 'customer', 'owner' = 'analytics_engineering', 'pii' = 'restricted')",
      "ALTER TABLE {{ this }} ALTER COLUMN customer_name SET TAGS ('pii' = 'restricted')",
      "ALTER TABLE {{ this }} ALTER COLUMN customer_id SET TAGS ('policy_anchor' = 'true', 'pii' = 'false')",
      "COMMENT ON TABLE {{ this }} IS 'CERTIFIED: Official customer dimension. Contains PII (customer_name). BI users should use dim_customer_analyst.'"
    ]
) }}

SELECT
  customer_id,
  customer_name,
  region,
  customer_created_at
FROM {{ source('silver', 'stg_customers') }}
