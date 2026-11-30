"""Convert a small controller's transition table on stdin into a Lean proof."""

from collections import deque
import json
import sys


def read_machine(data):
    if not isinstance(data, dict):
        raise ValueError("expected an object with states and buttons")
    states = data.get("states")
    buttons = data.get("buttons")
    if type(states) is not int or states < 1 or not isinstance(buttons, list):
        raise ValueError("states must be a positive integer and buttons a list")
    for button in buttons:
        if not isinstance(button, list) or len(button) != states:
            raise ValueError("each button must have one destination per state")
        if any(type(q) is not int or not 0 <= q < states for q in button):
            raise ValueError("destinations must be integer state indices")
    return states, buttons


def certificate(states, buttons):
    full = (1 << states) - 1
    incoming = [[] for _ in range(full + 1)]
    for a, button in enumerate(buttons):
        images = [0] * (full + 1)
        for subset in range(1, full + 1):
            bit = subset & -subset
            destination = button[bit.bit_length() - 1]
            image = images[subset ^ bit] | (1 << destination)
            images[subset] = image
            incoming[image].append((subset, a))

    distance = [-1] * (full + 1)
    successor = {}
    queue = deque(1 << q for q in range(states))
    for subset in queue:
        distance[subset] = 0
    while queue:
        image = queue.popleft()
        for subset, a in incoming[image]:
            if distance[subset] == -1:
                distance[subset] = distance[image] + 1
                successor[subset] = (a, image)
                queue.append(subset)
    if distance[full] == -1:
        raise ValueError("this machine has no reset word")

    # A proper subset with the same distance certifies the larger subset too.
    # Monotonicity means it suffices to check single-state deletions.
    rows = []
    for subset in range(1, full + 1):
        if distance[subset] <= 0:
            continue
        members = [q for q in range(states) if subset & (1 << q)]
        if all(distance[subset ^ (1 << q)] < distance[subset] for q in members):
            rows.append((members, distance[subset]))

    word = []
    current = full
    while current in successor:
        a, current = successor[current]
        word.append(a)
    return rows, word, current.bit_length() - 1


def numerals(items):
    return ", ".join(map(str, items))


def lean_source(states, buttons, rows, word, target):
    columns = ", ".join("#v[" + numerals(button) + "]" for button in buttons)
    threshold = len(word)
    def row_source(row):
        members, weight = row
        return "({" + numerals(members) + "}, " + str(weight) + ")"

    if threshold:
        witness = next(row for row in rows if row[1] == threshold)
        lower = ("exact reset_length_bound machine valid (r := " + row_source(witness)
                 + ") (by decide) hw")
    else:
        lower = "exact Nat.zero_le _"

    return f"""import ResetCertificate
open ResetCertificate
namespace GeneratedReset

def buttons : Vector (Vector (Fin {states}) {states}) {len(buttons)} := #v[{columns}]
def machine : DFA (Fin {len(buttons)}) (Fin {states}) where
  step q a := buttons[a][q]
  start := 0
  accept := ∅

def rows : List (Row (Fin {states})) := [{", ".join(map(row_source, rows))}]
theorem valid : Valid machine rows := by
  unfold Valid
  decide

theorem exact_threshold :
    (∃ w, machine.IsSynchronizingWord w ∧ w.length = {threshold}) ∧
    (∀ w, machine.IsSynchronizingWord w → {threshold} ≤ w.length) := by
  constructor
  · refine ⟨[{numerals(word)}], ⟨{target}, ?_⟩, rfl⟩
    decide
  · intro w hw
    {lower}
end GeneratedReset
#print axioms GeneratedReset.exact_threshold
"""


if __name__ == "__main__":
    try:
        states, buttons = read_machine(json.load(sys.stdin))
        print(lean_source(states, buttons, *certificate(states, buttons)), end="")
    except ValueError as exc:
        sys.exit(str(exc))
