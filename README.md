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

## Repository layout

GitHub displays this README from the **repository root**. Application code lives in the `gridmetrics_analytics_platform/` subdirectory:

```text
gridmetrics-analytics-platform/          ← git repo root (you are here)
├── .github/workflows/dbt_ci.yml         ← GitHub Actions CI
├── README.md
└── gridmetrics_analytics_platform/      ← dbt project + Databricks assets
    ├── models/                          ← dbt models (silver, gold, semantic)
    ├── databricks/sql/                  ← Unity Catalog bootstrap + governance
    ├── databricks/notebooks/            ← Bronze → Silver ingestion
    ├── docs/                            ← Governance and taxonomy docs
    ├── airflow/dags/                    ← Orchestration
    ├── dbt_project.yml
    └── requirements.txt
```

## Local development setup

Python dependencies are managed with pip. **Run all commands from `gridmetrics_analytics_platform/`:**

```powershell
cd gridmetrics_analytics_platform
```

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

## Architecture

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

## Governance and reliability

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

**Governance docs**

| Doc | Purpose |
|-----|---------|
| [GOVERNANCE_LINEAGE_DISCOVERY.md](gridmetrics_analytics_platform/docs/GOVERNANCE_LINEAGE_DISCOVERY.md) | Lineage, data discovery, certified assets |
| [TAG_TAXONOMY.md](gridmetrics_analytics_platform/docs/TAG_TAXONOMY.md) | Tag → enforcement map |
| [databricks/sql/README.md](gridmetrics_analytics_platform/databricks/sql/README.md) | SQL script run order |

**Databricks SQL run order:** `01` → `05` → notebook → `dbt build` → `04` → `02` (optional)

## CI/CD

**dbt CI** runs `dbt deps`, `dbt parse`, and `dbt compile` on:

- **pull requests** that change dbt models or project config (primary gate before merge)
- **pushes to `main`** (post-merge verification when the same paths change)
- **manual run:** Actions → **dbt CI** → **Run workflow**

Workflow: [.github/workflows/dbt_ci.yml](.github/workflows/dbt_ci.yml)

### Contributing

Use a feature branch and open a PR into `main` — CI runs on the PR before merge:

```powershell
git checkout -b feature/my-change
# ... edit files ...
git add .
git commit -m "Describe your change"
git push -u origin feature/my-change
```

Then open a pull request on GitHub.

## Key capabilities

* Medallion Architecture (Bronze, Silver, Gold)
* Delta Lake ACID transactions and scalable storage
* Unity Catalog governance and lineage
* dbt transformations and semantic modeling
* Certified datasets and metric standardization
* Data quality and freshness monitoring
* CI/CD and analytics engineering best practices
* Enterprise-ready analytics platform design

## Business value

GridMetrics enables organizations to move from fragmented reporting and inconsistent KPIs to a governed analytics ecosystem where business users can confidently discover, trust, and consume certified metrics and datasets across finance, operations, sales, and customer analytics domains.
