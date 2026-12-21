-- P4: every auction has a floor above 0 (0 rows = pass).
-- The dataset has no house ads or backfill, which would be the documented exception.

{{ config(severity='error') }}

select
    auction_id,
    ad_unit_id,
    request_date,
    floor_cpm_usd
from {{ ref('fct_ad_auctions') }}
where (floor_cpm_usd > 0) is not true
