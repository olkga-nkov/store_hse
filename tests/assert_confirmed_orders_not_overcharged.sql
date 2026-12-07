{{ config(severity='warn') }}

select *
from {{ ref('fct_orders') }}
where is_confirmed
  and net_paid_amount > order_amount + 0.01
