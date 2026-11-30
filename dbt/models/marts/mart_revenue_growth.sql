-- Q3 Practice 10: pertumbuhan revenue bulan ke bulan (LAG)
with monthly as (
    select
        d.ym,
        sum(f.total_amount) as revenue
    from {{ ref('fact_sales') }} f
    join {{ ref('dim_date') }}   d on f.date_key = d.date_key
    group by d.ym
)
select
    ym,
    revenue,
    lag(revenue) over (order by ym)             as revenue_bulan_lalu,
    revenue - lag(revenue) over (order by ym)   as selisih,
    round(
        (revenue - lag(revenue) over (order by ym)) * 100.0
        / lag(revenue) over (order by ym),
    2)                                          as pct_growth
from monthly
order by ym