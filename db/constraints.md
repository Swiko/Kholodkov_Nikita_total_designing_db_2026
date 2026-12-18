# Обоснование ограничений схемы kholodkov_food

## Ограничения по таблицам

### address
* `address_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): суррогатный идентификатор адреса.
* `street` — `NOT NULL`, `CHECK (trim(street) <> '')` (BR-2.1, BR-2.4): улица обязательна и не может быть пустой строкой.
* `house_number` — `NOT NULL`, `CHECK (trim(house_number) <> '')` (BR-2.1, BR-2.4): номер дома обязателен.
* `apartment_office` — `NULL`, `CHECK (apartment_office is null or trim(apartment_office) <> '')` (BR-2.2): необязательное поле для частных домов, но при заполнении не допускает пробелы.

### client
* `client_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): уникальный идентификатор клиента.
* `login` — `NOT NULL`, `UNIQUE` (`unq_client_login`), `CHECK (trim(login) <> '')` (BR-1.1, BR-1.2, BR-1.5): уникальный непустой логин.
* `password` — `NOT NULL`, `CHECK (length(password) = 32)` (BR-1.1, BR-1.3): фиксированная длина для хранения MD5-хэша.
* `phone_number` — `NOT NULL`, `UNIQUE` (`unq_client_phone`), `CHECK (phone_number ~ '^\+7[0-9]{10}$')` (BR-1.1, BR-1.2, BR-1.4): уникальный номер в российском формате.

### client_address
* `(client_id, address_id)` — `PRIMARY KEY` (BR-2.5): исключает дублирование связки клиент-адрес.
* `client_id` — `FOREIGN KEY` на `client(client_id) ON DELETE CASCADE` (BR-11.3, BR-11.4): при удалении клиента удаляются его привязки к адресам.
* `address_id` — `FOREIGN KEY` на `address(address_id) ON DELETE RESTRICT` (BR-2.6, BR-11.4): запрещает удаление используемого адреса.

### restaurant
* `restaurant_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): идентификатор ресторана.
* `restaurant_name` — `NOT NULL`, `CHECK (trim(restaurant_name) <> '')` (BR-3.1): название заведения обязательно.
* `address_id` — `NOT NULL`, `UNIQUE` (`unq_restaurant_addr`), `FOREIGN KEY` на `address(address_id) ON DELETE RESTRICT` (BR-3.2, BR-3.3): у каждого ресторана свой уникальный адрес.
* `description`, `company_details` — `NOT NULL` (BR-3.1): обязательные реквизиты и описание.
* `work_start`, `work_end` — `NOT NULL`, `CHECK (work_end > work_start)` (`ck_restaurant_hours`) (BR-3.1, BR-3.4): время закрытия строго позже времени открытия в пределах суток.
* `rating` — `NULL`, `CHECK (rating is null or rating between 0 and 5)` (`ck_restaurant_rating`) (BR-3.5, BR-3.6): до первых отзывов рейтинг отсутствует, далее от 0 до 5.
* `status` — `restaurant_status NOT NULL DEFAULT 'активен'` (BR-3.7): по умолчанию новый ресторан активен.

### courier
* `courier_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): идентификатор курьера.
* `last_name`, `first_name` — `NOT NULL`, `CHECK (trim(...) <> '')` (BR-6.1, 1НФ): ФИО приведено к первой нормальной форме (разбито на атомарные атрибуты).
* `middle_name` — `NULL`, `CHECK (middle_name is null or trim(middle_name) <> '')` (BR-6.1): отчество может отсутствовать.
* `phone_number` — `NOT NULL`, `UNIQUE` (`unq_courier_phone`), `CHECK (phone_number ~ '^\+7[0-9]{10}$')` (BR-6.2): уникальный телефон курьера.
* `status` — `courier_status NOT NULL DEFAULT 'свободен'` (BR-6.3): начальный статус при найме.
* `hire_date` — `NOT NULL` (BR-6.1): дата приёма на работу обязательна.
* `dismissal_date` — `NULL`, `CHECK (dismissal_date is null or dismissal_date >= hire_date)` (`ck_courier_dates`), `CHECK (status <> 'уволен' or dismissal_date is not null)` (`ck_courier_dismissal`) (BR-6.4): дата увольнения не раньше даты найма и обязательна для уволенных.
* `coefficient` — `numeric(2,1) NOT NULL DEFAULT 0.1`, `CHECK (coefficient between 0.1 and 0.5)` (`ck_courier_coeff`) (BR-6.5, BR-10.3): стартовый коэффициент 0.1 и допустимый диапазон выплат.

### courier_pay
* `(year, month, courier_id)` — `PRIMARY KEY` (BR-10.4): не более одной записи начисления на курьера в месяц.
* `courier_id` — `FOREIGN KEY` на `courier(courier_id) ON DELETE RESTRICT` (BR-11.4): сохранение истории выплат.
* `year` — `NOT NULL`, `CHECK (year >= 2000)` (`ck_cp_year`) (BR-10.5): корректный год расчёта.
* `month` — `NOT NULL`, `CHECK (month between 1 and 12)` (`ck_cp_month`) (BR-10.5): номер месяца от 1 до 12.
* `amount` — `numeric(12,2) NOT NULL`, `CHECK (amount >= 0)` (`ck_cp_amount`) (BR-10.6): сумма к выплате не бывает отрицательной.
* `coefficient_used` — `numeric(2,1) NOT NULL`, `CHECK (coefficient_used between 0.1 and 0.5)` (`ck_cp_coeff`) (BR-10.3, BR-10.6): фиксация коэффициента, по которому считалась выплата.

### product_category
* `product_category_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): идентификатор категории.
* `product_category_name` — `NOT NULL`, `UNIQUE` (`unq_category_name`), `CHECK (trim(product_category_name) <> '')` (BR-4.1, BR-4.2): уникальное непустое название категории.

### product
* `product_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): идентификатор блюда.
* `product_name` — `NOT NULL`, `CHECK (trim(product_name) <> '')` (BR-5.1): обязательное название блюда.
* `product_category_id` — `NOT NULL`, `FOREIGN KEY` на `product_category` `ON DELETE RESTRICT` (BR-4.3, BR-5.1): запрет удаления категории с блюдами.
* `restaurant_id` — `NOT NULL`, `FOREIGN KEY` на `restaurant` `ON DELETE RESTRICT` (BR-5.1, BR-5.2): привязка блюда к конкретному ресторану.
* `price` — `numeric(10,2) NOT NULL`, `CHECK (price >= 0)` (`ck_product_price`) (BR-5.1, BR-5.3): цена неотрицательна.
* `photo_url` — `NULL` (BR-5.4): ссылка на фото необязательна.
* `rating` — `NULL`, `CHECK (rating is null or rating between 0 and 5)` (`ck_product_rating`) (BR-5.5, BR-5.6): рейтинг от 0 до 5 или `NULL` без отзывов.
* `status` — `product_status NOT NULL DEFAULT 'доступно'` (BR-5.7): новый товар по умолчанию доступен.
* `description` — `NOT NULL` (BR-5.1): описание блюда обязательно.

### order
* `order_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): идентификатор заказа.
* `courier_id`, `client_id`, `address_id`, `restaurant_id` — `NOT NULL`, `FOREIGN KEY` `ON DELETE RESTRICT` (BR-7.1, BR-11.4): обязательные ссылки на участников заказа.
* `(client_id, address_id)` — составной `FOREIGN KEY` на `client_address(client_id, address_id)` (`fk_order_client_addr`) (BR-7.4): гарантирует, что доставка оформлена только на адрес, привязанный к данному клиенту.
* `order_timestamp` — `timestamp NOT NULL DEFAULT localtimestamp` (BR-7.5): время создания заказа без часового пояса.
* `delivery_timestamp` — `NULL`, `CHECK (delivery_timestamp is null or delivery_timestamp >= order_timestamp)` (`ck_order_deliv_ts`) (BR-7.6): доставка не может произойти раньше оформления заказа.
* `order_amount` — `numeric(12,2) NOT NULL`, `CHECK (order_amount > 0)` (`ck_order_amount`) (BR-7.1): стоимость блюд больше нуля.
* `commission` — `numeric(12,2) NOT NULL`, `CHECK (commission = round(order_amount * 0.10, 2))` (`ck_order_comm`) (BR-7.7): комиссия строго 10% от суммы блюд.
* `total_amount` — `numeric(12,2) NOT NULL`, `CHECK (total_amount >= 1000 and total_amount = round(order_amount + commission, 2))` (`ck_order_total`) (BR-7.8, BR-7.9): минимальная сумма заказа 1000 руб., итог равен сумме заказа и комиссии.
* `status` — `order_status NOT NULL DEFAULT 'создан'` (BR-7.10): начальный статус заказа.
* `pay_status` — `order_pay_status NOT NULL DEFAULT 'ожидает'` (BR-7.11): начальный статус оплаты.
* `description` — `text NOT NULL DEFAULT ''` (BR-7.1): комментарий к заказу.

### order_structure
* `(order_id, product_id)` — `PRIMARY KEY` (BR-7.12): одно блюдо встречается в позиции заказа один раз.
* `order_id` — `FOREIGN KEY` на `"order"(order_id) ON DELETE CASCADE` (BR-11.3): при удалении заказа удаляется его состав.
* `product_id` — `FOREIGN KEY` на `product(product_id) ON DELETE RESTRICT` (BR-11.4): нельзя удалить блюдо, попавшее в заказы.
* `quantity` — `numeric(8,2) NOT NULL`, `CHECK (quantity > 0)` (`ck_os_qty`) (BR-7.13): количество позиций строго больше нуля.
* Триггер `trg_order_structure_rest` (BR-7.3): проверяет перед вставкой/обновлением, что `restaurant_id` блюда совпадает с `restaurant_id` самого заказа.

### payment
* `payment_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): идентификатор платежа.
* `order_id` — `NOT NULL`, `FOREIGN KEY` на `"order"(order_id) ON DELETE RESTRICT` (BR-8.1, BR-11.4): привязка платежа к заказу.
* `payment_type` — `payment_type NOT NULL` (BR-8.2): способ оплаты.
* `amount` — `numeric(12,2) NOT NULL`, `CHECK (amount >= 1000)` (`ck_payment_amount`) (BR-8.3): сумма платежа не меньше минимального заказа.
* `transaction_id` — `varchar(100) NOT NULL`, `UNIQUE` (`unq_payment_tx`), `CHECK (trim(transaction_id) <> '')` (BR-8.4): уникальный номер транзакции шлюза.
* `payment_timestamp` — `timestamp NOT NULL DEFAULT localtimestamp` (BR-8.5): время проведения платежа.
* `status` — `payment_status NOT NULL` (BR-8.6): статус транзакции.
* Частичный индекс `unq_payment_one_success` (`UNIQUE (order_id) WHERE status = 'успех'`) (BR-8.1): разрешает несколько неудачных попыток, но не более одной успешной оплаты на заказ.

### review
* `review_id` — `PRIMARY KEY`, `DEFAULT exts.uuid_generate_v4()` (BR-11.1, BR-11.2): идентификатор отзыва.
* `client_id` — `NOT NULL`, `FOREIGN KEY` на `client(client_id) ON DELETE RESTRICT` (BR-9.1, BR-11.4): автор отзыва.
* `order_id` — `NOT NULL`, `FOREIGN KEY` на `"order"(order_id) ON DELETE RESTRICT` (BR-9.2, BR-11.4): заказ, в рамках которого оставлен отзыв.
* `entity_id` — `uuid NOT NULL`, `entity_type` — `review_entity_type NOT NULL` (BR-9.3): полиморфная ссылка на блюдо, ресторан или заказ.
* `(order_id, entity_type, entity_id)` — `UNIQUE` (`unq_review_per_entity`) (BR-9.5): по одному заказу можно оставить только один отзыв на каждый конкретный объект.
* `rating` — `numeric(2,1) NOT NULL`, `CHECK (rating between 1 and 5)` (`ck_review_rating`) (BR-9.6): оценка от 1 до 5.
* `description` — `NOT NULL` (BR-9.1): текст отзыва обязателен.
* `photo_url` — `NULL` (BR-9.7): фото к отзыву необязательно.

## Нестандартные решения
1. **Составной внешний ключ `fk_order_client_addr` в таблице `order`:** вместо двух независимых внешних ключей на `client` и `address` добавлена связь `(client_id, address_id) -> client_address(client_id, address_id)`. Это исключает ситуацию, когда в заказ подставляется чужой адрес доставки (BR-7.4).
2. **Частичный уникальный индекс `unq_payment_one_success` в `payment`:** обычный `UNIQUE(order_id)` заблокировал бы повторную оплату после ошибки шлюза, а полное отсутствие уникальности позволило бы оплатить заказ дважды. Индекс с условием `WHERE status = 'успех'` решает оба требования BR-8.1.
3. **Разделение ФИО курьера на три поля (`last_name`, `first_name`, `middle_name`):** исходное поле `FIO` из концептуальной модели приведено к первой нормальной форме, чтобы обеспечить атомарность данных и упростить поиск по фамилии.
