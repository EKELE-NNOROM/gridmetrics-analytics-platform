# Databricks notebook source
# Bronze to Silver ingestion and standardization.
# Purpose: create governed Delta tables in Unity Catalog so lineage, discovery, and access controls work.

from pyspark.sql import functions as F

CATALOG = "gridmetrics_dev"
BRONZE = f"{CATALOG}.bronze"
SILVER = f"{CATALOG}.silver"

spark.sql(f"USE CATALOG {CATALOG}")

# Example source: raw sales orders already landed as Delta in Bronze.
raw_sales = spark.table(f"{BRONZE}.raw_sales_orders")

stg_sales = (
    raw_sales
    .filter(F.col("order_id").isNotNull())
    .select(
        F.col("order_id").cast("string").alias("order_id"),
        F.col("customer_id").cast("string").alias("customer_id"),
        F.col("product_id").cast("string").alias("product_id"),
        F.col("order_ts").cast("timestamp").alias("order_ts"),
        F.to_date("order_ts").alias("order_date"),
        F.col("quantity").cast("int").alias("quantity"),
        F.col("unit_price").cast("decimal(18,2)").alias("unit_price"),
        F.lower(F.trim("order_status")).alias("order_status"),
        F.col("ingested_at").cast("timestamp").alias("ingested_at"),
    )
    .dropDuplicates(["order_id"])
)

(
    stg_sales.write
    .format("delta")
    .mode("overwrite")
    .option("overwriteSchema", "true")
    .saveAsTable(f"{SILVER}.stg_sales_orders")
)

spark.sql(f"""
ALTER TABLE {SILVER}.stg_sales_orders
SET TAGS ('layer' = 'silver', 'domain' = 'sales', 'owner' = 'analytics_engineering')
""")

spark.sql(f"""
ALTER TABLE {SILVER}.stg_sales_orders
ALTER COLUMN order_id SET TAGS ('policy_anchor' = 'true')
""")

spark.sql(f"""
COMMENT ON TABLE {SILVER}.stg_sales_orders IS
'Silver standardized sales orders table. Deduplicated by order_id and normalized for downstream Gold models.'
""")
