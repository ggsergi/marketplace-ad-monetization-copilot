-- P6: a click happens after its impression (0 rows = pass).

{{ config(severity='error') }}

select
    clicks.click_id,
    clicks.impression_id,
    impressions.impressed_at,
    clicks.clicked_at
from {{ ref('stg_ad_funnel__clicks') }} as clicks
left join {{ ref('stg_ad_funnel__impressions') }} as impressions
    on clicks.impression_id = impressions.impression_id
where (clicks.clicked_at > impressions.impressed_at) is not true
