-- P7: a viewable impression was in view for at least 1000 ms, display standard (0 rows = pass).

{{ config(severity='error') }}

select
    auction_id,
    impression_id,
    ad_unit_id,
    is_viewable,
    in_view_ms
from {{ ref('fct_ad_auctions') }}
where is_viewable
    and (in_view_ms >= 1000) is not true
