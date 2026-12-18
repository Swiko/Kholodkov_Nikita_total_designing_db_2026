create or replace procedure kholodkov_food.erase_test_data()
language plpgsql
as $$
begin
    delete from kholodkov_food.review;
    delete from kholodkov_food.payment;
    delete from kholodkov_food.order_structure;
    delete from kholodkov_food."order";
    delete from kholodkov_food.courier_pay;
    delete from kholodkov_food.product;
    delete from kholodkov_food.product_category;
    delete from kholodkov_food.client_address;
    delete from kholodkov_food.restaurant;
    delete from kholodkov_food.courier;
    delete from kholodkov_food.client;
    delete from kholodkov_food.address;
end;
$$;
