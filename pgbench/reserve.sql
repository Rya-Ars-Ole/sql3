\set product_id random(1, 100)
\set warehouse_id random(1, 10)

BEGIN;
SELECT lab_store.reserve_stock(
    :product_id,
    :warehouse_id,
    1,
    format('pgbench-%s', :client_id)
);
COMMIT;
