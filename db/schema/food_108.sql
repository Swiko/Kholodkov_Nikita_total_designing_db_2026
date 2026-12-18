create or replace view kholodkov_food.how_much_money as
with recursive month_list as (
    select
        date_trunc('month', min(order_timestamp))::date as m,
        date_trunc('month', max(order_timestamp))::date as max_m
    from kholodkov_food."order"
    where status = 'доставлен'
    union all
    select
        (m + interval '1 month')::date,
        max_m
    from month_list
    where m is not null and (m + interval '1 month')::date <= max_m
),
ord as (
    select
        date_trunc('month', order_timestamp)::date as m,
        sum(order_amount) as no_comm,
        sum(total_amount) as with_comm
    from kholodkov_food."order"
    where status = 'доставлен'
    group by date_trunc('month', order_timestamp)::date
),
pay as (
    select
        make_date(year, month, 1) as m,
        sum(amount) as c_pay
    from kholodkov_food.courier_pay
    group by year, month
),
base as (
    select
        to_char(ml.m, 'YYYY-MM') as year_month,
        coalesce(ord.no_comm, 0)::numeric as sum_no_commission,
        coalesce(ord.with_comm, 0)::numeric as sum_with_commission,
        (coalesce(ord.with_comm, 0) - coalesce(ord.no_comm, 0))::numeric as commission,
        coalesce(pay.c_pay, 0)::numeric as courier_pay
    from month_list ml
    left join ord on ord.m = ml.m
    left join pay on pay.m = ml.m
    where ml.m is not null
)
select
    year_month,
    sum_no_commission,
    sum_with_commission,
    commission,
    lag(commission) over (order by year_month) as prev_commission,
    commission - lag(commission) over (order by year_month) as commission_diff,
    courier_pay,
    commission - courier_pay as net_profit
from base
order by year_month;
