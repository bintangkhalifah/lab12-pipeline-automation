-- Q1 Practice 10: penjualan per region per bulan
select
    c.region,
    d.ym                  as bulan,
    sum(f.total_amount)   as total_penjualan,
    count(f.order_id)     as jumlah_transaksi
from {{ ref('fact_sales') }}   f
join {{ ref('dim_customer') }} c on f.customer_id = c.customer_id
join {{ ref('dim_date') }}     d on f.date_key    = d.date_key
group by c.region, d.ym
order by d.ym, c.region