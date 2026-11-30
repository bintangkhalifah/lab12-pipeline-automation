-- Q4 Practice 10: customer dengan nilai belanja tertinggi
select
    row_number() over (order by sum(f.total_amount) desc) as peringkat,
    c.customer_id,
    c.customer_name,
    c.region,
    count(f.order_id)     as jumlah_transaksi,
    sum(f.total_amount)   as total_belanja
from {{ ref('fact_sales') }}   f
join {{ ref('dim_customer') }} c on f.customer_id = c.customer_id
group by c.customer_id, c.customer_name, c.region
order by total_belanja desc