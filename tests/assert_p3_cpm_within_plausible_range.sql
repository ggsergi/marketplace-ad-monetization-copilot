-- P3: every CPM (floor, bid, clearing price) is between 0.01 and 50 USD (0 rows = pass).

{{ config(severity='error') }}

with prices as (

    select 'floor' as price_type, auction_id as record_id, request_date as price_date, floor_cpm_usd as cpm_usd
    from {{ ref('stg_ad_funnel__requests') }}

    union all

    select 'bid', bid_id, bid_date, bid_price_cpm
    from {{ ref('stg_ad_funnel__bids') }}

    union all

    select 'clearing_price', impression_id, impression_date, clearing_price_cpm
    from {{ ref('stg_ad_funnel__impressions') }}

)

select * from prices
where (cpm_usd between 0.01 and 50) is not true
