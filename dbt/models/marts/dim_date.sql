-- Native BigQuery date-array generation (GENERATE_DATE_ARRAY) rather than a
-- dbt_utils dependency, same reasoning as the retail-lakehouse project's
-- dim_date: one fewer package dependency for a single spine table.
select
    d as date_day,
    extract(year from d) as year,
    extract(quarter from d) as quarter,
    extract(month from d) as month,
    extract(day from d) as day_of_month,
    extract(dayofweek from d) as day_of_week
from unnest(generate_date_array('2009-01-01', '2030-12-31')) as d
