select location_id, zone_name, borough
from {{ ref('stg_zones') }}
