\set order_id random(1, 1000)
\set reference random(1, 1000000000)

BEGIN;
SELECT lab_store.register_payment(
    :order_id,
    100,
    format('pgbench-%s-%s', :client_id, :reference)
);
COMMIT;
