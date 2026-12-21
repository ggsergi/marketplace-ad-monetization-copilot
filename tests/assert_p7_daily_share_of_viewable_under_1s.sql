-- P7: on any day, at most 1% of viewable impressions were in view for less than 1000 ms (0 rows = pass).
-- is_viewable is the source of truth (it is what the buyer pays for).
-- Known discrepancy: about 0.5% of viewable impressions are under 1000 ms.

{{ config(severity='warn') }}

with daily as (

    select
        request_date,
        countif(is_viewable) as viewable_impressions,
        countif(is_viewable and (in_view_ms >= 1000) is not true) as viewable_under_1s
    from {{ ref('fct_ad_auctions') }}
    group by request_date

)

select
    *,
    safe_divide(viewable_under_1s, viewable_impressions) as share_under_1s
from daily
where safe_divide(viewable_under_1s, viewable_impressions) > 0.01
