create schema kholodkov_food;

create type kholodkov_food.restaurant_status as enum ('активен', 'неактивен');
create type kholodkov_food.product_status as enum ('доступно', 'нет_в_наличии', 'архив');
create type kholodkov_food.courier_status as enum ('свободен', 'занят', 'на_доставке', 'уволен');
create type kholodkov_food.order_status as enum ('создан', 'готовится', 'в_доставке', 'доставлен', 'отменён');
create type kholodkov_food.order_pay_status as enum ('ожидает', 'оплачен', 'ошибка');
create type kholodkov_food.payment_status as enum ('успех', 'ошибка', 'в_обработке');
create type kholodkov_food.payment_type as enum ('карта', 'наличные', 'безнал');
create type kholodkov_food.review_entity_type as enum ('блюдо', 'ресторан', 'заказ');

create table kholodkov_food.address (
    address_id uuid primary key default exts.uuid_generate_v4(),
    street varchar(120) not null check (trim(street) <> ''),
    house_number varchar(20) not null check (trim(house_number) <> ''),
    apartment_office varchar(20) check (apartment_office is null or trim(apartment_office) <> '')
);

create table kholodkov_food.courier (
    courier_id uuid primary key default exts.uuid_generate_v4(),
    last_name varchar(60) not null check (trim(last_name) <> ''),
    first_name varchar(60) not null check (trim(first_name) <> ''),
    middle_name varchar(60) check (middle_name is null or trim(middle_name) <> ''),
    phone_number varchar(16) not null,
    status kholodkov_food.courier_status not null default 'свободен',
    hire_date date not null,
    dismissal_date date,
    coefficient numeric(2, 1) not null default 0.1,
    constraint unq_courier_phone unique (phone_number),
    constraint ck_courier_phone check (phone_number ~ '^\+7[0-9]{10}$'),
    constraint ck_courier_coeff check (coefficient between 0.1 and 0.5),
    constraint ck_courier_dates check (dismissal_date is null or dismissal_date >= hire_date),
    constraint ck_courier_dismissal check (status <> 'уволен' or dismissal_date is not null)
);

create table kholodkov_food.client (
    client_id uuid primary key default exts.uuid_generate_v4(),
    login varchar(50) not null,
    password varchar(32) not null,
    phone_number varchar(16) not null,
    constraint unq_client_login unique (login),
    constraint unq_client_phone unique (phone_number),
    constraint ck_client_login check (trim(login) <> ''),
    constraint ck_client_pass check (length(password) = 32),
    constraint ck_client_phone check (phone_number ~ '^\+7[0-9]{10}$')
);

create table kholodkov_food.client_address (
    client_id uuid not null,
    address_id uuid not null,
    primary key (client_id, address_id),
    constraint fk_ca_client foreign key (client_id) references kholodkov_food.client(client_id) on delete cascade,
    constraint fk_ca_address foreign key (address_id) references kholodkov_food.address(address_id) on delete restrict
);

create table kholodkov_food.restaurant (
    restaurant_id uuid primary key default exts.uuid_generate_v4(),
    restaurant_name varchar(120) not null check (trim(restaurant_name) <> ''),
    address_id uuid not null,
    description text not null,
    work_start time not null,
    work_end time not null,
    company_details text not null,
    rating numeric(3, 2),
    status kholodkov_food.restaurant_status not null default 'активен',
    constraint unq_restaurant_addr unique (address_id),
    constraint fk_restaurant_addr foreign key (address_id) references kholodkov_food.address(address_id) on delete restrict,
    constraint ck_restaurant_rating check (rating is null or rating between 0 and 5),
    constraint ck_restaurant_hours check (work_end > work_start)
);

create table kholodkov_food.product_category (
    product_category_id uuid primary key default exts.uuid_generate_v4(),
    product_category_name varchar(100) not null check (trim(product_category_name) <> ''),
    constraint unq_category_name unique (product_category_name)
);

create table kholodkov_food.product (
    product_id uuid primary key default exts.uuid_generate_v4(),
    product_name varchar(150) not null check (trim(product_name) <> ''),
    product_category_id uuid not null,
    price numeric(10, 2) not null,
    restaurant_id uuid not null,
    photo_url text,
    rating numeric(3, 2),
    status kholodkov_food.product_status not null default 'доступно',
    description text not null,
    constraint fk_product_category foreign key (product_category_id) references kholodkov_food.product_category(product_category_id) on delete restrict,
    constraint fk_product_restaurant foreign key (restaurant_id) references kholodkov_food.restaurant(restaurant_id) on delete restrict,
    constraint ck_product_price check (price >= 0),
    constraint ck_product_rating check (rating is null or rating between 0 and 5)
);

create table kholodkov_food."order" (
    order_id uuid primary key default exts.uuid_generate_v4(),
    courier_id uuid not null,
    client_id uuid not null,
    address_id uuid not null,
    restaurant_id uuid not null,
    order_timestamp timestamp not null default localtimestamp,
    delivery_timestamp timestamp,
    order_amount numeric(12, 2) not null,
    commission numeric(12, 2) not null,
    total_amount numeric(12, 2) not null,
    status kholodkov_food.order_status not null default 'создан',
    pay_status kholodkov_food.order_pay_status not null default 'ожидает',
    description text not null default '',
    constraint fk_order_courier foreign key (courier_id) references kholodkov_food.courier(courier_id) on delete restrict,
    constraint fk_order_client foreign key (client_id) references kholodkov_food.client(client_id) on delete restrict,
    constraint fk_order_address foreign key (address_id) references kholodkov_food.address(address_id) on delete restrict,
    constraint fk_order_restaurant foreign key (restaurant_id) references kholodkov_food.restaurant(restaurant_id) on delete restrict,
    constraint fk_order_client_addr foreign key (client_id, address_id) references kholodkov_food.client_address(client_id, address_id) on delete restrict,
    constraint ck_order_amount check (order_amount > 0),
    constraint ck_order_comm check (commission = round(order_amount * 0.10, 2)),
    constraint ck_order_total check (total_amount >= 1000 and total_amount = round(order_amount + commission, 2)),
    constraint ck_order_deliv_ts check (delivery_timestamp is null or delivery_timestamp >= order_timestamp)
);

create table kholodkov_food.order_structure (
    order_id uuid not null,
    product_id uuid not null,
    quantity numeric(8, 2) not null,
    primary key (order_id, product_id),
    constraint fk_os_order foreign key (order_id) references kholodkov_food."order"(order_id) on delete cascade,
    constraint fk_os_product foreign key (product_id) references kholodkov_food.product(product_id) on delete restrict,
    constraint ck_os_qty check (quantity > 0)
);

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

create table kholodkov_food.payment (
    payment_id uuid primary key default exts.uuid_generate_v4(),
    order_id uuid not null,
    payment_type kholodkov_food.payment_type not null,
    amount numeric(12, 2) not null,
    transaction_id varchar(100) not null,
    payment_timestamp timestamp not null default localtimestamp,
    status kholodkov_food.payment_status not null,
    constraint fk_payment_order foreign key (order_id) references kholodkov_food."order"(order_id) on delete restrict,
    constraint unq_payment_tx unique (transaction_id),
    constraint ck_payment_tx check (trim(transaction_id) <> ''),
    constraint ck_payment_amount check (amount >= 1000)
);

create unique index unq_payment_one_success on kholodkov_food.payment(order_id) where status = 'успех';

create table kholodkov_food.review (
    review_id uuid primary key default exts.uuid_generate_v4(),
    client_id uuid not null,
    review_timestamp timestamp not null default localtimestamp,
    entity_id uuid not null,
    entity_type kholodkov_food.review_entity_type not null,
    order_id uuid not null,
    description text not null,
    photo_url text,
    rating numeric(2, 1) not null,
    constraint fk_review_client foreign key (client_id) references kholodkov_food.client(client_id) on delete restrict,
    constraint fk_review_order foreign key (order_id) references kholodkov_food."order"(order_id) on delete restrict,
    constraint unq_review_per_entity unique (order_id, entity_type, entity_id),
    constraint ck_review_rating check (rating between 1 and 5)
);

create table kholodkov_food.courier_pay (
    year int not null,
    month int not null,
    courier_id uuid not null,
    amount numeric(12, 2) not null,
    coefficient_used numeric(2, 1) not null,
    primary key (year, month, courier_id),
    constraint fk_cp_courier foreign key (courier_id) references kholodkov_food.courier(courier_id) on delete restrict,
    constraint ck_cp_year check (year >= 2000),
    constraint ck_cp_month check (month between 1 and 12),
    constraint ck_cp_amount check (amount >= 0),
    constraint ck_cp_coeff check (coefficient_used between 0.1 and 0.5)
);
