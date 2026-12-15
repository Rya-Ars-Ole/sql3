from dataclasses import asdict
import json

from .parallel import WorkerResult


def print_results(results: list[WorkerResult]) -> None:
    print(json.dumps(
        [asdict(result) for result in results],
        ensure_ascii=False,
        indent=2,
        default=str,
    ))


def unexpected_errors(results: list[WorkerResult]) -> list[WorkerResult]:
    return [result for result in results if result.error is not None]
