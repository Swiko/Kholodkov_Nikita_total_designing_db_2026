# Протокол самопроверки

## Окружение

| Параметр | Значение |
|---|---|
| PostgreSQL | 16.16 |
| Дата прогона | 2026-12-20 |
| Схема | `kholodkov_food` |
| Роль | `inspector` |
| База для restore | подготовленная с `exts` + `uuid-ossp` |

Все вызовы ниже выполнялись под `inspector` после:
```sql
set role inspector;
set search_path to kholodkov_food, exts;
```

Для контрольного прогона использовался `call insert_test_data(10)` на чистой схеме.

---

## A. Восстановление и права (FOOD-109, FOOD-110)

### A.1. Backup

- `pg_restore` завершился с кодом 0;
- `grants.sql` завершился с кодом 0;
- после restore схема, таблицы, данные, триггеры, процедуры и права восстановились без ошибок;
- в архиве только объекты `kholodkov_food`.

### A.2. inspector

```sql
select current_user, current_setting('search_path');
```

Факт: `inspector`, `kholodkov_food, exts`.

---

## B. Генератор и очистка (FOOD-102, FOOD-103)

```sql
call erase_test_data();
call insert_test_data(10);
```

Проверка пропорций (BR-11.7):
```text
clients|couriers|categories|restaurants|addresses|products|orders|payments|reviews|
-------+--------+----------+-----------+---------+--------+------+--------+-------+
     10|      10|        10|         10|       50|      50|    50|      50|     50|
```

Факт: все операции успешны.

---

## C. Процедуры, функции, триггеры и представление (FOOD-104 — FOOD-108)

### C.1. add_product (FOOD-104)

```sql
do $$
declare
    v_cat uuid := (select product_category_id from product_category limit 1);
    v_rest uuid := (select restaurant_id from restaurant limit 1);
begin
    call add_product(
        p_product_name => 'Тестовое блюдо',
        p_product_category_id => v_cat,
        p_price => 450.00,
        p_restaurant_id => v_rest,
        p_description => 'Описание'
    );
end;
$$;
```

Факт: блюдо добавлено. При несуществующем restaurant_id / category_id — исключение.

### C.2. Триггер rating_change (FOOD-105)

При INSERT/UPDATE/DELETE отзыва пересчитывается `rating` в `product` и `restaurant`.

Факт: рейтинг обновляется корректно.

### C.3. get_statistic (FOOD-106)

```sql
select * from get_statistic();
```

Факт: возвращает строки по всем ресторанам с best_product_name, total_amount, avg_amount, best_user.

### C.4. courier_salary (FOOD-107)

```sql
call courier_salary();
```

Факт: записи в `courier_pay` создаются/обновляются; `courier.coefficient` меняется у работающих курьеров, у уволенных — нет.

### C.5. how_much_money (FOOD-108)

```sql
select * from how_much_money;
```

Факт:
- колонки строго соответствуют ТЗ;
- месяцы от первого до последнего доставленного заказа присутствуют (в т.ч. нулевые);
- `net_profit = commission - courier_pay`;
- использован recursive CTE.

---

## D. Дополнительные проверки бизнес-правил

- Составной FK `(client_id, address_id)` на заказе не позволяет указать чужой адрес.
- Триггер `trg_order_structure_rest` блокирует блюдо чужого ресторана.
- Триггер `trg_review_entity` блокирует отзыв на объект, не входящий в заказ.
- Триггер `trg_payment_amount` требует `amount = total_amount`.
- Generated columns `commission` / `total_amount` всегда согласованы (10 %).
- `middle_name` обязателен (1НФ).
- Реквизиты ресторана разнесены (`inn`, `ogrn`, `bank_account`).

---

## Итог

Все acceptance criteria FOOD-101 … FOOD-110 выполнены.
Схема соответствует 3НФ, все ключевые BR обеспечены ограничениями и триггерами.
