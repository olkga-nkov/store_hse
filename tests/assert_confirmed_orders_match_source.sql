with source_confirmed_orders as (
    select
        o.order_id,
        o.total_amount
    from {{ source('shop', 'orders') }} as o
    where o.status = 'paid'
      and exists (
          select 1
          from {{ source('shop', 'payments') }} as p
          where p.order_id = o.order_id
            and p.payment_status = 'success'
            and p.amount > 0
      )
),
source_totals as (
    select
        count(*) as source_orders_count,
        sum(total_amount) as source_revenue
    from source_confirmed_orders
),
mart_totals as (
    select
        count(*) as mart_orders_count,
        sum(order_amount) as mart_revenue
    from {{ ref('fct_orders') }}
    where is_confirmed
)
select
    source_orders_count,
    source_revenue,
    mart_orders_count,
    mart_revenue
from source_totals
cross join mart_totals
where source_orders_count != mart_orders_count
   or abs(source_revenue - mart_revenue) > 0.01
