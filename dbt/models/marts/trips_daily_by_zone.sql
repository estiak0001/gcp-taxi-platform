select
    pickup_date,
    pickup_location_id,
    count(*) as trip_count,
    sum(fare_amount) as total_fare,
    sum(tip_amount) as total_tips,
    avg(trip_duration_minutes) as avg_trip_duration_minutes
from {{ ref('fact_trips') }}
group by pickup_date, pickup_location_id
