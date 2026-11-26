# GCP Taxi Platform

A cloud data platform on Google Cloud: GCS (raw landing) → BigQuery → dbt
(staging/marts) → Looker Studio, provisioned entirely with Terraform and
checked in CI on every PR.

## Current status

**Terraform and dbt are written and validated (`terraform validate` passes,
`terraform fmt` clean), but not yet applied against real infrastructure.**
The GCP project this was being built against hit a billing-account issue
(a declined verification charge closed the only billing account on the
account) that needs resolving — either via Google Cloud Billing Support, a
fixed payment method + reopened account, or a different GCP account's free
trial — before `terraform apply` can run. Until then, this repo is the
complete, ready-to-deploy design: point it at any GCP project with billing
enabled and it should stand up as described below.

dbt's models source directly from Google's public NYC taxi BigQuery dataset
(`bigquery-public-data.new_york_taxi_trips`) rather than requiring a real
ingestion job to populate the raw layer first — so once a project has
billing enabled, `terraform apply` followed by `dbt run` produces a fully
populated warehouse immediately, with no separate data-loading step.

## Architecture

```
                 ┌──────────────┐
  (real pipeline)│  GCS raw     │  landing zone — provisioned, not yet fed
                 │  landing     │  by a real ingestion job (see below)
                 └──────┬───────┘
                        │ load job (not yet written)
                        ▼
                 ┌──────────────┐        ┌───────────────────────────┐
                 │ BigQuery     │        │ bigquery-public-data.     │
                 │ raw dataset  │        │ new_york_taxi_trips       │
                 └──────────────┘        │ (what dbt actually reads  │
                                          │  from today — see above)  │
                                          └─────────────┬─────────────┘
                                                         │ dbt staging
                                                         ▼
                                                  ┌──────────────┐
                                                  │   staging    │  cleaned, typed
                                                  │  (BigQuery)  │
                                                  └──────┬───────┘
                                                         │ dbt marts
                                                         ▼
                                                  ┌──────────────┐
                                                  │    marts     │  dim_date, dim_zone,
                                                  │  (BigQuery)  │  fact_trips, daily agg
                                                  └──────┬───────┘
                                                         │
                                                         ▼
                                                  Looker Studio dashboard
```

Why both a raw-landing path *and* a direct read from the public dataset:
the Terraform-provisioned GCS bucket + raw BigQuery table demonstrate the
ingestion-infrastructure pattern a real pipeline would need (a loader
service account, partitioned/clustered raw tables, lifecycle-managed
storage) — but writing and scheduling an actual ingestion job was out of
scope for this project's demo value. Pointing dbt's sources at the public
dataset instead means the project is immediately runnable against real taxi
trip data without that extra piece.

## Infrastructure (Terraform)

- **GCS**: one raw-landing bucket (`modules/storage`), uniform bucket-level
  access, 90-day lifecycle delete (storage cost stays bounded for a demo —
  BigQuery's raw dataset is the durable copy once something's loaded).
- **BigQuery** (`modules/bigquery`): three datasets — `raw` (append-only,
  as-landed), `staging` and `marts` (both owned by dbt; Terraform only
  creates the datasets, never the tables/views inside them). A partitioned
  (by `pickup_datetime`, daily) and clustered (`pickup_location_id`) raw
  table for ingestion to land into.
- **IAM** (`modules/iam`): two service accounts, least-privilege —
  - `loader`: write access to the raw bucket + raw BigQuery dataset only.
  - `dbt`: read-only on raw, read/write on staging and marts. Never granted
    write access to raw — dbt should never be able to mutate the
    append-only landing layer it transforms from.
- **Budget alert**: a `google_billing_budget` at 50/90/100% of a configurable
  monthly cap (default $10), emailed to addresses you provide. This is a
  cost-awareness notification, not a spending cutoff — GCP budgets don't
  disable billing on their own. Skipped entirely if `billing_account_id`
  is left blank in `terraform.tfvars`.

### Applying it

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # fill in your project_id, etc.
terraform init
terraform plan
terraform apply
```

Needs a GCP project with billing enabled and `gcloud auth application-default
login` run locally (or a service-account key via `GOOGLE_APPLICATION_CREDENTIALS`).

## Transformations (dbt)

- **Staging**: `stg_trips` (sanity-filtered: non-null pickup time, dropoff
  after pickup, non-negative fare/distance), `stg_zones` (taxi zone lookup).
- **Marts**: `dim_date` (spine, 2009–2030, generated via BigQuery's
  `GENERATE_DATE_ARRAY` rather than a `dbt_utils` dependency), `dim_zone`,
  `fact_trips` (partitioned by `pickup_date`, clustered by
  `pickup_location_id`, with `trip_duration_minutes` derived), and
  `trips_daily_by_zone` (daily aggregate — trip count, fare/tip totals, avg
  duration — cheaper to query repeatedly from a dashboard than `fact_trips`
  directly).
- Schema tests (`unique`, `not_null`) on every staging and mart model; a
  singular test (`tests/assert_no_negative_fare.sql`) asserts no trip nets
  a negative fare.

### Running it

```bash
cd dbt
pip install dbt-bigquery==1.7.*
export GCP_PROJECT_ID=your-project-id
gcloud auth application-default login
dbt run --profiles-dir .
dbt test --profiles-dir .
```

## CI (GitHub Actions)

`.github/workflows/ci.yml` runs on every PR:
- `terraform fmt -check` + `terraform validate` — always runs, no
  credentials needed.
- `terraform plan` and `dbt compile` — only run if `GCP_SA_KEY` /
  `GCP_PROJECT_ID` repo secrets are set (a live GCP connection is needed to
  resolve `dbt compile`'s BigQuery sources, and `terraform plan` obviously
  needs real credentials too). Without those secrets, these jobs no-op
  instead of failing — the project is reviewable and the Terraform/dbt
  syntax is checked regardless of whether a target GCP project exists yet.

## Looker Studio dashboard

Not yet built — needs `marts` populated first. See `looker/README.md` for
the planned panels and how to connect it once `dbt run` has produced
`trips_daily_by_zone`.

## Project structure

```
gcp-taxi-platform/
  terraform/
    main.tf, variables.tf, outputs.tf, versions.tf
    terraform.tfvars.example
    modules/
      storage/    # GCS raw-landing bucket
      bigquery/   # raw/staging/marts datasets + raw_trips table
      iam/        # loader + dbt service accounts, least-privilege bindings
  dbt/
    dbt_project.yml, profiles.yml
    models/staging/    # stg_trips, stg_zones
    models/marts/      # dim_date, dim_zone, fact_trips, trips_daily_by_zone
    tests/             # singular data test
  .github/workflows/ci.yml
  looker/README.md     # planned dashboard panels + connection steps
```

## Why this project

Demonstrates infrastructure-as-code, least-privilege IAM, partitioning/
clustering for cost control, and CI that degrades gracefully without live
cloud credentials — on real public data (NYC TLC taxi trips) rather than
another synthetic dataset.
