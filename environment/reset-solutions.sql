-- Удаляет объекты решения с обязательным префиксом lab03_.
-- Данные не изменяются.

DO $$
DECLARE
    item record;
BEGIN
    FOR item IN
        SELECT schemaname, indexname
        FROM pg_indexes
        WHERE schemaname = 'lab_store'
          AND indexname LIKE 'lab03\_%' ESCAPE '\'
    LOOP
        EXECUTE format(
            'DROP INDEX IF EXISTS %I.%I',
            item.schemaname,
            item.indexname
        );
    END LOOP;

    FOR item IN
        SELECT
            n.nspname AS schema_name,
            s.stxname AS statistics_name
        FROM pg_statistic_ext AS s
        JOIN pg_namespace AS n ON n.oid = s.stxnamespace
        WHERE n.nspname = 'lab_store'
          AND s.stxname LIKE 'lab03\_%' ESCAPE '\'
    LOOP
        EXECUTE format(
            'DROP STATISTICS IF EXISTS %I.%I',
            item.schema_name,
            item.statistics_name
        );
    END LOOP;
END;
$$;

DROP FUNCTION IF EXISTS lab_store.reserve_stock(bigint, bigint, integer, text);
DROP FUNCTION IF EXISTS lab_store.take_processing_jobs(text, integer);
DROP FUNCTION IF EXISTS lab_store.register_payment(bigint, numeric, text);

ANALYZE;
