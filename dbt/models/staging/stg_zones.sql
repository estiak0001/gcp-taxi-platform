select
    zone_id as location_id,
    zone_name,
    borough
from {{ source('nyc_taxi_public', 'taxi_zone_geom') }}
