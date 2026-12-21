-- One row per ad unit and day (day of the ad request).
-- Ratios cannot be averaged across rows: recompute them from the numerators and denominators.

{{ config(materialized='table') }}

with auctions as (

    select * from {{ ref('fct_ad_auctions') }}

),

daily as (

    select
        ad_unit_id,
        request_date,

        -- volumes
        count(*) as requests,
        countif(has_bid) as auctions_with_bids,
        countif(has_won_bid) as auctions_won,
        countif(is_rendered) as impressions,
        countif(is_viewable) as viewable_impressions,
        countif(is_clicked) as clicks,
        sum(n_bids) as bids,
        sum(n_timeout_bids) as timeout_bids,
        sum(n_below_floor_bids) as below_floor_bids,

        -- revenue
        sum(billable_revenue_usd) as billable_revenue_usd,
        sum(won_bid_value_usd) as won_bid_value_usd,
        sum(unrendered_revenue_loss_usd) as unrendered_revenue_loss_usd,
        sum(viewable_revenue_usd) as viewable_revenue_usd,

        -- prices
        avg(floor_cpm_usd) as avg_floor_cpm_usd

    from auctions
    group by ad_unit_id, request_date

)

select
    concat(ad_unit_id, '|', cast(request_date as string)) as ad_unit_day_key,
    *,

    -- funnel ratios (fill = match x render)
    safe_divide(auctions_won, requests) as match_rate,
    safe_divide(impressions, auctions_won) as render_rate,
    safe_divide(impressions, requests) as fill_rate,

    -- yield
    safe_divide(billable_revenue_usd, impressions) * 1000 as ecpm_usd,
    safe_divide(billable_revenue_usd, requests) * 1000 as rpm_usd,

    -- demand and quality
    safe_divide(bids, requests) as bid_density,
    safe_divide(timeout_bids, bids) as timeout_rate,
    safe_divide(below_floor_bids, bids) as below_floor_rate,
    safe_divide(viewable_impressions, impressions) as viewability_rate,
    safe_divide(clicks, impressions) as ctr

from daily
