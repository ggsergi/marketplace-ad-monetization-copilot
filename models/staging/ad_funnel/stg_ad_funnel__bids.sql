-- One row per bid (0 to 13 bids per auction). Rename only: raw types are already correct.

with source as (

    select * from {{ source('raw', 'raw_ad_bids') }}

),

renamed as (

    select
        -- keys
        bid_id,
        auction_id,
        ssp_id,
        dsp_id,
        campaign_id,

        -- attributes
        bid_status,

        -- measures
        bid_price_cpm,  -- USD (spec 02, decision 1)
        response_ms,

        -- time
        bid_ts as bid_at,
        dt as bid_date,
        loaded_at as _loaded_at

    from source

)

select * from renamed
