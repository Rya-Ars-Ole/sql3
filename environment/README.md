# Учебная база лабораторной работы 3

## Запуск

```bash
docker compose up -d
docker compose ps
```

| Параметр | Значение |
|---|---|
| Host | `localhost` |
| Port | `5413` |
| Database | `sql_course` |
| User | `course` |
| Password | `course` |

При первом создании тома загружается профиль `correlated`, масштаб 1. Генерация может занять несколько десятков секунд.

## Смена профиля

В DBeaver или `psql`:

```sql
CALL lab_admin.generate_data('uniform', 1, 20261201);
CALL lab_admin.generate_data('skewed', 1, 20261201);
CALL lab_admin.generate_data('correlated', 1, 20261201);
```

Масштаб 1 создаёт приблизительно:

- 50 000 товаров
- 20 000 покупателей
- 200 000 заказов
- 500 000 позиций заказов
- 200 000 заданий обработки

Для более тяжёлого эксперимента используйте масштаб 2. Сначала убедитесь, что на диске достаточно места.

## Полный сброс

```bash
docker compose down -v
docker compose up -d
```

`down -v` удаляет том вместе с решениями студентов.
