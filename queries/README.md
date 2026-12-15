# Исходные запросы

Файлы содержат воспроизводимые параметры для первого запуска. В работе нужно исследовать дополнительные параметры из задания.

Перед серией измерений:

```sql
SELECT * FROM lab_admin.dataset_metadata;
ANALYZE;
```

Сохраняйте план через DBeaver либо используйте формат JSON:

```sql
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, SETTINGS, TIMING OFF, FORMAT JSON)
SELECT ...;
```
