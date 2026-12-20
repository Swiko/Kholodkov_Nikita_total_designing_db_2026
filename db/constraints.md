# Обоснование ограничений

## Enum-типы

| Тип | Значения | BR |
|---|---|---|
| `restaurant_status` | `'активен'`, `'неактивен'` | BR-4.3 |
| `product_status` | `'доступно'`, `'нет_в_наличии'`, `'архив'` | BR-5.5 |
| `courier_status` | `'свободен'`, `'занят'`, `'на_доставке'`, `'уволен'` | BR-6.2 |
| `order_status` | `'создан'`, `'готовится'`, `'в_доставке'`, `'доставлен'`, `'отменён'` | BR-7.7 |
| `order_pay_status` | `'ожидает'`, `'оплачен'`, `'ошибка'` | BR-7.9 |
| `payment_status` | `'успех'`, `'ошибка'`, `'в_обработке'` | BR-8.2 |
| `payment_type` | `'карта'`, `'наличные'`, `'безнал'` | BR-8.2 |
| `review_entity_type` | `'блюдо'`, `'ресторан'`, `'заказ'` | BR-9.1 |

## 1НФ / нормализация

Таблицы приведены не ниже 3НФ (FOOD-101):

- **courier**: составной атрибут ФИО разнесён на `last_name`, `first_name`, `middle_name` (BR-6.1). Все части обязательны.
- **restaurant**: составной атрибут «реквизиты» разнесён на `inn`, `ogrn`, `bank_account` (BR-4.5). Это разные атомарные значения, а не одна текстовая строка.
- `address` вынесен отдельно; `client_address` — связь M:N; `order_structure` — позиции заказа. Повторяющихся групп нет.
- `payment` хранит одну попытку оплаты; `review` — один отзыв на объект в рамках заказа.

## CHECK-ограничения

| Таблица | Столбец | Условие | BR | Обоснование |
|---|---|---|---|---|
| `address` | `street` | `trim(street) <> ''` | BR-3.1, BR-11.3 | Улица обязательна и не пустая. |
| `address` | `house_number` | `trim(house_number) <> ''` | BR-3.1, BR-11.3 | Номер дома обязателен. |
| `address` | `apartment_office` | `null or trim <> ''` | BR-3.2, BR-11.3 | Квартира/офис необязательна, но не пустая строка. |
| `courier` | `last_name`, `first_name`, `middle_name` | `trim <> ''` | BR-6.1, BR-11.3 | Части ФИО обязательны. |
| `courier` | `phone_number` | `~ '^\+7[0-9]{10}$'` | BR-6.1 | Единый формат телефона. |
| `courier` | `dismissal_date` + `status` | комплексный CHECK | BR-6.3 | Уволенный обязан иметь дату ≥ hire_date; работающий — без даты. |
| `courier` | `coefficient` | `between 0.1 and 0.5` | BR-6.4 | Диапазон коэффициента. |
| `client` | `login` | `trim <> ''` | BR-2.1 | Логин обязателен. |
| `client` | `password` | `~ '^[0-9a-f]{32}$'` | BR-2.3 | MD5-хеш. |
| `client` | `phone_number` | `~ '^\+7[0-9]{10}$'` | BR-2.1 | Формат телефона. |
| `restaurant` | `inn` | `~ '^[0-9]{10,12}$'` | BR-4.5 | ИНН 10 или 12 цифр. |
| `restaurant` | `ogrn` | `~ '^[0-9]{13,15}$'` | BR-4.5 | ОГРН 13 или 15 цифр. |
| `restaurant` | `bank_account` | `~ '^[0-9]{20}$'` | BR-4.5 | Расчётный счёт 20 цифр. |
| `restaurant` | `work_end` | `> work_start` | BR-4.4 | Время закрытия позже открытия. |
| `restaurant` | `rating` | `null or between 0 and 5` | BR-4.2 | Рейтинг 0–5. |
| `product` | `price` | `>= 0` | BR-5.3 | Цена неотрицательна. |
| `product` | `rating` | `null or between 0 and 5` | BR-5.4 | Рейтинг 0–5. |
| `"order"` | `order_amount` | `> 0` | BR-7.* | Сумма блюд положительна. |
| `"order"` | `total_amount` | `>= 1000` | BR-1.8, BR-7.11 | Минимальная сумма заказа. |
| `"order"` | `delivery_timestamp` + `status` | комплексный CHECK | BR-7.8 | Дата доставки только при статусе «доставлен». |
| `order_structure` | `quantity` | `> 0` | BR-7.13 | Количество строго положительно. |
| `payment` | `amount` | `>= 1000` | BR-8.3 | Не меньше минимального заказа. |
| `payment` | `transaction_id` | `trim <> ''` | BR-8.4 | Внешний ID обязателен. |
| `review` | `rating` | `between 1 and 5` | BR-9.6 | Оценка 1–5. |
| `review` | `description` | `trim <> ''` | BR-9.3 | Текст отзыва обязателен. |
| `courier_pay` | `year` | `>= 2000` | BR-10.* | Разумный диапазон. |
| `courier_pay` | `month` | `between 1 and 12` | BR-10.* | Корректный месяц. |
| `courier_pay` | `amount` | `>= 0` | BR-10.* | Сумма неотрицательна. |
| `courier_pay` | `coefficient_used` | `between 0.1 and 0.5` | BR-6.4, BR-10.* | Коэффициент в диапазоне. |

`commission` и `total_amount` — **generated always as stored** (BR-1.4): комиссия всегда 10 %, total = order_amount + commission. Это декларативно и не допускает рассогласования.

## UNIQUE

| Таблица | Столбцы | BR | Обоснование |
|---|---|---|---|
| `client` | `login` | BR-2.2 | Уникальный логин. |
| `client` | `phone_number` | BR-2.2 | Уникальный телефон. |
| `courier` | `phone_number` | BR-6.1 | Уникальный телефон курьера. |
| `restaurant` | `address_id` | BR-3.3 | Один адрес — не более одного ресторана. |
| `product_category` | `product_category_name` | BR-5.7 | Уникальное название категории. |
| `payment` | `transaction_id` | BR-8.4 | Уникальный ID транзакции шлюза. |
| `payment` | `order_id WHERE status = 'успех'` (partial) | BR-8.1 | Не более одной успешной оплаты на заказ. |
| `review` | `(order_id, entity_type, entity_id)` | BR-9.5 | Один отзыв на объект в рамках заказа. |
| `"order"` | `(order_id, client_id)` | BR-9.2 | Технический ключ для составного FK из review. |

## FOREIGN KEY

| Таблица | Столбец | Ссылка | BR | Обоснование |
|---|---|---|---|---|
| `client_address` | `client_id` | `client` | BR-2.4 | Связь с клиентом. |
| `client_address` | `address_id` | `address` | BR-2.4 | Связь с адресом. |
| `restaurant` | `address_id` | `address` | BR-3.3 | Адрес ресторана. |
| `product` | `product_category_id` | `product_category` | BR-5.1 | Категория блюда. |
| `product` | `restaurant_id` | `restaurant` | BR-5.1 | Ресторан блюда. |
| `"order"` | `courier_id` | `courier` | BR-7.* | Курьер заказа. |
| `"order"` | `client_id` | `client` | BR-7.2 | Клиент заказа. |
| `"order"` | `address_id` | `address` | BR-7.4 | Адрес доставки. |
| `"order"` | `restaurant_id` | `restaurant` | BR-7.2 | Ресторан заказа. |
| `"order"` | `(client_id, address_id)` | `client_address` | BR-7.4 | Адрес принадлежит клиенту. |
| `order_structure` | `order_id` | `"order"` | BR-7.12 | Позиция заказа. |
| `order_structure` | `product_id` | `product` | BR-7.12 | Блюдо в позиции. |
| `payment` | `order_id` | `"order"` | BR-8.1 | Платёж привязан к заказу. |
| `review` | `client_id` | `client` | BR-9.1 | Автор отзыва. |
| `review` | `order_id` | `"order"` | BR-9.2 | Заказ отзыва. |
| `review` | `(client_id, order_id)` | `"order"(client_id, order_id)` | BR-9.2 | Автор — клиент этого заказа. |
| `courier_pay` | `courier_id` | `courier` | BR-10.* | Выплата курьеру. |

## Триггеры (межтабличные правила)

| Триггер | Назначение | BR |
|---|---|---|
| `trg_order_structure_rest` | Блюдо позиции должно принадлежать ресторану заказа | BR-7.3 |
| `trg_payment_amount` | Сумма платежа = `total_amount` заказа | BR-8.4 |
| `trg_review_entity` | Отзыв только на блюдо/ресторан/заказ из данного заказа | BR-9.1, BR-9.2 |
| `trg_rating_change` (FOOD-105) | Пересчёт рейтинга блюда и ресторана при изменении отзывов | BR-9.* |

## Ловушки (из шаблона)

### Ловушка 1: `payment`
Добавлены: `payment_type`, `amount`, `transaction_id`, `payment_timestamp`, `status`.  
Тип оплаты хранится в `payment` (BR-8.2), потому что одна попытка оплаты имеет один способ.

### Ловушка 2: `order.address_id`
Решено составным FK `(client_id, address_id) → client_address`. Это гарантирует принадлежность адреса клиенту на уровне БД (BR-7.4).

### Ловушка 3: `order_structure`
Решено триггером `trg_order_structure_rest` (BR-7.3). CHECK недостаточен, т.к. нужно сравнение с другой таблицей.

### Ловушка 4: `review` (полиморфизм)
Оставлен полиморфный `entity_id` + `entity_type`. Валидность проверяется триггером `trg_review_entity`. Нормализация в три таблицы усложнила бы запросы без выигрыша (BR-9.1).
