"""All-or-One paging, online reference implementation (Python 3.9+).

No future input, target sets, or offline costs are used. Each request
returns the slot loaded, or None on a hit. Page IDs are nonnegative ints.
The separately verified Lean existence proof does not certify this code.
"""


class Cache:
    def __init__(self, slots):
        if type(slots) is not int or slots < 1:
            raise ValueError("slots must be a positive integer")
        self.k = slots
        self.v = [-1-i for i in range(slots)]  # distinct empty slots
        self.records = list(range(slots))
        self.active = set()
        self.mode = "mark"
        self.marks = []
        self.loads = self.phases = self.credit = 0

    def contents(self):
        return tuple(x if x >= 0 else None for x in self.v)

    def _restart(self):
        self.phases += 1
        self.credit += 2*self.k-1
        self.active = set(range(self.k))
        self.marks, self.records = self.records, []
        self.mode = "mark"

    def _lock(self, i, p):
        self.active.remove(i)
        if all(self.v[j] != p for j in self.records):
            self.records.append(i)
        return i

    def _mark(self, p, pin, locked):
        if pin is not None:
            if (len(self.active) == 1 and self.credit + len(self.records) == self.k
                    and p in locked):
                return None
            self.marks = [j for j in self.marks if j != pin and self.v[j] != p]
            return self._lock(pin, p)
        if len(self.marks) < len(self.active):
            i = min(self.active.difference(self.marks))
            self.marks.append(i)
            return i
        # A fresh general miss against a full set of marks starts a
        # projected ordered search on the still active slots.
        self.rank = {self.v[j]: t for t, j in enumerate(self.marks)}
        self.rank[p] = len(self.rank)
        self.base = {j: self.v[j] for j in self.active}
        self.spare = p
        self.test = None
        self.remaining = 2*len(self.active)-1
        self.mode = "ordered"
        return self._ordered(p, pin, locked)

    def _choose(self, p, pin):
        a, i = self.base, self.test
        if self.remaining == 1:
            assert len(self.active) == 1
            return self._lock(next(iter(self.active)), p)
        # A virtual hit can be paid for by copying just one slot.
        for j in self.active:
            if (pin is None or pin == j) and (self.spare if j == i else a[j]) == p:
                return j
        if i is not None and p == a[i]:
            if pin is not None and pin != i:
                return None
            self.test = None
            return self._lock(i, p)
        if pin is None:
            if i is not None or p != self.spare:
                return None
            j = min(self.active, key=lambda t: self.rank[a[t]])
            self.test = j
            return j
        if p == self.spare:
            self.spare = a[pin]
            return self._lock(pin, p)
        t = next((j for j in self.active if a[j] == p), None)
        if t is None:
            return None
        if pin == i:
            # The first old page was omitted. Only a permutation remains.
            a[t] = self.spare
            self.spare = self.test = None
        else:
            a[t] = a[pin]
        return self._lock(pin, p)

    def _ordered(self, p, pin, locked):
        if p in locked:
            return None
        i = self._choose(p, pin)
        if i is not None:
            self.remaining -= 1
        return i

    def _try(self, p, pin):
        if not self.active or (pin is not None and pin not in self.active):
            return None
        locked = {x for j, x in enumerate(self.v) if j not in self.active}
        if self.mode == "mark":
            return self._mark(p, pin, locked)
        return self._ordered(p, pin, locked)

    def request(self, page, pin=None):
        if type(page) is not int or page < 0:
            raise ValueError("page must be a nonnegative integer")
        if pin is not None and (type(pin) is not int or not 0 <= pin < self.k):
            raise ValueError("pin must be a valid slot or None")
        if (page in self.v if pin is None else self.v[pin] == page):
            return None
        i = self._try(page, pin)
        if i is None:
            self._restart()
            i = self._try(page, pin)
        assert i is not None and (pin is None or i == pin)
        self.v[i] = page
        self.loads += 1
        self.credit -= 1
        assert self.credit >= 0 and self.credit + len(self.records) >= self.k
        assert len(set(self.v[j] for j in self.records)) == len(self.records)
        return i
