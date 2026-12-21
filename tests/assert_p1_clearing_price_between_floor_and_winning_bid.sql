-- P1: floor <= clearing price <= winning bid, for served impressions (0 rows = pass).
-- "is not true" also returns rows with a missing price.

{{ config(severity='error') }}

select
    auction_id,
    ad_unit_id,
    request_date,
    floor_cpm_usd,
    clearing_price_cpm_usd,
    winning_bid_cpm_usd
from {{ ref('fct_ad_auctions') }}
where is_rendered
    and (
        floor_cpm_usd <= clearing_price_cpm_usd
        and clearing_price_cpm_usd <= winning_bid_cpm_usd
    ) is not true
