BEGIN;
SELECT *
FROM lab_store.take_processing_jobs(
    format('pgbench-%s', :client_id),
    10
);
COMMIT;
