# SLO Runbook

## Critical data product: Revenue Analytics

| SLI | SLO | Owner |
|---|---:|---|
| Gold model freshness | Available by 7:00 AM ET daily | Analytics Engineering |
| Critical dbt tests | 100% pass | Analytics Engineering |
| Pipeline success | >= 99.5% monthly | Data Platform |
| Certified metric consistency | 0 unauthorized metric definitions | Analytics Engineering |

## Incident response

1. Check Airflow DAG status.
2. Check Databricks job run logs.
3. Check dbt failing model or test.
4. Use Unity Catalog lineage to identify upstream dependency failures.
5. Notify impacted data consumers listed in dbt exposures.
6. Apply fix, rerun affected layer, and document root cause.
