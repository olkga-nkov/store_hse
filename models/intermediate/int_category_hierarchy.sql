with categories as (
    select *
    from {{ ref('stg_shop__product_categories') }}
)
select
    c.category_id,
    c.category_name,
    p.category_name as parent_category_name,
    coalesce(r.category_name, p.category_name, c.category_name) as root_category_name
from categories as c
left join categories as p
    on c.parent_category_id = p.category_id
left join categories as r
    on p.parent_category_id = r.category_id
