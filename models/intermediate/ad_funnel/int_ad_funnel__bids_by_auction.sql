-- One row per auction that received at least one bid.
-- Bids are aggregated here BEFORE joining, so the auction grain is never fanned out.

with bids as (

    select * from {{ ref('stg_ad_funnel__bids') }}

),

aggregated as (

    select
        -- keys
        auction_id,

        -- volumes
        count(*) as n_bids,
        count(distinct dsp_id) as n_bidders,
        countif(bid_status = 'timeout') as n_timeout_bids,
        countif(bid_status = 'below_floor') as n_below_floor_bids,

        -- bids are flagged, never removed
        coalesce(logical_or(bid_price_cpm > 50), false) as is_outlier_bid,

        -- two highest prices among non-timeout bids (ties keep both)
        array_agg(
            if(bid_status != 'timeout', bid_price_cpm, null)
            ignore nulls
            order by bid_price_cpm desc
            limit 2
        ) as top_bids,

        -- winning bid (max 1 per auction, tested in staging)
        max(if(bid_status = 'won', bid_id, null)) as winning_bid_id,
        max(if(bid_status = 'won', dsp_id, null)) as winning_dsp_id,
        max(if(bid_status = 'won', bid_price_cpm, null)) as winning_bid_cpm_usd,

        avg(response_ms) as avg_response_ms

    from bids
    group by auction_id

)

select
    auction_id,
    n_bids,
    n_bidders,
    n_timeout_bids,
    n_below_floor_bids,
    is_outlier_bid,
    top_bids[safe_offset(0)] as max_bid_cpm_usd,
    top_bids[safe_offset(1)] as second_bid_cpm_usd,
    winning_bid_id,
    winning_dsp_id,
    winning_bid_cpm_usd,
    avg_response_ms
from aggregated
