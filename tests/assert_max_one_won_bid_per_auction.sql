-- Business rule: an auction has at most one winning bid.
-- Returns the auctions that break the rule (0 rows = pass).

{{ config(severity='error') }}

select
    auction_id,
    count(*) as won_bids
from {{ ref('stg_ad_funnel__bids') }}
where bid_status = 'won'
group by auction_id
having count(*) > 1
