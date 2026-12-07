{{ config(distributed_replicated=true, orientation='column') }}

with customers as (

    select *
    from {{ ref('stg_shop__customers') }}

),

confirmed_orders as (

    select
        customer_id,
        order_id,
        ordered_at,
        order_amount
    from {{ ref('int_orders_with_payments') }}
    where is_confirmed
      and not is_test_order

),

customer_stats as (

    select
        customer_id,
        count(*) as confirmed_orders_count,
        sum(order_amount) as confirmed_revenue,
        min(ordered_at) as first_confirmed_at
    from confirmed_orders
    group by customer_id

),

first_orders as (

    select
        customer_id,
        order_id as first_confirmed_order_id,
        row_number() over (
            partition by customer_id
            order by ordered_at, order_id
        ) as rn
    from confirmed_orders

)

select
    c.customer_id,
    c.registered_at,
    c.registration_date,
    c.city,
    c.acquisition_channel,
    fo.first_confirmed_order_id,
    cs.first_confirmed_at,
    coalesce(cs.confirmed_orders_count, 0) as confirmed_orders_count,
    coalesce(cs.confirmed_revenue, 0) as confirmed_revenue,
    coalesce(cs.confirmed_orders_count, 0) > 0 as is_buyer

from customers as c
left join customer_stats as cs
    on c.customer_id = cs.customer_id
left join first_orders as fo
    on c.customer_id = fo.customer_id
   and fo.rn = 1
