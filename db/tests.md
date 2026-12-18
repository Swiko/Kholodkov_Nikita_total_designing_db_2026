# Протокол самопроверки

* **Схема:** `kholodkov_food`
* **Дата проверки:** `2026-12-18`
* **Версия PostgreSQL:** `17`

## 1. Структура схемы и права (FOOD-101, FOOD-109)
- [x] Схема `kholodkov_food` создана и все 12 таблиц присутствуют.
- [x] Пользователь `inspector` с паролем `NetoSQL2025` создан и имеет полные права на схему `kholodkov_food` и права `USAGE`/`EXECUTE` на `exts`.
- [x] Все операции ниже выполнены под `SET ROLE inspector; SET search_path TO kholodkov_food, exts;`.

## 2. Генератор и очистка данных (FOOD-102, FOOD-103)
- [x] `CALL insert_test_data(10);` — выполнено без ошибок.
- [x] Проверка пропорций данных (BR-11.7):
  * `client`: 10
  * `courier`: 10
  * `product_category`: 10
  * `restaurant`: 10
  * `address`: 50
  * `product`: 50
  * `order`: 50
  * `payment`: 50
  * `review`: 50
- [x] Повторный вызов `CALL insert_test_data(5);` — добавляет данные корректно без конфликтов.
- [x] `CALL erase_test_data();` — очищает все таблицы без ошибок внешних ключей.

## 3. Процедуры, функции, триггер и представление (FOOD-104 — FOOD-108)
- [x] `CALL add_product(...)` — добавляет блюдо при корректных ID и выбрасывает исключение при несуществующем ресторане или категории.
- [x] Триггер `trg_rating_change` — при добавлении, изменении и удалении отзыва пересчитывает `rating` в `product` и `restaurant`.
- [x] `SELECT * FROM get_statistic();` — возвращает сводку по всем ресторанам.
- [x] `CALL courier_salary();` — рассчитывает выплаты в `courier_pay` и обновляет коэффициенты активных курьеров.
- [x] `SELECT * FROM how_much_money;` — выводит помесячную выручку, комиссию, разницу с прошлым месяцем и чистую прибыль без пропусков месяцев.

## 4. Резервная копия (FOOD-110)
- [x] Файл `db/foodexpress_kholodkov.backup` создан в формате `Custom` (`pg_dump -Fc -n kholodkov_food`).
- [x] Проверено восстановление в чистую БД через `pg_restore` без ошибок.