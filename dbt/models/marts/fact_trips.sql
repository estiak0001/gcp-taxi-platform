{{
    config(
        materialized='table',
        partition_by={"field": "pickup_date", "data_type": "date"},
        cluster_by=["pickup_location_id"]
    )
}}

select
    vendor_id,
    pickup_datetime,
    date(pickup_datetime) as pickup_date,
    dropoff_datetime,
    passenger_count,
    trip_distance,
    pickup_location_id,
    dropoff_location_id,
    payment_type,
    fare_amount,
    tip_amount,
    total_amount,
    timestamp_diff(dropoff_datetime, pickup_datetime, minute) as trip_duration_minutes
from {{ ref('stg_trips') }}
