-- Параметры первого запуска:
-- category_id = 4, min_price = 40000, max_price = 90000, limit = 30.

EXPLAIN (ANALYZE, BUFFERS, VERBOSE, SETTINGS, TIMING OFF)
SELECT
    p.product_id,
    p.sku,
    p.model_name,
    p.list_price,
    p.created_at
FROM lab_store.product AS p
WHERE p.category_id = 4
  AND p.discontinued_at IS NULL
  AND p.list_price BETWEEN 40000 AND 90000
ORDER BY p.list_price DESC, p.product_id
LIMIT 30;

-- Дополнительные параметры:
-- category_id: 4, 17, 29
-- диапазоны: 40000..41000, 40000..90000, 0..300000
-- LIMIT: 20, 1000, без LIMIT
