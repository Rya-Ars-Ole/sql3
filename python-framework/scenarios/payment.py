from decimal import Decimal
from threading import Barrier

from labtest.db import connect
from labtest.parallel import run_concurrently


ORDER_ID = 1


def order_total() -> Decimal:
    with connect(autocommit=True) as connection:
        return connection.execute(
            """
            SELECT sum(quantity * unit_price * (1 - discount_percent / 100.0))
            FROM lab_store.order_item
            WHERE order_id = %s
            """,
            (ORDER_ID,),
        ).fetchone()[0]


def prepare() -> Decimal:
    with connect() as connection, connection.transaction():
        connection.execute("DELETE FROM lab_store.payment WHERE order_id = %s", (ORDER_ID,))
    return order_total()


def worker(name: str, amount: Decimal):
    def action(_: Barrier):
        with connect() as connection, connection.transaction():
            return connection.execute(
                "SELECT lab_store.register_payment(%s, %s, %s)",
                (ORDER_ID, amount, f"{name}-reference"),
            ).fetchone()[0]
    return action


def check(total: Decimal, results) -> list[str]:
    problems = []
    successful = [r.value for r in results if r.error is None and r.value is not None]
    with connect(autocommit=True) as connection:
        paid = connection.execute(
            """
            SELECT coalesce(sum(amount), 0)
            FROM lab_store.payment
            WHERE order_id = %s AND status = 'confirmed'
            """,
            (ORDER_ID,),
        ).fetchone()[0]
    if paid > total:
        problems.append(f"confirmed payments={paid} exceed order total={total}")
    if len(successful) != 1:
        problems.append(f"expected one successful 70% payment, got {len(successful)}")
    return problems


def run():
    total = prepare()
    amount = (total * Decimal("0.70")).quantize(Decimal("0.01"))
    results = run_concurrently({
        "payment-a": worker("payment-a", amount),
        "payment-b": worker("payment-b", amount),
    })
    return results, check(total, results)
