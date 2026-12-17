# Cloud-Based Equity Research Pipeline

**Snowflake SQL · Python · Financial Data Engineering · Systematic Equity Research**

A research-oriented cloud data pipeline for Chinese A-share equities. The project separates data ingestion, validation, feature engineering and Python-based research access. It demonstrates how a local Parquet workflow can be extended into a reusable Snowflake research environment.

## Validated pilot results

Recorded in the original executed notebook on December 16, 2026 (outputs removed from the repository copy for privacy and data licensing).

| Metric | Result |
|---|---:|
| Raw daily observations | 1,269,239 |
| Distinct equities | 5,610 |
| Observed trading dates | 230 |
| Raw period | 2026-01-05 to 2026-12-15 |
| Retrieved factor observations | 178,168 |
| Factor sample equities | 5,578 |
| Factor sample dates | 32 |
| Factor columns | 14 |
| Factor sample period | 2026-11-02 to 2026-12-15 |
| Stock/date uniqueness in retrieved sample | Passed |
| Daily Z-score mean / sample std (last 10 displayed dates) | ~0 / 1 |
| Python-triggered daily quality audit (2026-12-15) | PASS |

The audit returned PASS on two populated dates and FAIL on an absent date, as expected. This is a data-engineering validation, not evidence of predictive alpha or trading performance.

## Architecture

```mermaid
flowchart TD
    A[Local Parquet] --> B[Snowflake Stage and COPY INTO]
    B --> C[RAW daily prices]
    C --> D[CLEAN validation and filtering views]
    D --> E[RESEARCH time-series features]
    E --> F[Cross-sectional winsorization and ranking]
    F --> G[Python Connector and Pandas]
    C --> H[SQL stored procedure]
    H --> I[Persistent quality audit log]
    D -. optional .-> J[Adjustment factor integration]
    G -. planned .-> K[Chronological ML validation and portfolio research]
```

## Research capabilities

- **Ingestion:** Parquet file staging, schema inference, case-insensitive column matching and row-count reconciliation.
- **Data quality:** duplicate detection, null checks, rolling coverage baselines, OHLC and return consistency, statistical outlier flags.
- **Time-series features:** 5/20-observation compounded momentum, 20-observation sample volatility, annualized volatility, and relative volume.
- **Cross-sectional features:** daily 1st/99th percentile winsorization, Z-scores, raw momentum ranks, percent ranks and quintiles.
- **Monitoring:** parameterized SQL stored procedure, persistent audit table, PASS/WARNING/FAIL logic, monitoring view.
- **Python access:** parameterized queries, Pandas retrieval, uniqueness and cross-sectional checks, and procedure calls.

## Repository structure

| File | Purpose |
|---|---|
| `snowflake/00_setup_environment.sql` | Database, schemas, warehouse, stage and raw table |
| `snowflake/01_data_ingestion.sql` | Load and reconcile daily Parquet |
| `snowflake/02_data_quality.sql` | Exploratory quality audits |
| `snowflake/03_data_cleaning.sql` | Standardization and cleaning views |
| `snowflake/04_feature_engineering.sql` | Rolling financial features |
| `snowflake/05_cross_sectional_factors.sql` | Cross-sectional features and rankings |
| `snowflake/06_multi_source_integration.sql` | Optional adjustment-factor integration (pending validation) |
| `snowflake/07_stored_procedures.sql` | Audit table, procedure and monitoring view |
| `notebooks/01_snowflake_integration.ipynb` | Python integration and acceptance checks |
| `.env.example` | Placeholder connection configuration |
| `requirements.txt` | Python dependencies |

## Reproduce the pilot

1. Use Python 3.10 (the original environment) and a Snowflake account with appropriate privileges. The scripts use SYSADMIN for the learning environment; use least-privilege roles for production.
2. Run `00_setup_environment.sql`. Upload an authorized `daily_2026.parquet` to `EQUITY_RESEARCH.RAW.EQUITY_DATA_STAGE`. Required fields: `ts_code`, `trade_date`, `open`, `high`, `low`, `close`, `pre_close`, `change`, `pct_chg`, `vol`, `amount`. Dates are timestamps and numeric fields are doubles.
3. Execute modules 01–05 in order. Inspect audit queries and verify unique normalized stock/date keys before creating rolling features. The count reconciliation in module 01 is specific to the recorded pilot; change the expected count for other inputs. Avoid forcing repeated loads.
4. Run module 07 to initialize the audit log and procedure. Its test calls append audit rows. Module 06 is optional and requires authorized `adj_factor_2026.parquet` with `ts_code`, `trade_date`, `adj_factor`; inspect uniqueness, join cardinality, and provider conventions before relying on adjusted returns.
5. From the repository root:

```bash
python -m pip install -r requirements.txt
cp .env.example .env
```

6. Fill `.env` with your organization-account identifier and login name. Open the notebook with the configured Python kernel. The password is prompted at runtime. Adapt authentication for your account if required; do not disable security policies. Run cells in order.

## Research assumptions and limitations

- Rolling windows count observed rows rather than guaranteed exchange sessions. A trading calendar and gap-aware windows are planned.
- The primary factor view compounds supplier daily returns; adjustment-factor conventions and corporate-action alignment still require verification. Raw-price moving-average ratios are not adjusted.
- Cross-sectional factors use a complete-case universe; assess selection bias, historical listing/delisting and tradability before backtesting.
- Signals use information available after the observation day's close. Future labels, execution timing, purged chronological validation and transaction costs remain separate research tasks.
- The audit procedure checks basic validity, completeness, duplicates and a configurable minimum stock count. It does not yet certify freshness, all return consistency or every join. Scheduled tasks are not deployed.
- This repository contains a cleaned source release based on a successful pilot. Packaging changes and expanded assertions have not been rerun against Snowflake.

## Data and security

No market-data files, real credentials, notebook outputs or private keys are included. Obtain your own authorized data. Warehouse queries can incur costs; the learning warehouse is configured for auto-suspend.

## Roadmap

- Validate adjustment-factor joins and exchange-calendar coverage.
- Build forward-return labels, chronological model validation and out-of-sample portfolio evaluation.
- Extend monitoring and explore distributed research workflows using Databricks/PySpark.

---
Research project by Di Fu. For educational and research purposes.
