-- В correlated большинство производителей связано с категорией.
-- Подберите существующую пару и заведомо редкую пару.

EXPLAIN (ANALYZE, BUFFERS, VERBOSE, SETTINGS, TIMING OFF)
SELECT
    p.product_id,
    p.sku,
    p.list_price
FROM lab_store.product AS p
WHERE p.category_id = 17
  AND p.manufacturer_id = 14
  AND p.list_price BETWEEN 100000 AND 160000;

-- После фиксации исходной оценки исследуйте:
-- CREATE STATISTICS ... (dependencies, mcv)
--     ON category_id, manufacturer_id
--     FROM lab_store.product;
-- ANALYZE lab_store.product;
