"""Deterministic CPU-only tests. Run with python3 -B check.py."""
from copy import deepcopy
from itertools import product
from random import Random
from paging import Cache


class Offline:
    """All placements, including duplicates and empty slots.

    The transition cost is separable. Minimize over each predecessor
    coordinate in turn, then require the new placement to serve the job.
    This allows arbitrary simultaneous prefetch and free eviction.
    """
    def __init__(self, slots, pages):
        self.k = slots
        states = list(product([None, *range(pages)], repeat=slots))
        self.lines = []
        for i in range(slots):
            groups = {}
            for t, v in enumerate(states):
                groups.setdefault(v[:i] + v[i+1:], []).append(t)
            self.lines.append(list(groups.values()))
        self.start = [0] + [float("inf")] * (len(states)-1)
        self.reject = {
            (p, i): [t for t, v in enumerate(states)
                     if (p not in v if i is None else v[i] != p)]
            for p in range(pages) for i in [None, *range(slots)]
        }

    def step(self, previous, job):
        c = previous.copy()
        for groups in self.lines:
            for line in groups:
                best = min(c[t] for t in line)
                c[line[0]] = best
                for t in line[1:]:
                    c[t] = min(c[t], best + 1)
        for t in self.reject[job]:
            c[t] = float("inf")
        return c


def check_one(cache, oracle, costs, job):
    p, i = job
    old = cache.contents()
    loaded = cache.request(p, i)
    new = cache.contents()
    assert (p in new if i is None else new[i] == p)
    assert (loaded is None) == (p in old if i is None else old[i] == p)
    assert sum(x != y for x, y in zip(old, new)) == int(loaded is not None)
    after = oracle.step(costs, job)
    assert cache.phases <= min(after)
    assert cache.loads <= (2*cache.k-1) * min(after)
    return after


def replay(k, pages, jobs, verbose=False):
    c, oracle = Cache(k), Offline(k, pages)
    costs = oracle.start
    if verbose:
        print("page  pin  load   placement         total  OPT")
    for job in jobs:
        before = c.loads
        costs = check_one(c, oracle, costs, job)
        if verbose:
            print(f"{job[0]:>4} {str(job[1]):>5} {c.loads-before:>5}   "
                  f"{str(c.contents()):<17} {c.loads:>4} {min(costs):>4}")
    return c.loads, min(costs)


def exhaustive():
    oracle = Offline(2, 3)

    def walk(cache, costs, depth):
        if not depth:
            return 0
        count = 0
        for job in oracle.reject:
            child = deepcopy(cache)
            after = check_one(child, oracle, costs, job)
            count += 1 + walk(child, after, depth-1)
        return count

    print("two slots, three labels, lengths 1 to 5:", walk(Cache(2), oracle.start, 5))


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("enable assertions by running without -O")
    # Three workers with one resident artifact each. None means any worker.
    jobs = [(0, 0), (1, 1), (2, 2), (3, None), (0, None), (3, None),
            (1, 1), (3, 2), (3, 0), (4, None), (0, 0), (3, None)]
    print("example loads and optimum:", replay(3, 5, jobs, verbose=True))
    exhaustive()
    rng = Random(44911)
    for k, pages, n in [(1, 4, 500), (2, 4, 1000), (3, 5, 2000), (4, 5, 500)]:
        jobs = [(rng.randrange(pages), rng.choice([None, None, rng.randrange(k)]))
                for _ in range(n)]
        print("seeded", k, n, replay(k, pages, jobs))
    for k in (2, 3, 4):
        jobs = [(i, i) for i in range(k)]
        rounds = 20
        for t in range(rounds):
            x = k - t % 2
            jobs += [(p, None) for j in range(k-1) for p in (x, j)] + [(x, None)]
        result = replay(k, k+1, jobs)
        assert result == (k+(2*k-1)*rounds, k+rounds)
        print("scan", k, len(jobs), result)
