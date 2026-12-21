-- P3 (warn): bids are between 0.01 and 50 USD (0 rows = pass).
-- Bids above 50 USD are kept and flagged with is_outlier_bid.

{{ config(severity='warn') }}

select
    bid_id,
    auction_id,
    bid_date,
    bid_status,
    bid_price_cpm as bid_price_cpm_usd
from {{ ref('stg_ad_funnel__bids') }}
where (bid_price_cpm between 0.01 and 50) is not true
