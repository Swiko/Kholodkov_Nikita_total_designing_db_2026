create or replace procedure kholodkov_food.insert_test_data(value int)
language plpgsql
as $$
declare
    l_clients uuid[]; l_couriers uuid[]; l_cats uuid[]; l_r_addrs uuid[]; l_c_addrs uuid[]; l_rests uuid[]; l_orders uuid[];
    l_id uuid; l_cid uuid; l_rid uuid; l_crid uuid; l_aid uuid; l_oid uuid; l_pid uuid;
    l_ca uuid[]; l_rp uuid[]; l_rpr numeric[];
    l_hire date; l_fire date; l_cstat kholodkov_food.courier_status;
    l_ots timestamp; l_dts timestamp; l_ostat kholodkov_food.order_status;
    l_osum numeric(12,2); l_comm numeric(12,2); l_tot numeric(12,2); l_qty numeric(8,2); l_pr numeric(10,2);
    l_items int; l_rtype kholodkov_food.review_entity_type; l_rent uuid;
    l_m record; l_c record; l_cnt int; l_csum numeric(12,2); l_coef numeric(2,1);
    k int; m int; pos int;
begin
    if value is null or value between -2147483648 and 0 then
        raise exception 'Параметр value должен быть положительным';
    end if;

    with ins as (
        insert into kholodkov_food.product_category (product_category_id, product_category_name)
        select exts.uuid_generate_v4(), 'Категория_' || substr(md5(random()::text), 1, 8)
        from generate_series(1, value) returning product_category_id
    )
    select array_agg(product_category_id) into l_cats from ins;

    for k in 1..value loop
        l_id := exts.uuid_generate_v4();
        l_hire := current_date - (1 + floor(random() * 175))::int;
        l_cstat := case when k = 1 then 'свободен'::kholodkov_food.courier_status
                        else (enum_range(null::kholodkov_food.courier_status))[1 + floor(random() * 4)::int] end;
        l_fire := case when l_cstat = 'уволен' then l_hire + floor(random() * (current_date - l_hire + 1))::int else null end;

        insert into kholodkov_food.courier values (
            l_id, 'Курьеров_' || substr(l_id::text, 1, 5), 'Имя_' || k,
            case when random() between 0 and 0.75 then 'Отчество_' || k else null end,
            '+79' || lpad(floor(random() * 1000000000)::bigint::text, 9, '0'),
            l_cstat, l_hire, l_fire, 0.1
        );
        l_couriers := array_append(l_couriers, l_id);
    end loop;

    for k in 1..(value * 5) loop
        l_id := exts.uuid_generate_v4();
        insert into kholodkov_food.address values (
            l_id, 'ул. ' || substr(md5(random()::text), 1, 9), (1 + floor(random() * 120))::text,
            case when random() between 0 and 0.65 then (1 + floor(random() * 250))::text else null end
        );
        if k between 1 and value then
            l_r_addrs := array_append(l_r_addrs, l_id);
        else
            l_c_addrs := array_append(l_c_addrs, l_id);
        end if;
    end loop;

    for k in 1..value loop
        l_id := exts.uuid_generate_v4();
        insert into kholodkov_food.restaurant values (
            l_id, 'Кафе_' || substr(l_id::text, 1, 7), l_r_addrs[k], 'Описание заведения ' || k,
            make_time(7 + floor(random() * 4)::int, 0, 0), make_time(20 + floor(random() * 4)::int, 0, 0),
            'ИНН ' || (1000000000 + floor(random() * 8999999999)::bigint)::text, null,
            (enum_range(null::kholodkov_food.restaurant_status))[1 + floor(random() * 2)::int]
        );
        l_rests := array_append(l_rests, l_id);
    end loop;

    for k in 1..value loop
        l_id := exts.uuid_generate_v4();
        insert into kholodkov_food.client values (
            l_id, 'client_' || substr(l_id::text, 1, 10), md5(random()::text),
            '+78' || lpad(floor(random() * 1000000000)::bigint::text, 9, '0')
        );
        l_clients := array_append(l_clients, l_id);

        for m in 1..4 loop
            pos := ((k - 1) * 4 + m - 1) % (value * 4) + 1;
            insert into kholodkov_food.client_address values (l_id, l_c_addrs[pos]) on conflict do nothing;
        end loop;
    end loop;

    for k in 1..(value * 5) loop
        l_id := exts.uuid_generate_v4();
        l_rid := l_rests[((k - 1) % value) + 1];
        l_aid := l_cats[1 + floor(random() * value)::int];
        insert into kholodkov_food.product values (
            l_id, 'Блюдо_' || substr(l_id::text, 1, 7), l_aid, round((300 + random() * 1200)::numeric, 2), l_rid,
            case when random() between 0 and 0.6 then 'https://foodexpress.local' || substr(l_id::text, 1, 8) || '.png' else null end,
            null, (enum_range(null::kholodkov_food.product_status))[1 + floor(random() * 3)::int], 'Состав блюда ' || k
        );
    end loop;

    for k in 1..(value * 5) loop
        l_oid := exts.uuid_generate_v4();
        l_cid := l_clients[1 + floor(random() * value)::int];
        l_rid := l_rests[1 + floor(random() * value)::int];
        l_crid := l_couriers[1 + floor(random() * value)::int];

        select array_agg(address_id) into l_ca from kholodkov_food.client_address where client_id = l_cid;
        l_aid := l_ca[1 + floor(random() * array_length(l_ca, 1))::int];

        select array_agg(product_id), array_agg(price) into l_rp, l_rpr from kholodkov_food.product where restaurant_id = l_rid;
        l_items := least(array_length(l_rp, 1), 2 + floor(random() * 3)::int);
        l_osum := 0;

        for m in 1..l_items loop
            l_pr := l_rpr[m];
            l_qty := greatest(1, ceil(1000.0 / (l_items * l_pr)));
            l_osum := l_osum + round(l_pr * l_qty, 2);
        end loop;

        l_comm := round(l_osum * 0.10, 2);
        l_tot := round(l_osum + l_comm, 2);
        l_ots := localtimestamp - (random() * 178) * interval '1 day';

        if random() between 0 and 0.75 then
            l_ostat := 'доставлен';
            l_dts := l_ots + (25 + floor(random() * 50)) * interval '1 minute';
        else
            l_ostat := (enum_range(null::kholodkov_food.order_status))[1 + floor(random() * 5)::int];
            l_dts := case when l_ostat = 'доставлен' then l_ots + interval '45 minutes' else null end;
        end if;

        insert into kholodkov_food."order" values (
            l_oid, l_crid, l_cid, l_aid, l_rid, l_ots, l_dts, l_osum, l_comm, l_tot, l_ostat, 'оплачен', 'Заказ ' || k
        );
        l_orders := array_append(l_orders, l_oid);

        for m in 1..l_items loop
            l_pid := l_rp[m];
            l_pr := l_rpr[m];
            l_qty := greatest(1, ceil(1000.0 / (l_items * l_pr)));
            insert into kholodkov_food.order_structure values (l_oid, l_pid, l_qty);
        end loop;

        insert into kholodkov_food.payment values (
            exts.uuid_generate_v4(), l_oid, (enum_range(null::kholodkov_food.payment_type))[1 + floor(random() * 3)::int],
            l_tot, 'tr_' || replace(exts.uuid_generate_v4()::text, '-', ''), l_ots + interval '2 minutes', 'успех'
        );
    end loop;

    for k in 1..(value * 5) loop
        l_oid := l_orders[k];
        select client_id, restaurant_id, order_timestamp into l_cid, l_rid, l_ots from kholodkov_food."order" where order_id = l_oid;
        l_rtype := (enum_range(null::kholodkov_food.review_entity_type))[1 + floor(random() * 3)::int];
        if l_rtype = 'заказ' then
            l_rent := l_oid;
        elsif l_rtype = 'ресторан' then
            l_rent := l_rid;
        else
            select product_id into l_rent from kholodkov_food.order_structure where order_id = l_oid limit 1;
        end if;

        insert into kholodkov_food.review values (
            exts.uuid_generate_v4(), l_cid, l_ots + interval '3 hours', l_rent, l_rtype, l_oid, 'Текст отзыва ' || k,
            case when random() between 0 and 0.25 then 'https://foodexpress.local_' || k || '.jpg' else null end,
            (1 + floor(random() * 5))::numeric
        );
    end loop;

    for l_c in select courier_id, status from kholodkov_food.courier where courier_id = any(l_couriers) loop
        l_coef := 0.1;
        for l_m in
            select extract(year from dt)::int as y, extract(month from dt)::int as m
            from generate_series(date_trunc('month', current_date - interval '5 months'), date_trunc('month', current_date), interval '1 month') as dt
            order by y, m
        loop
            select count(*), coalesce(sum(commission), 0) into l_cnt, l_csum
            from kholodkov_food."order"
            where courier_id = l_c.courier_id and status = 'доставлен'
              and extract(year from order_timestamp) = l_m.y and extract(month from order_timestamp) = l_m.m;

            insert into kholodkov_food.courier_pay values (l_m.y, l_m.m, l_c.courier_id, round(l_coef * l_csum, 2), l_coef)
            on conflict (year, month, courier_id) do update set amount = excluded.amount, coefficient_used = excluded.coefficient_used;

            if l_c.status is distinct from 'уволен' then
                l_coef := case when l_cnt between 0 and 150 then 0.1 when l_cnt between 151 and 250 then 0.2 when l_cnt between 251 and 500 then 0.3 else 0.5 end;
            end if;
        end loop;
        update kholodkov_food.courier set coefficient = l_coef where courier_id = l_c.courier_id;
    end loop;
end;
$$;
