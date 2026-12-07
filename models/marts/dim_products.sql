{{ config(distributed_replicated=true, orientation='column') }}

select
    p.product_id,
    p.product_name,
    p.brand,
    c.category_name,
    c.parent_category_name,
    c.root_category_name
from {{ ref('stg_shop__products') }} as p
left join {{ ref('int_category_hierarchy') }} as c
    on p.category = c.category_name
