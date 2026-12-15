from threading import Barrier

from labtest.db import connect
from labtest.parallel import run_concurrently


PRODUCT_ID = 1
WAREHOUSE_ID = 1
INITIAL_QUANTITY = 5


def prepare() -> None:
    with connect() as connection, connection.transaction():
        connection.execute(
            "DELETE FROM lab_store.reservation WHERE product_id = %s AND warehouse_id = %s",
            (PRODUCT_ID, WAREHOUSE_ID),
        )
        connection.execute(
            """
            UPDATE lab_store.stock
            SET quantity = %s, reserved_quantity = 0
            WHERE product_id = %s AND warehouse_id = %s
            """,
            (INITIAL_QUANTITY, PRODUCT_ID, WAREHOUSE_ID),
        )


def worker(name: str):
    def action(_: Barrier):
        with connect() as connection, connection.transaction():
            return connection.execute(
                "SELECT lab_store.reserve_stock(%s, %s, 1, %s)",
                (PRODUCT_ID, WAREHOUSE_ID, name),
            ).fetchone()[0]
    return action


def check(results) -> list[str]:
    problems = []
    successful_ids = [r.value for r in results if r.error is None and r.value is not None]

    with connect(autocommit=True) as connection:
        quantity, reserved = connection.execute(
            """
            SELECT quantity, reserved_quantity
            FROM lab_store.stock
            WHERE product_id = %s AND warehouse_id = %s
            """,
            (PRODUCT_ID, WAREHOUSE_ID),
        ).fetchone()
        reservation_sum = connection.execute(
            """
            SELECT coalesce(sum(quantity), 0)
            FROM lab_store.reservation
            WHERE product_id = %s AND warehouse_id = %s AND status = 'active'
            """,
            (PRODUCT_ID, WAREHOUSE_ID),
        ).fetchone()[0]

    if reserved > quantity:
        problems.append(f"reserved_quantity={reserved} exceeds quantity={quantity}")
    if reserved != reservation_sum:
        problems.append(f"stock reserved={reserved}, reservation sum={reservation_sum}")
    if reserved != len(successful_ids):
        problems.append(f"reserved={reserved}, successful calls={len(successful_ids)}")
    return problems


def run(workers: int):
    prepare()
    results = run_concurrently({
        f"reserve-{n}": worker(f"worker-{n}")
        for n in range(1, workers + 1)
    })
    return results, check(results)
