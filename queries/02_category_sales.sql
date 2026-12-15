-- Параметры первого запуска: период 30 дней, только completed.

EXPLAIN (ANALYZE, BUFFERS, VERBOSE, SETTINGS, TIMING OFF)
SELECT
    c.category_id,
    c.name,
    count(DISTINCT o.order_id) AS order_count,
    sum(
        oi.quantity * oi.unit_price
        * (1 - oi.discount_percent / 100.0)
    ) AS revenue
FROM lab_store.customer_order AS o
JOIN lab_store.order_item AS oi
  ON oi.order_id = o.order_id
JOIN lab_store.product AS p
  ON p.product_id = oi.product_id
JOIN lab_store.category AS c
  ON c.category_id = p.category_id
WHERE o.status = 'completed'
  AND o.ordered_at >= timestamptz '2025-08-01 00:00:00+07'
  AND o.ordered_at <  timestamptz '2025-09-01 00:00:00+07'
GROUP BY c.category_id, c.name
ORDER BY revenue DESC, c.category_id;

-- Сравните с периодом в один день и со всем доступным периодом.
-- Один вариант оптимизации должен рассматривать предварительную
-- фильтрацию или агрегирование, а не только новый индекс.
