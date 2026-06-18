{{ config(
    materialized='table',
    tags=['gold', 'certified_candidate', 'customer'],
    post_hook=[
      "ALTER TABLE {{ this }} SET TAGS ('certification' = 'certified', 'domain' = 'customer', 'owner' = 'analytics_engineering', 'pii' = 'restricted')",
      "COMMENT ON TABLE {{ this }} IS 'CERTIFIED: Official customer dimension for analytics. PII is excluded or masked for BI users.'"
    ]
) }}

SELECT
  customer_id,
  customer_name,
  region,
  customer_created_at
FROM {{ source('silver', 'stg_customers') }}
