# GridMetrics Analytics Platform

GridMetrics Analytics Platform is a production-grade analytics engineering solution designed to demonstrate modern lakehouse architecture, semantic analytics, and governed data products. Built using Databricks, Delta Lake, Unity Catalog, dbt, Airflow, and BI tooling, the platform transforms raw enterprise data into trusted, discoverable, and reusable analytics assets.


The platform converts raw enterprise data into certified analytics products through Delta Lake, dbt transformations, semantic modeling, governance, lineage, and automated quality validation, enabling consistent and trustworthy self-service analytics:

* Ownership of Silver and Gold data layers
* Semantic layer and centralized metric definitions
* Data contracts and quality enforcement
* Unity Catalog governance and access controls
* End-to-end lineage and data discovery
* Certified datasets and trusted analytics products
* CI/CD, observability, and operational reliability
* Self-service analytics enablement

### Local Development Setup

Python dependencies are managed with pip. From the `gridmetrics_analytics_platform` directory:

**Create the virtual environment (first time only)**

```powershell
python -m venv .venv
.\.venv\Scripts\pip install -r requirements.txt
```

**Activate the environment (PowerShell)**

```powershell
.\.venv\Scripts\Activate.ps1
```

**dbt setup (one-time)**

```powershell
copy profiles.yml.example profiles.yml
# Edit profiles.yml with your Databricks workspace URL, SQL warehouse HTTP path, and token.
dbt deps --profiles-dir .
```

Optional: install `requirements-dev.txt` if you are working on Airflow DAGs locally.

### Architecture

```text
Enterprise Sources
        ↓
Databricks Auto Loader / PySpark
        ↓
Delta Bronze
        ↓
Delta Silver
        ↓
dbt Gold Models
        ↓
Semantic Layer (Metrics)
        ↓
Looker / Sigma / BI
```

### Governance & Reliability

```text
Unity Catalog
├── Governance
├── Data Discovery
├── Lineage
├── Access Control
└── Certified Assets

dbt
├── Data Contracts
├── Data Quality Tests
├── Documentation
└── Semantic Metrics

Airflow
├── Orchestration
├── Monitoring
└── SLO Enforcement
```

### Key Capabilities

* Medallion Architecture (Bronze, Silver, Gold)
* Delta Lake ACID transactions and scalable storage
* Unity Catalog governance and lineage
* dbt transformations and semantic modeling
* Certified datasets and metric standardization
* Data quality and freshness monitoring
* CI/CD and analytics engineering best practices
* Enterprise-ready analytics platform design

### Business Value

GridMetrics enables organizations to move from fragmented reporting and inconsistent KPIs to a governed analytics ecosystem where business users can confidently discover, trust, and consume certified metrics and datasets across finance, operations, sales, and customer analytics domains.

