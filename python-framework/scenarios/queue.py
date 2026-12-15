from collections import Counter
from threading import Barrier

from labtest.db import connect
from labtest.parallel import run_concurrently


BATCH_SIZE = 10
TEST_JOBS = 100


def prepare() -> None:
    with connect() as connection, connection.transaction():
        connection.execute(
            """
            UPDATE lab_store.processing_job
            SET status = 'done', worker_name = 'seed-worker',
                started_at = created_at, finished_at = created_at
            """
        )
        connection.execute(
            """
            UPDATE lab_store.processing_job
            SET status = 'new', worker_name = NULL,
                started_at = NULL, finished_at = NULL
            WHERE job_id <= %s
            """,
            (TEST_JOBS,),
        )


def worker(name: str):
    def action(_: Barrier):
        with connect() as connection, connection.transaction():
            rows = connection.execute(
                "SELECT * FROM lab_store.take_processing_jobs(%s, %s)",
                (name, BATCH_SIZE),
            ).fetchall()
            return [row[0] for row in rows]
    return action


def check(results) -> list[str]:
    problems = []
    returned = [job for r in results if r.error is None for job in (r.value or [])]
    duplicates = [job for job, count in Counter(returned).items() if count > 1]
    if duplicates:
        problems.append(f"jobs returned to multiple workers: {duplicates[:10]}")

    with connect(autocommit=True) as connection:
        assigned = connection.execute(
            """
            SELECT count(*)
            FROM lab_store.processing_job
            WHERE job_id <= %s AND status = 'processing'
              AND worker_name IS NOT NULL AND started_at IS NOT NULL
            """,
            (TEST_JOBS,),
        ).fetchone()[0]

    if assigned != len(returned):
        problems.append(f"assigned rows={assigned}, returned rows={len(returned)}")
    return problems


def run(workers: int):
    prepare()
    results = run_concurrently({
        f"queue-{n}": worker(f"worker-{n}")
        for n in range(1, workers + 1)
    })
    return results, check(results)
