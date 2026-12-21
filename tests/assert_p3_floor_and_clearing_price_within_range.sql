-- P3 (error): floors and clearing prices are between 0.01 and 50 USD (0 rows = pass).
-- Bids are checked in a separate test because they only warn.

{{ config(severity='error') }}

with prices as (

    select 'floor' as price_type, auction_id as record_id, request_date as price_date, floor_cpm_usd as cpm_usd
    from {{ ref('stg_ad_funnel__requests') }}

    union all

    select 'clearing_price', impression_id, impression_date, clearing_price_cpm
    from {{ ref('stg_ad_funnel__impressions') }}

)

select * from prices
where (cpm_usd between 0.01 and 50) is not true
