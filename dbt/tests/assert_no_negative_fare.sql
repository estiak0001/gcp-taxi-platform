-- Singular test: fails if any row is returned. fare_amount should never be
-- negative by the time it reaches the fact table.
select *
from {{ ref('fact_trips') }}
where fare_amount < 0
