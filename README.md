# Аналитическое хранилище интернет-магазина

Проект построен с использованием dbt и Greenplum. Он преобразует исходные данные интернет-магазина в аналитические витрины со схемой «звезда».

## Архитектура

- **Staging (`analytics_staging`)** — подготовка исходных таблиц.
- **Intermediate (`analytics_intermediate`)** — объединение таблиц, агрегации и бизнес-логика.
- **Marts (`analytics_marts`)** — итоговые аналитические витрины.

## Модель данных

### Аналитические витрины

| Модель | Зерно | Назначение |
|---|---|---|
| `fct_orders` | Один заказ | Анализ сумм, оплат и статусов заказов |
| `fct_order_items` | Один товар в заказе | Анализ продаж отдельных товаров |
| `dim_customers` | Один клиент | Анализ клиентов и их покупок |
| `dim_products` | Один товар | Анализ товаров, брендов и категорий |
| `dim_dates` | Один календарный день | Анализ показателей во времени |

### Схема связей

### ER-диаграмма схемы «звезда»

```mermaid
erDiagram
    dim_customers ||--o{ fct_orders : "customer_id"
    dim_customers ||--o{ fct_order_items : "customer_id"
    dim_products ||--o{ fct_order_items : "product_id"
    dim_dates ||--o{ fct_orders : "order_date"
    dim_dates ||--o{ fct_order_items : "order_date"
    fct_orders ||--o{ fct_order_items : "order_id"
```

### Граф зависимостей dbt

Скриншот графа находится в `docs/lineage.png`.

## Настройки хранения Greenplum

| Витрина | Настройка | Обоснование |
|---|---|---|
| `fct_orders` | `distributed_by='order_id', orientation='column'` | Распределение по ключу заказа для равномерной нагрузки; колоночное хранение для широкого факта. |
| `fct_order_items` | `distributed_by='order_id', orientation='column'` | Тот же ключ, что у `fct_orders`, — соединение по `order_id` без пересылки строк. |
| `dim_customers` | `distributed_replicated=true, orientation='column'` | Маленькое измерение реплицируется на сегменты, JOIN идёт локально. |
| `dim_products` | `distributed_replicated=true, orientation='column'` | Маленькое измерение реплицируется, JOIN по `product_id` без пересылки. |
| `dim_dates` | `distributed_replicated=true, orientation='column'` | Небольшой календарь реплицируется, JOIN по `order_date` без пересылки. |

## Бизнес-логика

Подтверждённая покупка — заказ со статусом `paid`, для которого существует хотя бы одна успешная положительная операция оплаты.

Платежи предварительно агрегируются по заказу. Возвраты учитываются отдельно.

Стоимость позиции после скидки:

`line_amount = quantity * unit_price - discount_amount`

Тестовые заказы исключены из фактов. Клиенты без подтверждённых покупок сохраняются в `dim_customers`.

## Проверки качества данных

В проекте используются тесты `unique`, `not_null`, `relationships`, `accepted_values` и собственный generic-тест `non_negative`.

Также реализованы четыре бизнес-теста:
- сверка суммы заказов с суммой позиций;
- сверка подтверждённых покупок с исходными таблицами;
- проверка полного возврата возвращённых заказов;
- проверка отсутствия переплаты по подтверждённым заказам.

Тест переплаты настроен с уровнем `warn`. Он обнаруживает заказ 113, по которому сумма успешных списаний превышает сумму заказа из-за повторного списания. Предупреждение сохранено намеренно.

## Запуск проекта

Запуск контейнеров:

`docker compose up -d`

Проверка подключения:

`docker compose run --rm dbt debug`

Сборка моделей и тестирование:

`docker compose run --rm dbt build`

Генерация документации:

`docker compose run --rm dbt docs generate`

Запуск документации:

`docker compose run --rm --service-ports dbt docs serve --host 0.0.0.0 --port 8080 --no-browser`

Документация доступна по адресу http://localhost:8080.
