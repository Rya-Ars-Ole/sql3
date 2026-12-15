import random
import time
from collections.abc import Callable
from typing import TypeVar

from psycopg import Error


T = TypeVar("T")
RETRYABLE_SQLSTATES = {"40001", "40P01"}


def run_transaction_with_retry(
    action: Callable[[], T],
    *,
    attempts: int = 5,
) -> T:
    """Retry the callback that must contain the entire transaction."""
    for attempt in range(1, attempts + 1):
        try:
            return action()
        except Error as error:
            if error.sqlstate not in RETRYABLE_SQLSTATES or attempt == attempts:
                raise
            delay = 0.02 * (2 ** (attempt - 1)) + random.uniform(0, 0.02)
            time.sleep(delay)

    raise AssertionError("unreachable")
