# Records across changes of the offline optimum

GitHoobar, with OpenAI Codex · 13 December 2026

This is a guide to the [standalone Lean proof](AllOrOne.lean). The [statement audit and references](README.md) give the original model. Write $C=2k-1$.

## 1. The information to retain

First work with a common full cache of distinct pages and charge every changed slot. Ignore hits. Deleting requests from an offline run can only decrease its cost by the triangle inequality. It is therefore enough to compare against the retained miss history.

Let $n$ be the minimum offline cost on this history and let $b=Cn-m$, where $m$ is the number of online misses. Denote the online placement by $v$. An endpoint is the final placement of an offline run. Offline may change arbitrarily many coordinates at once.

Keep an ordered list $P$ of **records**. Each record names a slot and its current page. The pages are distinct. We maintain three facts.

1. Every endpoint of cost $n$ agrees with every record in its exact slot.
2. Every endpoint of cost $n+1$ contains the recorded pages with at most one omission. If a record is omitted, all earlier records are in their exact slots.
3. $b+|P|\ge k$.

Initially record all slots. The only zero-cost endpoint is the initial placement. There is no cost-one run of the empty history.

The key point is that **one extra move can remove a record but cannot also scramble the earlier ones**. Suppose a miss does not increase the optimum. A run ending at cost $n+1$ either stayed put from that cost level, or spent its last unit from a cost-$n$ endpoint. In the first case use fact 2. In the second case all but at most one record are still in their slots by fact 1. Consequently the policy can append a newly forced slot as the last record whenever the requested label is new among the records. That page is present in every new endpoint, even one that spent its last unit earlier. No old record is overwritten.

If the optimum rises, it rises by exactly one since one load suffices. Both cases just considered now describe **every new optimum before the online reply**. Start a stationary search with the old records as its marks. Clear the record list and rebuild it. Including the crossing request we have

$$b+C\ge 3k-|P|-1.$$

The new cost-$n+2$ endpoints can be arbitrary. After the reply there is at most one new record, so fact 2 is automatic. This removes any need to predict further layers of offline costs. See [Rollover.nextLayer, restart and advance](AllOrOne.lean#L1480).

## 2. A search with one possibly missing mark

While the optimum is unchanged, the new optimal endpoints are precisely the previous optimal endpoints that serve the new request. Use a set $U$ of active slots, and an ordered subset $G$ of marked slots within $U$. Let $u=|U|$ and $g=|G|$. The current candidates agree with us outside $U$. Within $U$ require the condition of fact 2 for $G$. Count occurrences only inside $U$. The marked pages are distinct and none is locked outside $U$.

These lists have different jobs. The marks constrain the current optimum. Records on locked slots constrain the next cost level. Let $z=k-u-|P|$ count locks that earned no record. Our reserve is

$$b\ge z+u,\qquad b\ge z+3u-g-1.$$

The first inequality is fact 3. The second holds at restart by the crossing inequality. When only one active slot remains and $b=z+1$, require that its page in every current candidate differs from every locked label. This holds at restart for $k=1$ because there are no locks.

**General miss, fewer marks than slots.** Use any unmarked active slot and mark the incoming page last. Every surviving target has the new page in an active slot. A pre-existing omission still fixes earlier marks. The second reserve drops by one, and the first remains covered since $g<u$. If $u=1$, the only active slot must now hold this fresh page.

**Pin miss.** Lock its slot, unmark that slot and remove the mark bearing the requested page, if any. At most two marks disappear. Each remaining mark absent on the smaller set was already absent, since the removed slot now holds the requested label. The order property survives. Record the new lock if its page is new among records. The term $3u-g-1$ drops by at least one.

If the page was already recorded, skip this record. No active mark has that page, so at most one mark disappears. The extra unit saved covers the increase in $z$. When $u=1$, a duplicate pin in the tight case is excluded by the single-slot condition.

**The last-slot check.** A new lock that earns a record cannot leave $u'=1$ and $b'=z'+1$ since the old two-slot reserve was at least three plus $z$. A duplicate pin can do so only if both active slots were marked. The two marks were distinct and neither was the incoming duplicate. At least one must survive in the other slot. Its page differs from all locked pages, including the new lock. This proves the extra condition by induction. See [Carry.lastDuplicate and pinned](AllOrOne.lean#L1151).

## 3. All active slots marked

A fresh general miss now requires an additional page $p$. Every survivor must have exactly $u-1$ of the $u$ active labels plus $p$, each once. The prefix preceding the omitted label is fixed. In particular active target labels remain disjoint from the locked ones. The remaining budget after setting $z$ aside is at least $2u-1$.

Restrict to these slots and use a virtual placement $a$ with distinct labels and a spare $p$. Initially $a$ is the active online placement. Fix an order on labels agreeing with the order of marks. A start state allows any permutation of $a$, or a permutation replacing one label by the spare and fixing all earlier labels. Locked slots in this subproblem are fixed throughout. The four modes below use $s$ for the number of still unresolved slots.

| Mode | Virtual placement | Reserve |
|---|---|---:|
| Start | base $a$ | $\max(0,2s-1)$ |
| Test | spare in the earliest unresolved slot $i$ | $2s-2$ |
| Permutation | all remaining labels determined as a set | $\max(0,2s-2)$ |
| Tail | at most one unresolved slot | $s$ |

A virtual hit costs nothing. On a virtual miss use the following transitions.

* In start mode a general miss must request the spare. Put it at $i$ and enter test mode. If only one slot remains, settle it directly. In test mode any survivor that contains $a_i$ must hold it at $i$, since otherwise the omitted label could not be later than the earliest one. Restore and lock $i$ when $a_i$ is requested, then resume start mode.
* A start-mode pin to the spare fixes its slot and makes the displaced page the new spare. A pin to another old page swaps its two slots in the virtual placement and fixes the pinned slot. For any omitted label, neither displaced label could have been earlier than that omission. The pinned slot would have been fixed or the pinned page would have been duplicated. Thus the order condition is preserved.
* In a test, an old-page pin away from $i$ uses the same swap. A pin at $i$ to a different old page means $a_i$ is absent. Swap and enter permutation mode. A pin of the spare elsewhere locks that slot and makes its old label the new spare at $i$. With just two unresolved slots, leave the duplicate temporarily and reserve one load for the last slot.
* In permutation mode only pins can miss virtually. Swap and settle the pinned slot. The tail is settled by its first missing request.

Every virtual change is paid for by the decrease of the reserve. On a real miss copy only the serving coordinate from the updated virtual placement. This saves one unit of Hamming distance compared to leaving the real cache unchanged. Thus distance plus virtual reserve pays for every real miss.

The reserve is at least $s$ except possibly when only one unresolved slot remains. If the actual remaining subproblem budget is one, the next miss has a unique possible destination and settles that slot directly. From two or more slots we always had at least two loads. Thus the residual subproblem budget covers all unresolved slots, and each newly settled slot was just requested. Its label is distinct from all previous records, by injectivity and separation from outside locks. We can record it immediately. This proves fact 3 throughout the projection. See [Ordered](AllOrOne.lean#L347), [Records.pick](AllOrOne.lean#L998) and [Carry.projected](AllOrOne.lean#L1151).

## 4. Finishing the comparison

At every miss, the rule for the current mode supplies a legal reply and preserves all the invariants. This is [Carry.next](AllOrOne.lean#L1151). In particular it does not choose a different reply for each target. It sees the request and the family, and the same reply works for all compatible targets. At an optimum increase, reset first as in section 1. [Rollover.advance](AllOrOne.lean#L1480) verifies the accounting identity

$$1+b_{\rm new}+C n_{\rm old}=b_{\rm old}+C n_{\rm new}.$$

Summing proves the strict upper bound since credit never becomes negative. There is no cutoff on the number of restarts. A prefix optimum is a function of the observed history alone. It can also be computed by finite dynamic programming, restricting to initial and requested labels since loading an unrequested label can be postponed.

To start empty, use $k$ distinct dummy pages and shift every actual page ID by $k$. Delay offline evictions until an assignment is made, which cannot increase retrievals. Decode dummy entries as empty slots. The actual online cost is at most the virtual cost. [Paging.upper](AllOrOne.lean#L1774) performs both comparisons.

For completeness the [lower bound](AllOrOne.lean#L1788) follows the known hidden-destination adversary. Start with a full virtual comparator, choose a fresh page, and consider every possible single-slot replacement. Request the fresh page. If several candidates remain, remove the probed slot from consideration, request its original label there, and repeat. At least $2k-1$ loads can be forced against one replacement. Repeat from that comparator, choosing a fresh page missing from both caches. The virtual offline start adds at most $k$ retrievals. Even a nonlazy online policy can be followed by a lazy one with no higher total cost. Count as debt the occupied slots of the nonlazy policy that do not match the follower. Each retrieval increases debt by at most one, a free deletion cannot increase it, and each follower load removes one mismatch. Thus for every $n$ we can force $(2k-1)n$ loads against at most $k+n$. Any smaller real multiplier fails for sufficiently large $n$, regardless of the allowance.

## 5. Implementation and failed approaches

The [Python example](paging.py) uses a conservative phase counter. It can delay a restart while its current conditions might still be feasible. With this interpretation the counter is a lower bound on offline cost. The same two-layer argument explains why this is useful. If no endpoint exists at the current count, the next layer is stationary until the counter increases. When the counter increases the one-record condition on the following layer starts afresh. A mismatch at an already locked slot, an impossible ordered request, or a duplicate pin excluded by the last-slot check can trigger a restart. The demo uses lists, sets and per-slot labels. It stores no offline placements. The proof in Lean uses the true retained-prefix optimum. The Python refinement is tested separately.

Three tempting simplifications caused trouble during the investigation.

* Saving only the unique optimum loses information. A history can have many one-extra-load endpoints. They can become optimal on the very next miss.
* Renewing a probe order arbitrarily can lose the necessary prefix condition. The next search inherits the chronological order in which slots became forced.
* Charging every lock as a new distinct record fails for duplicate pins. Requiring a spare load unconditionally in the final slot also fails to propagate from two marked slots. The last-slot argument uses the actual surviving pages to handle this case.

These obstacles concern the proof methods. Only the hidden-destination argument supplies the matching impossibility result for smaller ratios.
