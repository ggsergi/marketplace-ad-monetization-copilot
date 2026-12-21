-- P5: an impression happens after its request and at most 60 minutes later (0 rows = pass).
-- Otherwise it is a late event.

{{ config(severity='warn') }}

select
    auction_id,
    impression_id,
    requested_at,
    impressed_at,
    timestamp_diff(impressed_at, requested_at, second) as seconds_to_impression
from {{ ref('fct_ad_auctions') }}
where is_rendered
    and (
        impressed_at > requested_at
        and impressed_at <= timestamp_add(requested_at, interval 60 minute)
    ) is not true
