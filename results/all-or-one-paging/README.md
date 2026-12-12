# The optimal deterministic ratio for All-or-One Paging

**GitHoobar · 13 December 2026 · Developed with OpenAI Codex**

**Theorem.** With $k>0$ initially empty cache slots, the optimal deterministic competitive ratio for All-or-One Paging is exactly $2k-1$. The upper bound has zero additive cost. The matching lower bound allows any fixed additive constant.

[Lean proof](AllOrOne.lean#L1929) · [Mathematical argument](proof.md) · [Online example](paging.py) · [Offline checker](check.py)

**Status.** Lean 4.33.1 checked the proof and its kernel replay passed. This is a research manuscript awaiting independent review of the formalization, prior work and argument. No peer review, priority award or LeftToSolve acceptance is implied.

## Why the question matters

Consider workers with room for one resident model each. Some jobs can go to any worker holding the model. Other jobs must run on a named worker, so a second copy may be necessary. The scheduler must choose what to evict before it sees the next job.

In this abstraction a retrieval costs one, cached work is free, and there is no penalty for dropping a page. For four slots the sharp worst-case multiplier is seven against a scheduler that knows all future requests. No deterministic policy can promise six, even with a fixed startup allowance. These are bounds on retrievals. They give no latency or throughput estimate for real heterogeneous devices.

## What was known

[Chrobak et al., *Online Paging with Heterogeneous Cache Slots*, §§2 and 8](https://link.springer.com/article/10.1007/s00453-024-01270-z) state the model and conjecture the deterministic value. They also give the two-slot case. [Castenow et al., *The k-Server with Preferences Problem*](https://arxiv.org/abs/2205.11102) prove the $2k-1$ lower bound and give an upper bound of $2k+14$. Their marking analysis, including a $3k-2$ phase estimate, is relevant background. See also [Knollmann, Chapter 4](https://digital.ub.uni-paderborn.de/hs/download/pdf/7143322#page=93).

**Contribution claimed for review.** The matching upper bound for all $k$, via ordered search and records retained across changes of the offline optimum. The proof also formalizes the known lower bound. The randomized conjecture and more general slot families are separate questions.

On 13 December 2026 (India time) we checked the journal statement, the preferences paper and the thesis, and searched indexed web and arXiv results for All-or-One Paging, heterogeneous cache slots, k-server with preferences, and any-or-one multi-commodity k-server, including the terms deterministic, optimal, tight, conjecture and 2k-1. We found no earlier general matching upper bound. This search cannot exclude an unindexed or independently circulating argument.

## Statement audit

The final theorem [Optimal.exactRatio](AllOrOne.lean#L1929) proves that $2k-1$ is the **least element** of the set of achievable nonnegative real competitive ratios. The [definition of Achievable](AllOrOne.lean#L1924) quantifies a single policy and a real allowance before the input and the offline schedule.

| Paper convention | Formalization |
|---|---|
| $k$ named slots and arbitrary page IDs | Finite slot indices and natural-number labels. Every finite page alphabet embeds. |
| General or specific requests | An optional slot. With no slot, any one copy suffices. |
| Empty start and duplicate copies | [Config and empty](AllOrOne.lean#L1668) use one optional label per slot. There is no injectivity condition. |
| One retrieval for each newly assigned nonempty slot | [charge and loads](AllOrOne.lean#L1674) compare consecutive contents, including at time one. Eviction is free. |
| Unrestricted offline sequence | [Schedule](AllOrOne.lean#L1679) permits simultaneous changes, prefetches and duplication. Each resulting placement must serve the request. Bounding all schedules bounds the minimum. |
| Online determinism | [Algorithm](AllOrOne.lean#L1684) has an arbitrary state type. Its step receives only that state and the current request. Even voluntary retrievals are allowed. |
| Upper and lower bounds | [Paging.upper](AllOrOne.lean#L1774) has no allowance. [Optimal.lower](AllOrOne.lean#L1908) forces at least $(2k-1)n$ loads with offline cost at most $k+n$ for every $n$. |

The core proof uses distinct dummy labels for empty slots. It delays free offline evictions until the next write, then translates back to the empty-cache model. The final result has no hypothesis on the initial contents beyond the empty start, the request horizon, the number of offline moves, or the mix of request types.

## Verify

With Elan and Python 3.9 or later, run from this directory. The manifest pins the dependencies. The first command gets the Mathlib cache for a fresh checkout. The verification here used already cached dependencies at those revisions.

```sh
lake exe cache get
lake build AllOrOne
lake env leanchecker -v AllOrOne
python3 -B check.py
```

The standalone file also compiles directly with `lake env lean AllOrOne.lean` in a Lean 4.33.1 project with Mathlib revision `0df444a360eaa60ab8c11dca51a86af692955474`. The final axiom report lists only `propext`, `Classical.choice` and `Quot.sound`. Lean's bundled checker replays declarations with the same kernel. It is not an independent mathematical referee.

## Try the policy

```python
from paging import Cache

workers = Cache(3)
for model, worker in [(0, 0), (1, 1), (2, 2), (3, None), (0, None)]:
    slot = workers.request(model, worker)
    print(slot, workers.contents(), workers.loads)
```

The returned slot identifies a retrieval. A return value of `None` indicates a cache hit. A request with `worker=None` can use any worker. The [checker](check.py) continues this example through a second copy of model 3 and compares against exact offline optimization after every job.

| Check | Online loads | Offline minimum |
|---|---:|---:|
| Three workers, twelve mixed jobs | 12 | 7 |
| Three slots, 2,000 seeded requests | 1,149 | 842 |
| Four slots, twenty adverse scans after initialization | 144 | 24 |

The checker also exhausts 66,429 nonempty streams of length at most five with two slots and three labels. Its offline dynamic program explicitly allows empty slots and duplicates. It minimizes across one previous coordinate at a time and then filters for service. Only the checker enumerates placements.

**Implementation scope.** The Lean policy is a mathematical construction using classical choice and the optimum of the retained prefix. The Python implementation uses local tests for impossible requests to delay a phase change until necessary. It does not query the offline checker. This is a separately tested implementation, without a machine-checked equivalence to the Lean policy. The [proof notes](proof.md) explain the relationship, limitations and failed approaches.
