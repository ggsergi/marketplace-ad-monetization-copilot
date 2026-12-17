-- One row per auction (ad request). Rename only: raw types are already correct.

with source as (

    select * from {{ source('raw', 'raw_ad_requests') }}

),

renamed as (

    select
        -- keys
        auction_id,
        publisher_id,
        ad_unit_id,
        page_view_id,
        anonymous_id,

        -- attributes
        ad_size,
        slot_name,
        slot_position,
        is_above_fold,
        layout_version,
        page_type,
        device_type,
        country,

        -- measures
        floor_cpm_usd,

        -- time
        request_ts as requested_at,
        dt as request_date,
        loaded_at as _loaded_at

    from source

)

select * from renamed
