-- Q2 Practice 10: 5 produk terlaris per kategori
with ranked as (
    select
        p.category,
        p.product_name,
        sum(f.total_amount) as total_revenue,
        row_number() over (
            partition by p.category
            order by sum(f.total_amount) desc
        ) as peringkat
    from {{ ref('fact_sales') }}  f
    join {{ ref('dim_product') }} p on f.product_id = p.product_id
    group by p.category, p.product_name
)
select category, peringkat, product_name, total_revenue
from ranked
where peringkat <= 5
order by category, peringkat