-- Basic sanity filters only (null pickup time, non-negative fare/distance,
-- dropoff after pickup) — this is the Silver layer's cleaning job, not a
-- place to reshape the grain or compute derived metrics.
select
    vendor_id,
    pickup_datetime,
    dropoff_datetime,
    passenger_count,
    trip_distance,
    pickup_location_id,
    dropoff_location_id,
    payment_type,
    fare_amount,
    tip_amount,
    total_amount
from {{ source('nyc_taxi_public', 'tlc_yellow_trips_2016') }}
where pickup_datetime is not null
  and dropoff_datetime > pickup_datetime
  and trip_distance >= 0
  and fare_amount >= 0
