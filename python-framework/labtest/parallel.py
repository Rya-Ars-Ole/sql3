from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from threading import Barrier, BrokenBarrierError
from time import perf_counter
from typing import Callable, Generic, TypeVar


T = TypeVar("T")


@dataclass(frozen=True)
class WorkerResult(Generic[T]):
    worker: str
    value: T | None
    sqlstate: str | None
    error: str | None
    elapsed_ms: float

    @property
    def succeeded(self) -> bool:
        return self.error is None


class Checkpoints:
    """Named barriers for deterministic interleavings in unsafe scenarios."""

    def __init__(self, workers: int, *names: str, timeout: float = 5.0):
        self._barriers = {name: Barrier(workers) for name in names}
        self._timeout = timeout

    def wait(self, name: str) -> None:
        try:
            self._barriers[name].wait(timeout=self._timeout)
        except KeyError as error:
            raise ValueError(f"Unknown checkpoint: {name}") from error
        except BrokenBarrierError as error:
            raise TimeoutError(f"Checkpoint timed out: {name}") from error


def run_concurrently(
    workers: dict[str, Callable[[Barrier], T]],
    *,
    start_timeout: float = 5.0,
) -> list[WorkerResult[T]]:
    start = Barrier(len(workers))

    def invoke(name: str, action: Callable[[Barrier], T]) -> WorkerResult[T]:
        started = perf_counter()
        try:
            start.wait(timeout=start_timeout)
            value = action(start)
            return WorkerResult(
                worker=name,
                value=value,
                sqlstate=None,
                error=None,
                elapsed_ms=(perf_counter() - started) * 1000,
            )
        except Exception as error:  # Every worker must be reported.
            return WorkerResult(
                worker=name,
                value=None,
                sqlstate=getattr(error, "sqlstate", None),
                error=f"{type(error).__name__}: {error}",
                elapsed_ms=(perf_counter() - started) * 1000,
            )

    with ThreadPoolExecutor(max_workers=len(workers)) as executor:
        futures = [
            executor.submit(invoke, name, action)
            for name, action in workers.items()
        ]
        return [future.result() for future in futures]
