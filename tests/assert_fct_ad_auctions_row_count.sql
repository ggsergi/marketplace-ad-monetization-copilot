-- fct_ad_auctions keeps every ad request, no more and no less (0 rows = pass).

with counts as (

    select
        (select count(*) from {{ ref('fct_ad_auctions') }}) as fct_rows,
        (select count(*) from {{ ref('stg_ad_funnel__requests') }}) as request_rows

)

select * from counts
where fct_rows != request_rows
