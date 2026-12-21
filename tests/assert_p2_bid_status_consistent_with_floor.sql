-- P2: won and lost bids are at or above the floor, below_floor bids are under it (0 rows = pass).
-- Timeout bids have no rule.

{{ config(severity='error') }}

select
    bids.bid_id,
    bids.auction_id,
    bids.bid_status,
    bids.bid_price_cpm as bid_price_cpm_usd,
    requests.floor_cpm_usd
from {{ ref('stg_ad_funnel__bids') }} as bids
left join {{ ref('stg_ad_funnel__requests') }} as requests
    on bids.auction_id = requests.auction_id
where (
        bids.bid_status in ('won', 'lost')
        and (bids.bid_price_cpm >= requests.floor_cpm_usd) is not true
    )
    or (
        bids.bid_status = 'below_floor'
        and (bids.bid_price_cpm < requests.floor_cpm_usd) is not true
    )
