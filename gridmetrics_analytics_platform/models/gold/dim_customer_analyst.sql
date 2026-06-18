{{ config(
    materialized='view',
    tags=['gold', 'certified_candidate', 'customer', 'analyst_safe'],
    post_hook=[
      "ALTER VIEW {{ this }} SET TAGS ('certification' = 'certified', 'domain' = 'customer', 'owner' = 'analytics_engineering', 'pii' = 'false', 'business_facing' = 'true')",
      "ALTER VIEW {{ this }} ALTER COLUMN customer_id SET TAGS ('policy_anchor' = 'true', 'pii' = 'false')",
      "COMMENT ON VIEW {{ this }} IS 'Analyst-safe customer dimension. Excludes customer_name (PII). BI users should query this view, not dim_customer.'"
    ]
) }}

SELECT
  customer_id,
  region,
  customer_created_at
FROM {{ ref('dim_customer') }}
