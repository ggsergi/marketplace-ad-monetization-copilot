-- One row per click (0 or 1 per impression). Rename only: raw types are already correct.

with source as (

    select * from {{ source('raw', 'raw_ad_clicks') }}

),

renamed as (

    select
        -- keys
        click_id,
        impression_id,
        auction_id,
        ad_unit_id,
        campaign_id,

        -- time
        click_ts as clicked_at,
        dt as click_date,
        loaded_at as _loaded_at

    from source

)

select * from renamed
