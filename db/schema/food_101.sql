-- Схема FoodExpress (нормализована до 3НФ)
create schema kholodkov_food;

-- Типы (BR-4.3, BR-5.5, BR-6.2, BR-7.7, BR-7.9, BR-8.2, BR-9.1)
create type kholodkov_food.restaurant_status as enum ('активен', 'неактивен');
create type kholodkov_food.product_status as enum ('доступно', 'нет_в_наличии', 'архив');
create type kholodkov_food.courier_status as enum ('свободен', 'занят', 'на_доставке', 'уволен');
create type kholodkov_food.order_status as enum ('создан', 'готовится', 'в_доставке', 'доставлен', 'отменён');
create type kholodkov_food.order_pay_status as enum ('ожидает', 'оплачен', 'ошибка');
create type kholodkov_food.payment_status as enum ('успех', 'ошибка', 'в_обработке');
create type kholodkov_food.payment_type as enum ('карта', 'наличные', 'безнал');
create type kholodkov_food.review_entity_type as enum ('блюдо', 'ресторан', 'заказ');

-- Адреса (BR-3.1, BR-3.2)
create table kholodkov_food.address (
    address_id          uuid primary key default exts.uuid_generate_v4(),
    street              varchar(120) not null check (trim(street) <> ''),
    house_number        varchar(20) not null check (trim(house_number) <> ''),
    apartment_office    varchar(20) check (apartment_office is null or trim(apartment_office) <> '')
);

-- Курьеры: ФИО разнесено по 1НФ (BR-6.1)
create table kholodkov_food.courier (
    courier_id      uuid primary key default exts.uuid_generate_v4(),
    last_name       varchar(60) not null check (trim(last_name) <> ''),
    first_name      varchar(60) not null check (trim(first_name) <> ''),
    middle_name     varchar(60) not null check (trim(middle_name) <> ''),
    phone_number    varchar(16) not null,
    status          kholodkov_food.courier_status not null default 'свободен',
    hire_date       date not null,
    dismissal_date  date,
    coefficient     numeric(2, 1) not null default 0.1,
    constraint unq_courier_phone unique (phone_number),
    constraint ck_courier_phone check (phone_number ~ '^\+7[0-9]{10}$'),
    constraint ck_courier_coeff check (coefficient between 0.1 and 0.5),
    constraint ck_courier_dates check (
        (dismissal_date is null and status <> 'уволен')
        or (dismissal_date is not null and status = 'уволен' and dismissal_date >= hire_date)
    )
);

-- Клиенты (BR-2.1, BR-2.2, BR-2.3)
create table kholodkov_food.client (
    client_id       uuid primary key default exts.uuid_generate_v4(),
    login           varchar(50) not null,
    password        varchar(32) not null,
    phone_number    varchar(16) not null,
    constraint unq_client_login unique (login),
    constraint unq_client_phone unique (phone_number),
    constraint ck_client_login check (trim(login) <> ''),
    constraint ck_client_pass check (password ~ '^[0-9a-f]{32}$'),
    constraint ck_client_phone check (phone_number ~ '^\+7[0-9]{10}$')
);

-- Связь клиент-адрес M:N (BR-2.4, BR-2.5)
create table kholodkov_food.client_address (
    client_id   uuid not null,
    address_id  uuid not null,
    primary key (client_id, address_id),
    constraint fk_ca_client foreign key (client_id) references kholodkov_food.client(client_id) on delete cascade,
    constraint fk_ca_address foreign key (address_id) references kholodkov_food.address(address_id) on delete restrict
);

-- Рестораны: реквизиты разнесены по 1НФ (BR-4.1, BR-4.5)
create table kholodkov_food.restaurant (
    restaurant_id   uuid primary key default exts.uuid_generate_v4(),
    restaurant_name varchar(120) not null check (trim(restaurant_name) <> ''),
    address_id      uuid not null,
    description     text not null check (trim(description) <> ''),
    work_start      time not null,
    work_end        time not null,
    inn             varchar(12) not null check (inn ~ '^[0-9]{10,12}$'),
    ogrn            varchar(15) not null check (ogrn ~ '^[0-9]{13,15}$'),
    bank_account    varchar(20) not null check (bank_account ~ '^[0-9]{20}$'),
    rating          numeric(3, 2),
    status          kholodkov_food.restaurant_status not null default 'активен',
    constraint unq_restaurant_addr unique (address_id),
    constraint fk_restaurant_addr foreign key (address_id) references kholodkov_food.address(address_id) on delete restrict,
    constraint ck_restaurant_rating check (rating is null or rating between 0 and 5),
    constraint ck_restaurant_hours check (work_end > work_start)
);

-- Категории блюд (BR-5.7)
create table kholodkov_food.product_category (
    product_category_id     uuid primary key default exts.uuid_generate_v4(),
    product_category_name   varchar(100) not null check (trim(product_category_name) <> ''),
    constraint unq_category_name unique (product_category_name)
);

-- Блюда (BR-5.1–BR-5.6)
create table kholodkov_food.product (
    product_id          uuid primary key default exts.uuid_generate_v4(),
    product_name        varchar(150) not null check (trim(product_name) <> ''),
    product_category_id uuid not null,
    price               numeric(10, 2) not null,
    restaurant_id       uuid not null,
    photo_url           text,
    rating              numeric(3, 2),
    status              kholodkov_food.product_status not null default 'доступно',
    description         text not null check (trim(description) <> ''),
    constraint fk_product_category foreign key (product_category_id) references kholodkov_food.product_category(product_category_id) on delete restrict,
    constraint fk_product_restaurant foreign key (restaurant_id) references kholodkov_food.restaurant(restaurant_id) on delete restrict,
    constraint ck_product_price check (price >= 0),
    constraint ck_product_rating check (rating is null or rating between 0 and 5)
);

-- Заказы (BR-7.*)
create table kholodkov_food."order" (
    order_id            uuid primary key default exts.uuid_generate_v4(),
    courier_id          uuid not null,
    client_id           uuid not null,
    address_id          uuid not null,
    restaurant_id       uuid not null,
    order_timestamp     timestamp not null default localtimestamp,
    delivery_timestamp  timestamp,
    order_amount        numeric(12, 2) not null,
    commission          numeric(12, 2) generated always as (round(order_amount * 0.10, 2)) stored not null,
    total_amount        numeric(12, 2) generated always as (round(order_amount * 1.10, 2)) stored not null,
    status              kholodkov_food.order_status not null default 'создан',
    pay_status          kholodkov_food.order_pay_status not null default 'ожидает',
    description         text not null default '',
    constraint fk_order_courier foreign key (courier_id) references kholodkov_food.courier(courier_id) on delete restrict,
    constraint fk_order_client foreign key (client_id) references kholodkov_food.client(client_id) on delete restrict,
    constraint fk_order_address foreign key (address_id) references kholodkov_food.address(address_id) on delete restrict,
    constraint fk_order_restaurant foreign key (restaurant_id) references kholodkov_food.restaurant(restaurant_id) on delete restrict,
    constraint fk_order_client_addr foreign key (client_id, address_id) references kholodkov_food.client_address(client_id, address_id) on delete restrict,
    constraint ck_order_amount check (order_amount > 0),
    constraint ck_order_total check (total_amount >= 1000),
    constraint ck_order_deliv_ts check (
        (delivery_timestamp is not null and status = 'доставлен' and delivery_timestamp >= order_timestamp)
        or (delivery_timestamp is null and status <> 'доставлен')
    ),
    -- для составного FK из review (BR-9.2)
    unique (order_id, client_id)
);

-- Позиции заказа (BR-7.12–BR-7.15)
create table kholodkov_food.order_structure (
    order_id    uuid not null,
    product_id  uuid not null,
    quantity    numeric(8, 2) not null,
    primary key (order_id, product_id),
    constraint fk_os_order foreign key (order_id) references kholodkov_food."order"(order_id) on delete cascade,
    constraint fk_os_product foreign key (product_id) references kholodkov_food.product(product_id) on delete restrict,
    constraint ck_os_qty check (quantity > 0)
);

-- Триггер: блюда только из ресторана заказа (BR-7.3)
create or replace function kholodkov_food.check_order_product_restaurant()
returns trigger
language plpgsql
as $$
begin
    if (select restaurant_id from kholodkov_food.product where product_id = new.product_id)
       <> (select restaurant_id from kholodkov_food."order" where order_id = new.order_id) then
        raise exception 'Блюдо % не относится к ресторану заказа %', new.product_id, new.order_id;
    end if;
    return new;
end;
$$;

create trigger trg_order_structure_rest
before insert or update on kholodkov_food.order_structure
for each row
execute function kholodkov_food.check_order_product_restaurant();

-- Платежи (BR-8.*)
create table kholodkov_food.payment (
    payment_id          uuid primary key default exts.uuid_generate_v4(),
    order_id            uuid not null,
    payment_type        kholodkov_food.payment_type not null,
    amount              numeric(12, 2) not null,
    transaction_id      varchar(100) not null,
    payment_timestamp   timestamp not null default localtimestamp,
    status              kholodkov_food.payment_status not null,
    constraint fk_payment_order foreign key (order_id) references kholodkov_food."order"(order_id) on delete restrict,
    constraint unq_payment_tx unique (transaction_id),
    constraint ck_payment_tx check (trim(transaction_id) <> ''),
    constraint ck_payment_amount check (amount >= 1000)
);

create unique index unq_payment_one_success on kholodkov_food.payment(order_id) where status = 'успех';

-- Триггер: сумма платежа = total_amount заказа (BR-8.4)
create or replace function kholodkov_food.check_payment_amount()
returns trigger
language plpgsql
as $$
declare
    v_total numeric(12,2);
begin
    select total_amount into v_total from kholodkov_food."order" where order_id = new.order_id;
    if new.amount <> v_total then
        raise exception 'Сумма платежа (%) должна равняться total_amount заказа (%)', new.amount, v_total;
    end if;
    return new;
end;
$$;

create trigger trg_payment_amount
before insert or update on kholodkov_food.payment
for each row
execute function kholodkov_food.check_payment_amount();

-- Отзывы (BR-9.*)
create table kholodkov_food.review (
    review_id           uuid primary key default exts.uuid_generate_v4(),
    client_id           uuid not null,
    review_timestamp    timestamp not null default localtimestamp,
    entity_id           uuid not null,
    entity_type         kholodkov_food.review_entity_type not null,
    order_id            uuid not null,
    description         text not null check (trim(description) <> ''),
    photo_url           text,
    rating              numeric(2, 1) not null,
    constraint fk_review_client foreign key (client_id) references kholodkov_food.client(client_id) on delete restrict,
    constraint fk_review_order foreign key (order_id) references kholodkov_food."order"(order_id) on delete restrict,
    -- автор отзыва — клиент заказа (BR-9.2)
    constraint fk_review_client_order foreign key (client_id, order_id) references kholodkov_food."order"(client_id, order_id) on delete restrict,
    constraint unq_review_per_entity unique (order_id, entity_type, entity_id),
    constraint ck_review_rating check (rating between 1 and 5)
);

-- Триггер: отзыв только на объекты из заказа (BR-9.1, BR-9.2)
create or replace function kholodkov_food.check_review_entity()
returns trigger
language plpgsql
as $$
begin
    if new.entity_type = 'блюдо' then
        if not exists (
            select 1 from kholodkov_food.order_structure os
            where os.order_id = new.order_id and os.product_id = new.entity_id
        ) then
            raise exception 'Блюдо % не входит в заказ %', new.entity_id, new.order_id;
        end if;
    elsif new.entity_type = 'ресторан' then
        if not exists (
            select 1 from kholodkov_food."order" o
            where o.order_id = new.order_id and o.restaurant_id = new.entity_id
        ) then
            raise exception 'Ресторан % не соответствует заказу %', new.entity_id, new.order_id;
        end if;
    elsif new.entity_type = 'заказ' then
        if new.entity_id <> new.order_id then
            raise exception 'Для отзыва на заказ entity_id должен совпадать с order_id';
        end if;
    end if;
    return new;
end;
$$;

create trigger trg_review_entity
before insert or update on kholodkov_food.review
for each row
execute function kholodkov_food.check_review_entity();

-- Выплаты курьерам (BR-10.*)
create table kholodkov_food.courier_pay (
    year                int not null,
    month               int not null,
    courier_id          uuid not null,
    amount              numeric(12, 2) not null,
    coefficient_used    numeric(2, 1) not null,
    primary key (year, month, courier_id),
    constraint fk_cp_courier foreign key (courier_id) references kholodkov_food.courier(courier_id) on delete restrict,
    constraint ck_cp_year check (year >= 2000),
    constraint ck_cp_month check (month between 1 and 12),
    constraint ck_cp_amount check (amount >= 0),
    constraint ck_cp_coeff check (coefficient_used between 0.1 and 0.5)
);
