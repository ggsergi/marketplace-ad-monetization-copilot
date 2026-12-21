-- Business rule: an impression can only come from a winning bid.
-- Returns the impressions whose bid is not 'won' (0 rows = pass).

{{ config(severity='warn') }}

select
    impressions.impression_id,
    impressions.auction_id,
    impressions.bid_id,
    bids.bid_status
from {{ ref('stg_ad_funnel__impressions') }} as impressions
left join {{ ref('stg_ad_funnel__bids') }} as bids
    on impressions.bid_id = bids.bid_id
-- "is distinct from" also catches impressions with no matching bid
where bids.bid_status is distinct from 'won'
