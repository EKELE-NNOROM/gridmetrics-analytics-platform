{{ config(
    materialized='table',
    tags=['gold', 'certified_candidate', 'sales'],
    post_hook=[
      "ALTER TABLE {{ this }} SET TAGS ('certification' = 'certified', 'domain' = 'sales', 'owner' = 'analytics_engineering', 'data_product' = 'revenue_analytics', 'pii' = 'false')",
      "ALTER TABLE {{ this }} ALTER COLUMN order_id SET TAGS ('policy_anchor' = 'true', 'pii' = 'false')",
      "COMMENT ON TABLE {{ this }} IS 'CERTIFIED: Official sales fact table for completed orders, revenue, product cost, and gross margin.'"
    ]
) }}

SELECT
  s.order_id,
  s.customer_id,
  s.product_id,
  s.order_ts,
  s.order_date,
  s.quantity,
  s.quantity * s.unit_price AS revenue,
  p.unit_cost,
  s.quantity * p.unit_cost AS product_cost,
  (s.quantity * s.unit_price) - (s.quantity * p.unit_cost) AS gross_margin
FROM {{ source('silver', 'stg_sales_orders') }} s
LEFT JOIN {{ source('silver', 'stg_products') }} p
  ON s.product_id = p.product_id
WHERE s.order_status = 'completed'
