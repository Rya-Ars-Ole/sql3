import argparse
import sys

from labtest.report import print_results
from scenarios import payment, probe, queue, reserve


def repeat(iterations, scenario):
    failures = []
    for iteration in range(1, iterations + 1):
        results, problems = scenario()
        if problems or any(result.error for result in results):
            failures.append((iteration, results, problems))
            print(f"iteration {iteration}: FAILED")
            print_results(results)
            for problem in problems:
                print(f"invariant: {problem}")
        else:
            print(f"iteration {iteration}: ok")
    return failures


def main() -> int:
    parser = argparse.ArgumentParser()
    subparsers = parser.add_subparsers(dest="command", required=True)
    subparsers.add_parser("probe")

    reserve_parser = subparsers.add_parser("reserve")
    reserve_parser.add_argument("--workers", type=int, default=10)
    reserve_parser.add_argument("--iterations", type=int, default=20)

    queue_parser = subparsers.add_parser("queue")
    queue_parser.add_argument("--workers", type=int, default=8)
    queue_parser.add_argument("--iterations", type=int, default=20)

    payment_parser = subparsers.add_parser("payment")
    payment_parser.add_argument("--iterations", type=int, default=20)

    args = parser.parse_args()
    if args.command == "probe":
        probe.run()
        return 0
    if args.command == "reserve":
        failures = repeat(args.iterations, lambda: reserve.run(args.workers))
    elif args.command == "queue":
        failures = repeat(args.iterations, lambda: queue.run(args.workers))
    else:
        failures = repeat(args.iterations, payment.run)

    print(f"failed iterations: {len(failures)}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
