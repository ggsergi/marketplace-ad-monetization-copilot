-- Totals of the daily mart match their upstream models (0 rows = pass).
-- Revenue allows a 0.01 USD difference because FLOAT64 sums are not exact.

with mart as (

    select
        sum(impressions) as impressions,
        sum(billable_revenue_usd) as billable_revenue_usd
    from {{ ref('mart_ad_yield_daily') }}

),

upstream as (

    select
        (select count(*) from {{ ref('stg_ad_funnel__impressions') }}) as impressions,
        (select sum(billable_revenue_usd) from {{ ref('fct_ad_auctions') }}) as billable_revenue_usd

)

select
    mart.impressions as mart_impressions,
    upstream.impressions as upstream_impressions,
    mart.billable_revenue_usd as mart_revenue_usd,
    upstream.billable_revenue_usd as upstream_revenue_usd
from mart
cross join upstream
where mart.impressions != upstream.impressions
    or (abs(mart.billable_revenue_usd - upstream.billable_revenue_usd) <= 0.01) is not true
