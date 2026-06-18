from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.bash import BashOperator

DBT_DIR = "/opt/airflow"

with DAG(
    dag_id="gridmetrics_dbt_databricks_daily",
    start_date=datetime(2026, 1, 1),
    schedule="0 6 * * *",
    catchup=False,
    default_args={"retries": 2, "retry_delay": timedelta(minutes=10)},
    tags=["databricks", "delta", "dbt", "unity-catalog", "semantic-layer"],
) as dag:

    dbt_deps = BashOperator(
        task_id="dbt_deps",
        bash_command=f"cd {DBT_DIR} && dbt deps",
    )

    dbt_source_freshness = BashOperator(
        task_id="dbt_source_freshness",
        bash_command=f"cd {DBT_DIR} && dbt source freshness --profiles-dir .",
    )

    dbt_build_gold = BashOperator(
        task_id="dbt_build_gold_certified_assets",
        bash_command=f"cd {DBT_DIR} && dbt build --select tag:gold --profiles-dir .",
    )

    dbt_build_semantic = BashOperator(
        task_id="dbt_build_semantic_layer",
        bash_command=f"cd {DBT_DIR} && dbt build --select tag:semantic --profiles-dir .",
    )

    dbt_docs = BashOperator(
        task_id="dbt_docs_generate_lineage",
        bash_command=f"cd {DBT_DIR} && dbt docs generate --profiles-dir .",
    )

    dbt_deps >> dbt_source_freshness >> dbt_build_gold >> dbt_build_semantic >> dbt_docs
