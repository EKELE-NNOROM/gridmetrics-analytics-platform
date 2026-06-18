{{ config(
    materialized='view',
    tags=['semantic', 'certified_metric'],
    post_hook=[
      "ALTER VIEW {{ this }} SET TAGS ('certification' = 'certified', 'layer' = 'semantic', 'owner' = 'analytics_engineering', 'business_facing' = 'true', 'pii' = 'false')",
      "ALTER VIEW {{ this }} ALTER COLUMN order_date SET TAGS ('policy_anchor' = 'true', 'pii' = 'false')",
      "COMMENT ON VIEW {{ this }} IS 'CERTIFIED SEMANTIC VIEW: Daily revenue and margin metrics for BI discovery.'"
    ]
) }}

SELECT
  order_date,
  SUM(revenue) AS total_revenue,
  SUM(gross_margin) AS gross_margin
FROM {{ ref('fct_sales') }}
GROUP BY order_date
