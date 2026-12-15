-- Исследуйте отдельно status = 'new' и два статуса.

EXPLAIN (ANALYZE, BUFFERS, VERBOSE, SETTINGS, TIMING OFF)
SELECT job_id, order_id, priority, created_at
FROM lab_store.processing_job
WHERE status = 'new'
ORDER BY priority DESC, created_at, job_id
LIMIT 50;

EXPLAIN (ANALYZE, BUFFERS, VERBOSE, SETTINGS, TIMING OFF)
SELECT job_id, order_id, priority, created_at
FROM lab_store.processing_job
WHERE status IN ('new', 'retry')
ORDER BY priority DESC, created_at, job_id
LIMIT 50;

-- Для изменения доли активных строк можно использовать, например:
-- UPDATE lab_store.processing_job
-- SET status = 'new', worker_name = NULL,
--     started_at = NULL, finished_at = NULL
-- WHERE job_id % 10 = 0;
-- После изменения выполните ANALYZE lab_store.processing_job.
