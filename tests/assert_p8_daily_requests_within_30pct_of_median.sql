-- P8: daily requests of an ad unit stay within +/-30% of the median of the same weekday
-- in the previous 4 weeks, from day 29 of data onwards (0 rows = pass).
-- Limitation: an ad unit with no requests at all on a day has no row, so it is not checked.

{{ config(severity='warn') }}

with daily as (

    select
        ad_unit_id,
        request_date,
        requests,
        min(request_date) over () as first_date
    from {{ ref('mart_ad_yield_daily') }}

),

-- one row per ad unit, day and available previous same weekday (7, 14, 21, 28 days before)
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
        and date_diff(today.request_date, past.request_date, day) in (7, 14, 21, 28)
    where today.request_date >= date_add(today.first_date, interval 28 day)

)

select distinct
    ad_unit_id,
    request_date,
    requests,
    median_requests,
    round(requests / median_requests - 1, 3) as deviation
from history
where requests not between 0.7 * median_requests and 1.3 * median_requests
