-- One row per auction (= ad request), including auctions without bids.

{{ config(
    materialized='table',
    partition_by={'field': 'request_date', 'data_type': 'date'},
    cluster_by=['ad_unit_id']
) }}

with requests as (

    select * from {{ ref('stg_ad_funnel__requests') }}

),

bids as (

    select * from {{ ref('int_ad_funnel__bids_by_auction') }}

),

impressions as (

    select * from {{ ref('stg_ad_funnel__impressions') }}

),

clicks as (

    select * from {{ ref('stg_ad_funnel__clicks') }}

),

-- Every join is 1 to 0-or-1 (tested upstream), so the auction grain is kept
joined as (

    select
        -- keys
        requests.auction_id,
        requests.publisher_id,
        requests.ad_unit_id,
        requests.page_view_id,
        requests.anonymous_id,
        bids.winning_bid_id,
        bids.winning_dsp_id,
        impressions.impression_id,

        -- request attributes
        requests.ad_size,
        requests.slot_name,
        requests.slot_position,
        requests.is_above_fold,
        requests.layout_version,
        requests.page_type,
        requests.device_type,
        requests.country,

        -- funnel flags
        bids.auction_id is not null as has_bid,
        bids.winning_bid_id is not null as has_won_bid,
        impressions.impression_id is not null as is_rendered,
        clicks.click_id is not null as is_clicked,
        impressions.is_viewable,
        coalesce(bids.is_outlier_bid, false) as is_outlier_bid,

        -- bid measures
        coalesce(bids.n_bids, 0) as n_bids,
        coalesce(bids.n_bidders, 0) as n_bidders,
        coalesce(bids.n_timeout_bids, 0) as n_timeout_bids,
        coalesce(bids.n_below_floor_bids, 0) as n_below_floor_bids,
        bids.avg_response_ms,

        -- prices
        requests.floor_cpm_usd,
        bids.max_bid_cpm_usd,
        bids.second_bid_cpm_usd,
        bids.winning_bid_cpm_usd,
        impressions.clearing_price_cpm as clearing_price_cpm_usd,

        impressions.in_view_ms,

        -- time
        requests.requested_at,
        requests.request_date,
        impressions.impressed_at

    from requests
    left join bids
        on requests.auction_id = bids.auction_id
    left join impressions
        on requests.auction_id = impressions.auction_id
    left join clicks
        on impressions.impression_id = clicks.impression_id

),

final as (

    select
        *,

        -- the only official revenue
        if(is_rendered, clearing_price_cpm_usd / 1000, 0) as billable_revenue_usd,

        if(has_won_bid, winning_bid_cpm_usd / 1000, 0) as won_bid_value_usd,

        -- upper bound: uses the bid, because there is no clearing price without an impression
        if(has_won_bid and not is_rendered, winning_bid_cpm_usd / 1000, 0) as unrendered_revenue_loss_usd,

        if(is_rendered and is_viewable, clearing_price_cpm_usd / 1000, 0) as viewable_revenue_usd

    from joined

)

select * from final
