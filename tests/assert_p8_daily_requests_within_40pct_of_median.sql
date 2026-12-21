-- P8: daily requests of an ad unit deviate less than 40% from the median of its previous 7 days (0 rows = pass).
-- Only when that median is at least 500 requests, from day 8 of data onwards.
-- The minimum applies to the median, not to the day, so collapses are detected.
-- Limitation: a day with no requests at all has no row, so it is not checked.

{{ config(severity='warn') }}

with daily as (

    select
        ad_unit_id,
        request_date,
        requests,
        min(request_date) over () as first_date
    from {{ ref('mart_ad_yield_daily') }}

),

-- one row per ad unit, day and available day among the previous 7
history as (

    select
        today.ad_unit_id,
        today.request_date,
        today.requests,
        percentile_cont(past.requests, 0.5) over (
            partition by today.ad_unit_id, today.request_date
        ) as median_requests
    from daily as today
    inner join daily as past
        on today.ad_unit_id = past.ad_unit_id
        and date_diff(today.request_date, past.request_date, day) between 1 and 7
    where today.request_date >= date_add(today.first_date, interval 7 day)

)

select distinct
    ad_unit_id,
    request_date,
    requests,
    median_requests,
    round(safe_divide(requests, median_requests) - 1, 3) as deviation
from history
where median_requests >= 500
    and abs(safe_divide(requests, median_requests) - 1) >= 0.4
