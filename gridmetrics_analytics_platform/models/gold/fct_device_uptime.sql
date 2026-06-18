{{ config(
    materialized='table',
    tags=['gold', 'certified_candidate', 'operations'],
    post_hook=[
      "ALTER TABLE {{ this }} SET TAGS ('certification' = 'certified', 'domain' = 'operations', 'owner' = 'analytics_engineering', 'data_product' = 'device_reliability', 'pii' = 'false')",
      "ALTER TABLE {{ this }} ALTER COLUMN device_id SET TAGS ('policy_anchor' = 'true', 'pii' = 'false')",
      "COMMENT ON TABLE {{ this }} IS 'CERTIFIED: Official daily device uptime fact table.'"
    ]
) }}

SELECT
  device_id,
  customer_id,
  DATE(event_ts) AS event_date,
  COUNT(*) AS total_events,
  SUM(CASE WHEN event_type = 'online' THEN 1 ELSE 0 END) AS online_events,
  SUM(CASE WHEN event_type = 'offline' THEN 1 ELSE 0 END) AS offline_events,
  SUM(CASE WHEN event_type = 'online' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS uptime_rate
FROM {{ source('silver', 'stg_device_events') }}
GROUP BY 1, 2, 3
