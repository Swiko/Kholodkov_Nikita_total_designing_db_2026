create or replace function kholodkov_food.rating_change()
returns trigger
language plpgsql
as $$
begin
    if tg_op in ('UPDATE', 'DELETE') then
        if old.entity_type = 'блюдо' then
            update kholodkov_food.product
            set rating = (
                select round(avg(rating), 2)
                from kholodkov_food.review
                where entity_type = 'блюдо' and entity_id = old.entity_id
            )
            where product_id = old.entity_id;
        elsif old.entity_type = 'ресторан' then
            update kholodkov_food.restaurant
            set rating = (
                select round(avg(rating), 2)
                from kholodkov_food.review
                where entity_type = 'ресторан' and entity_id = old.entity_id
            )
            where restaurant_id = old.entity_id;
        end if;
    end if;

    if tg_op in ('INSERT', 'UPDATE') then
        if tg_op = 'INSERT' or new.entity_type is distinct from old.entity_type or new.entity_id is distinct from old.entity_id then
            if new.entity_type = 'блюдо' then
                update kholodkov_food.product
                set rating = (
                    select round(avg(rating), 2)
                    from kholodkov_food.review
                    where entity_type = 'блюдо' and entity_id = new.entity_id
                )
                where product_id = new.entity_id;
            elsif new.entity_type = 'ресторан' then
                update kholodkov_food.restaurant
                set rating = (
                    select round(avg(rating), 2)
                    from kholodkov_food.review
                    where entity_type = 'ресторан' and entity_id = new.entity_id
                )
                where restaurant_id = new.entity_id;
            end if;
        end if;
    end if;

    return null;
end;
$$;

create trigger trg_rating_change
after insert or update or delete on kholodkov_food.review
for each row
execute function kholodkov_food.rating_change();
