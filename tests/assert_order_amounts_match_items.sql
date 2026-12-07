with order_totals as (
    select sum(order_amount) as orders_total
    from {{ ref('fct_orders') }}
),
item_totals as (
    select sum(line_amount) as items_total
    from {{ ref('fct_order_items') }}
)
select
    orders_total,
    items_total
from order_totals
cross join item_totals
where abs(orders_total - items_total) > 0.01
