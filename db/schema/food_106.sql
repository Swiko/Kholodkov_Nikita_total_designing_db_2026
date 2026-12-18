create or replace function kholodkov_food.get_statistic()
returns table (
    restaurant_name varchar,
    best_product_name varchar,
    total_amount numeric,
    avg_amount numeric,
    best_user varchar
)
language sql
as $$
    with ok_orders as (
        select order_id, restaurant_id, client_id, total_amount
        from kholodkov_food."order"
        where status = 'доставлен'
    ),
    sums as (
        select
            restaurant_id,
            sum(total_amount) as total_amount,
            round(avg(total_amount), 2) as avg_amount
        from ok_orders
        group by restaurant_id
    ),
    top_prod as (
        select distinct on (o.restaurant_id)
            o.restaurant_id,
            p.product_name
        from ok_orders o
        join kholodkov_food.order_structure os on os.order_id = o.order_id
        join kholodkov_food.product p on p.product_id = os.product_id
        group by o.restaurant_id, p.product_id, p.product_name
        order by o.restaurant_id, sum(os.quantity) desc
    ),
    top_client as (
        select distinct on (o.restaurant_id)
            o.restaurant_id,
            c.login
        from ok_orders o
        join kholodkov_food.client c on c.client_id = o.client_id
        group by o.restaurant_id, c.client_id, c.login
        order by o.restaurant_id, count(*) desc
    )
    select
        r.restaurant_name,
        tp.product_name as best_product_name,
        coalesce(s.total_amount, 0) as total_amount,
        coalesce(s.avg_amount, 0) as avg_amount,
        tc.login as best_user
    from kholodkov_food.restaurant r
    left join sums s on s.restaurant_id = r.restaurant_id
    left join top_prod tp on tp.restaurant_id = r.restaurant_id
    left join top_client tc on tc.restaurant_id = r.restaurant_id;
$$;
