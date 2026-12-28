# CDEBite Unified Data Platform
CDEBite Unified Data Platform

An end-to-end data platform for CDEBite, an on-demand food delivery company in Portugal (Lisbon, Porto, Braga, Coimbra). It ingests data from three disconnected systems, lands it untouched in a cloud data lake, loads it into a warehouse, and models it with dbt so finance, operations and marketing can trust the numbers.

Built as the capstone project for the Core Data Engineers Bootcamp.

## 1. Background and problem

CDEBite's data lives in three places that evolved independently:

| System | What it holds |
|---|---|
| Supabase PostgreSQL | Transactions: users, restaurants, couriers, orders, order items, payments |
| AWS S3 (Parquet) | High-frequency app events and courier GPS pings |
| Google Sheets (4 trackers) | Courier shifts and bonuses, promo campaigns, restaurant commission contracts, support refunds |

This caused four blind spots for leadership:

1. **Unclear order profitability.** Commission rates, discounts, payment retries and refunds sit in different systems.
2. **Unexplained delivery delays.** No one can tell whether the cause is restaurant prep, courier transit or peak hours.
3. **Unverified marketing performance.** It is unknown which promo codes drive repeat orders.
4. **Data reliability.** Duplicates, inconsistent formats and late data cause reporting disagreements.

This project unifies the three sources into one tested, documented warehouse that answers those questions.

---

## 2. Architecture
<img width="782" height="486" alt="cdebite-architectural desgin" src="https://github.com/user-attachments/assets/0f5c1dbc-d8a8-449a-8e7f-42df2e7a6096" />

## 3. Data and volumes

| Source | Entity | Rows |
|---|---|---|
| Supabase | couriers | 150 |
| Supabase | restaurants | 120 |
| Supabase | users | 2,000 |
| Supabase | orders | 15,500 |
| Supabase | order_items | 38,754 |
| Supabase | payments | 17,327 |
| S3 | app_events (31 daily partitions, Oct 2026) | 77,490 |
| S3 | driver_gps_pings (31 daily partitions, Oct 2026) | 80,073 (79,241 after de-duplication) |
| Google Sheets | courier_shifts_incentives | 3,472 |
| Google Sheets | marketing_campaigns_promos | 5 |
| Google Sheets | restaurant_commission_contracts | 240 |
| Google Sheets | support_refunds_disputes | 662 |

The raw layer holds **72 Parquet files** (6 + 62 + 4). After loading, every table in Redshift was reconciled against the source row counts.

---

## 4. Tools and why

| Tool | Role | Why |
|---|---|---|
| Python (boto3, pandas, pyarrow, psycopg2, gspread) | Extraction | Full control over incremental logic, late data and metadata columns; fits the brief's "write the extraction layer" |
| AWS S3 + Parquet | Raw layer | Cheap, durable, columnar, and readable by both Redshift and any future engine |
| Amazon Redshift Serverless | Warehouse | Pay for compute only while active; fits an intermittent workload; native `COPY` from S3 |
| dbt (dbt-redshift) | Transformation and testing | SQL-first modelling, built-in tests, lineage and documentation |
| Apache Airflow | Orchestration | Dependency ordering, retries, failure alerts, scheduling |
| Terraform | Infrastructure as code | Reproducible infrastructure with state stored remotely in S3 |
| Docker | Packaging | Same code and tools everywhere |
| GitHub Actions | CI/CD | Lint on every push; build and push the image on merge to `main` |

---

## 5. Repository structure

```
.
├── extract/                  Python extractors and the Redshift loader
│   ├── profiling    
      └── check_sheets.py
      └── check_ssm.py
      └── peek_s3.py
│   ├── common.py             Shared AWS sessions and save_to_s3()
│   ├── extract_supabase.py
│   ├── extract_s3.py
│   ├── extract_sheets.py
│   └── load_redshift.py      Creates tables from Parquet schemas and runs COPY
├── dbt/cdebite_platform/     dbt project
│   └── models/
│       ├── staging/          One model per raw table, by source (postgres, s3, google_sheets)
│       ├── intermediate/     Reusable business logic (payments, commissions, timings)
│       └── marts/            dimensions, facts, reports
├── terraform/                S3, IAM role, VPC, security group, Redshift Serverless
├── airflow/                  docker-compose.yaml and the DAG (dags/cdebite_pipeline.py)
├── .github/workflows/        ci-cd.yml (lint, build, push)
├── Dockerfile                Image with Airflow, code, DAG and dbt
├── requirements.txt
└── docs/                     Architecture diagram, screenshots, decisions
```

---

## 6. How the data flows

### Raw layer (S3)
Each extractor reads its source and writes **unchanged data** to S3 as Parquet, adding three tracking columns: `_source`, `_loaded_at` (UTC) and `_batch_id`. Only column names are standardised at this stage. Values are never altered, so any problem can be traced back to the source.

### Warehouse load (Redshift)
`load_redshift.py` reads each Parquet file's schema, creates the matching table in the `raw_data` schema, clears it, and runs `COPY` using an IAM role (no keys). It then compares the row count with the expected source count and reports `OK` or `MISMATCH`.

### Staging (dbt)
One model per raw table. Light cleaning only: trim and case-normalise text, cast types (Google Sheets arrive entirely as text), strip the `#` from refund order IDs, and de-duplicate GPS pings.

### Intermediate (dbt)
- `int_payments_final`: one payment per order (the successful attempt if there is one, otherwise the latest).
- `int_orders_commission`: joins each order to the commission contract valid on the order date.
- `int_orders_timings`: accept, prep, transit and total minutes per order, plus order hour.

### Marts (dbt)
- **Dimensions:** `dim_users`, `dim_restaurants`, `dim_couriers`
- **Facts:** `fct_orders` (one row per order with payment, commission, refunds, timings and net contribution margin)
- **Reports:** `rpt_delivery_delays`, `rpt_promo_performance`, `rpt_app_funnel`

---

## 7. Data quality findings

| Finding | Detail | Handling |
|---|---|---|
| Duplicate GPS pings | 80,073 rows but 79,241 distinct `ping_id` (832 exact duplicates) | Removed in staging with `row_number()` |
| Payment retries | 17,327 payment attempts for 15,500 orders (14,402 succeeded, 2,925 failed) | Kept in staging, one chosen per order in `int_payments_final` |
| Refund order IDs | Prefixed with `#` and upper-cased, so they would never join to orders | Cleaned in staging |
| Promo code casing | e.g. `save20` vs `SAVE20` | Upper-cased |
| Changing commission rates | Contracts have effective-from and effective-to dates | Date-range join to the contract valid on the order date |
| Google Sheets types | Every column arrives as text | Cast in staging |
| Phone formats | Many formats in one column | Preserved, flagged for a future standardisation step |

---

## 8. Engineering practices

- **Idempotent:** every extractor writes to a deterministic S3 key, the loader deletes before it copies, and dbt rebuilds from raw. Re-running any step gives the same result.
- **Fail loudly:** an extractor stops if a source returns no rows, so good raw data is never overwritten with nothing.
- **Retries:** S3 downloads retry with backoff, and Airflow tasks retry three times.
- **Failure alerts:** the Airflow DAG has an `on_failure_callback` that logs an alert and posts to a webhook if `ALERT_WEBHOOK_URL` is set.
- **Tests:** dbt tests cover primary keys (`unique`, `not_null`) and foreign keys (`relationships`). **Done. PASS=97 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=97**
- **Reconciliation:** loaded row counts are compared with source counts on every load.
- **Secrets:** credentials are never committed. AWS profiles and the Google key are mounted at run time; the Redshift password is an environment variable. `.dockerignore` keeps secrets out of the image.

### Design decisions
- **Two AWS accounts.** The source data and Supabase credentials live in CDE's account (profile `cde`, read-only). All infrastructure is built in a personal account (profile `mine`).
- **Public subnets for Redshift.** Airflow runs locally, so the workgroup is publicly reachable but its security group allows **one IP only**. In production, Redshift would sit in private subnets with Airflow inside the VPC and an S3 gateway endpoint.
- **Schema name `raw_data`.** `raw` is a reserved word in Redshift.
- **Staging by source, intermediate by business area.** Staging models read one source each; intermediate models combine sources.

---

## 9. Setup

### Prerequisites
Python 3.12+, [uv](https://docs.astral.sh/uv/), AWS CLI, Terraform, Docker Desktop (optional), and two AWS credentials sets.

### Steps

1. **Clone and install**
   ```bash
   git clone https://github.com/Lorreta-Anyika/cdebite-data-platform.git
   cd cdebite-data-platform
   python -m venv venv && source venv/Scripts/activate   # Windows Git Bash
   pip install -r requirements.txt
   ```
2. **AWS profiles**
   ```bash
   aws configure --profile cde      # source account (read-only)
   aws configure --profile mine     # your own account, region eu-central-1
   ```
3. **Google Sheets:** copy the four sheets into your own Drive as real Google Sheets, create a service account with the Sheets and Drive APIs enabled, share the sheets with it, and save its key as `service_account.json` in the repo root (git-ignored).
4. **Infrastructure**
   ```bash
   aws s3 mb s3://<your-tfstate-bucket> --region eu-central-1 --profile mine
   aws s3api put-bucket-versioning --bucket <your-tfstate-bucket> \
     --versioning-configuration Status=Enabled --profile mine
   cd terraform                      # set your bucket names in main.tf first
   export TF_VAR_my_ip_cidr="$(curl -s https://checkip.amazonaws.com)/32"
   export TF_VAR_redshift_admin_password='<choose a strong password>'
   terraform init && terraform plan && terraform apply
   ```
5. **Extract to the raw layer**
   ```bash
   python extract/extract_supabase.py
   python extract/extract_s3.py
   python extract/extract_sheets.py
   ```
6. **Load Redshift**
   ```bash
   export REDSHIFT_HOST="$(cd terraform && terraform output -raw redshift_endpoint)"
   export REDSHIFT_PASSWORD="$TF_VAR_redshift_admin_password"
   python extract/load_redshift.py
   ```
7. **Transform and test**
   ```bash
   cd dbt/cdebite_platform
   uv run dbt build
   uv run dbt docs generate --static
   ```
8. **Orchestrate (optional)**
   ```bash
   cd airflow
   docker compose build && docker compose up -d     # UI at http://localhost:8080
   ```

Bucket names are globally unique, so replace the ones in `terraform/main.tf` and `extract/common.py` with your own.

---

## 10. CI/CD

GitHub Actions (`.github/workflows/ci-cd.yml`):
- **CI:** `ruff` lint on every push and pull request.
- **CD:** on merge to `main`, build the Docker image and push it to Docker Hub as `lorreta2025/cdebite-pipeline:latest`.

```bash
docker pull lorreta2025/cdebite-pipeline:latest
```

---

## 11. Orchestration status

The pipeline is defined as one Airflow DAG, `cdebite_pipeline`:

```
extract_supabase ─┐
extract_s3        ├─► load_redshift ─► dbt_run ─► dbt_test
extract_sheets   ─┘
```

with 3 retries, a 2-minute retry delay, a daily schedule and a failure callback. Airflow runs in Docker (CeleryExecutor) from the image built and published by GitHub Actions; the worker has access to both AWS accounts through mounted profiles.

** A complete run succeeded end to end on 2026-12-27: all six tasks passed.
---

## 12. Results

All figures come from the dbt marts in Redshift (October 2026 data).

### Order profitability

| Metric | Result |
|---|---|
| Total orders | 15,500 |
| Orders with a successful payment | 14,402 |
| Orders without a successful payment | 1,098 (7.1%) |
| Net contribution margin before courier cost | 193,569.63 |

Margin = commission on the subtotal + delivery fee − promo discount − approved refunds, summed over delivered orders with a successful payment. Courier cost is not yet included, so the true margin is lower.

### Delivery delays

| City | Delivered orders | Prep (min) | Transit (min) | Total (min) |
|---|---|---|---|---|
| Braga | 3,250 | 18 | 24 | 48 |
| Porto | 3,451 | 18 | 25 | 48 |
| Coimbra | 1,986 | 18 | 24 | 48 |
| Lisbon | 3,715 | 16 | 25 | 46 |

- Averages are rounded. Of 15,500 orders, 12,402 were delivered, so 3,098 (20%) were not (cancelled or otherwise incomplete).
- Cities are within 2 minutes of each other. Lisbon is fastest, because restaurant preparation is shorter (16 vs 18 minutes).
- Courier transit (about 24 to 25 minutes) is the largest stage, roughly half the total. The remaining 5 to 6 minutes (total minus prep minus transit) is the wait before the restaurant starts preparing.
- `rpt_delivery_delays` breaks the same figures down by cuisine and order hour.

### Promo performance

| Promo | Type | Orders | Users | Total discount | Orders per user |
|---|---|---|---|---|---|
| VIP25 | fixed amount | 895 | 721 | 5,502.93 | 1.24 |
| WEEKEND5 | percentage | 878 | 722 | 5,351.02 | 1.22 |
| SAVE20 | fixed amount | 855 | 701 | 5,245.81 | 1.22 |
| LUNCH10 | percentage | 849 | 692 | 5,235.48 | 1.23 |
| WELCOME15 | percentage | 806 | 673 | 4,957.22 | 1.20 |

- The five codes were used on 4,283 orders (27.6% of all orders) and cost 26,292.46 in discounts.
- Each user used a given code about 1.2 times on average, so promo use is mostly one-time, and the codes perform almost identically. Each costs about 6.1 to 6.2 per promo order.
- Repeat-user rate (users with more than one order overall): **__% to __%** across the codes.

### Recommendations

1. **Delivery:** transit is the biggest lever. Check `rpt_delivery_delays` by hour for peak-time courier shortages.
2. **Promotions:** the five codes behave alike, so test fewer codes against a holdout group to find out which discounts change behaviour.
3. **Payments:** 1,098 orders have no successful payment and 2,925 attempts failed. Investigate failure reasons and the retry flow.
---

## 13. Limitations and roadmap

| Item | Current state | Next step |
|---|---|---|
| Incremental loading | Full refresh each run (the data is a fixed one-month snapshot, around 200k rows) | Watermarks on `updated_at` for Postgres, a 3-day lookback on S3 date partitions, dbt incremental models for large facts |
| Environments | `dev` (default, schemas `dbt_dev_*`) and `prod` (schemas `analytics_*`) targets in one Redshift workgroup; Airflow runs `--target prod` | Separate workgroups or accounts per environment, plus a CI target |
| Courier cost | Not in the margin | Match shifts to orders by courier and time |
| Network | Public subnets restricted to one IP | Private subnets, Airflow inside the VPC, S3 gateway endpoint |
| Secrets | Mounted profiles and environment variables | AWS Secrets Manager and Airflow Connections |
| Airflow | See section 11 

### Planned incremental design
- **Postgres:** tables with `updated_at` (users, restaurants, orders, payments) load rows changed since the last stored watermark; `couriers` and `order_items` use `created_at`; each run writes a dated partition.
- **S3 events and pings:** process the latest date partitions plus a 3-day lookback to catch late arrivals, overwriting each partition so reruns stay idempotent.
- **Sheets:** static, so full refresh.
- **dbt:** `materialized='incremental'` with a `unique_key` for events and pings.

---

## 14. Cost control

Redshift Serverless bills compute only while active, and a weekly usage limit (60 RPU-hours, action `deactivate`) is set in Terraform. A budget alert is configured on the AWS account. To remove everything: `cd terraform && terraform destroy`.

---

*Author: Lorreta Anyika*
