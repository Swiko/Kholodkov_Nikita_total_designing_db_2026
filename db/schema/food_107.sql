create or replace procedure kholodkov_food.courier_salary()
language plpgsql
as $$
declare
    l_year int := extract(year from current_date)::int;
    l_month int := extract(month from current_date)::int;
    l_row record;
    l_pay numeric(12, 2);
    l_next_coef numeric(2, 1);
begin
    for l_row in
        select
            c.courier_id,
            c.status,
            c.coefficient,
            count(o.order_id) as cnt,
            coalesce(sum(o.commission), 0) as comm_sum
        from kholodkov_food.courier c
        left join kholodkov_food."order" o
            on o.courier_id = c.courier_id
            and o.status = 'доставлен'
            and extract(year from o.order_timestamp) = l_year
            and extract(month from o.order_timestamp) = l_month
        group by c.courier_id, c.status, c.coefficient
    loop
        l_pay := round(l_row.coefficient * l_row.comm_sum, 2);

        insert into kholodkov_food.courier_pay (year, month, courier_id, amount, coefficient_used)
        values (l_year, l_month, l_row.courier_id, l_pay, l_row.coefficient)
        on conflict (year, month, courier_id)
        do update set
            amount = excluded.amount,
            coefficient_used = excluded.coefficient_used;

        if l_row.status is distinct from 'уволен' then
            l_next_coef := case
                when l_row.cnt between 0 and 150 then 0.1
                when l_row.cnt between 151 and 250 then 0.2
                when l_row.cnt between 251 and 500 then 0.3
                else 0.5
            end;

            update kholodkov_food.courier
            set coefficient = l_next_coef
            where courier_id = l_row.courier_id;
        end if;
    end loop;
end;
$$;
