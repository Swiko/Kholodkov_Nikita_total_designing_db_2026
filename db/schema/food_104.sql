create or replace procedure kholodkov_food.add_product(
    p_product_name varchar,
    p_product_category_id uuid,
    p_price numeric,
    p_restaurant_id uuid,
    p_photo_url text default null,
    p_rating numeric default null,
    p_status kholodkov_food.product_status default 'доступно',
    p_description text default ''
)
language plpgsql
as $$
begin
    if not exists (select 1 from kholodkov_food.restaurant where restaurant_id = p_restaurant_id) then
        raise exception 'Указанный ресторан (%) не существует', p_restaurant_id;
    end if;

    if not exists (select 1 from kholodkov_food.product_category where product_category_id = p_product_category_id) then
        raise exception 'Указанная категория (%) не существует', p_product_category_id;
    end if;

    insert into kholodkov_food.product (
        product_id, product_name, product_category_id, price,
        restaurant_id, photo_url, rating, status, description
    ) values (
        exts.uuid_generate_v4(), p_product_name, p_product_category_id, p_price,
        p_restaurant_id, p_photo_url, p_rating, p_status, coalesce(p_description, '')
    );
end;
$$;
