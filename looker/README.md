# Looker Studio dashboard

Not yet built — this needs the `marts` BigQuery dataset populated first
(`dbt run`), which needs a working billing account on the GCP project (see
the main README's "Current status" section).

## Planned panels, once connected to `trips_daily_by_zone` / `fact_trips`

- Trip volume trend (daily, with day-of-week seasonality)
- Revenue (fare + tip) by pickup zone — map view using `dim_zone`
- Average trip duration and distance by zone/borough
- Payment type mix over time
- Top pickup/dropoff zone pairs

## Connecting it (once marts exist)

1. In Looker Studio, **Create > Report**.
2. Add a **BigQuery** data source, select the `*_marts` dataset, table
   `trips_daily_by_zone` (daily aggregate — cheaper to query repeatedly than
   `fact_trips` directly).
3. Build the panels above, then come back here and replace this file with
   the published dashboard's share link.
