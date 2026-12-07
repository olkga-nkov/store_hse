{{ config(distributed_by='order_id', orientation='column') }}

with orders as (

    select *
    from {{ ref('int_orders_with_payments') }}

),

items as (

    select
        order_id,
        count(distinct product_id) as items_count
    from {{ ref('stg_shop__order_items') }}
    group by order_id

)

select
    o.order_id,
    o.customer_id,
    o.order_date,
    o.ordered_at,
    o.order_status,
    o.order_amount,
    o.paid_amount,
    o.refunded_amount,
    o.net_paid_amount,
    o.successful_payments_count,
    o.first_paid_at,
    coalesce(i.items_count, 0) as items_count,
    o.is_confirmed

from orders as o
left join items as i
    on o.order_id = i.order_id

where not o.is_test_order
