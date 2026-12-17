-- One row per impression (0 or 1 per auction). Rename only: raw types are already correct.

with source as (

    select * from {{ source('raw', 'raw_ad_impressions') }}

),

renamed as (

    select
        -- keys
        impression_id,
        auction_id,
        bid_id,
        publisher_id,
        ad_unit_id,
        ssp_id,
        dsp_id,
        campaign_id,

        -- attributes
        is_viewable,

        -- measures
        clearing_price_cpm,  -- currency not confirmed yet (spec 01, open question 1)
        in_view_ms,

        -- time
        impression_ts as impressed_at,
        dt as impression_date,
        loaded_at as _loaded_at

    from source

)

select * from renamed
