import os

import psycopg


DSN = os.getenv(
    "LAB_DATABASE_URL",
    "postgresql://course:course@localhost:5413/sql_course",
)


def connect(*, autocommit: bool = False) -> psycopg.Connection:
    connection = psycopg.connect(DSN, autocommit=autocommit)
    connection.execute("SET statement_timeout = '15s'")
    connection.execute("SET lock_timeout = '5s'")
    return connection
