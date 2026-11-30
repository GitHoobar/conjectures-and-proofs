#!/usr/bin/env bash
set -eu
if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: bash verify.sh /path/to/prepared/formal-conjectures [merged-statement.lean]" >&2
  exit 2
fi
src=$(cd "$(dirname "$0")" && pwd)
envdir=$(cd "$1" && pwd)
pin=9097e2f90e66d2f6244209cb1c07f7120d17ec53
test "$(git -C "$envdir" rev-parse HEAD)" = "$pin"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/OMAStatements"
module=OMAStatements/S_oeis_a133832
revision=c283d066ac86c9720ff1cc50d475b4d6d33a4c3f
if [[ $# == 2 ]]; then
  cp "$2" "$work/$module.lean"
else
  curl -fsSL "https://raw.githubusercontent.com/lefttosolve2/open-math-agents/$revision/statements/oeis-a133832.lean" -o "$work/$module.lean"
fi
test "$(git hash-object "$work/$module.lean")" = 6ef673f6f39e42d58f1d30ba9610cd2307df80dc
names=(Noe.disproof_of_cover Noe.unbounded_of_conjecture Noe.escape NoeOddCertificates.three_witnesses NoeOddCertificates.test_trace Noe.transform_root Noe.example_modulus Noe.example_root Noe.Inverse.prime_of_squares Noe.Inverse.candidate_358 Noe.Inverse.candidate_478 Noe.Inverse.aligned_358 Noe.Inverse.aligned_478)
{
  echo 'import Certificate'
  echo 'import OddCover'
  echo 'import Trace'
  echo 'import PeriodObstruction'
  echo 'import TransformPrimes'
  echo 'import InverseCandidates'
  for name in "${names[@]}"; do echo "#print axioms $name"; done
} > "$work/Audit.lean"
cd "$envdir"
lake env bash -eu -c '
  work=$1
  module=$2
  src=$3
  export LEAN_PATH="$work:$LEAN_PATH"
  lean --root="$work" -o "$work/$module.olean" "$work/$module.lean"
  for name in Certificate OddCover Trace PeriodObstruction TransformPrimes InverseCandidates; do
    cp "$src/$name.lean" "$work/$name.lean"
    lean --root="$work" -o "$work/$name.olean" "$work/$name.lean"
  done
  lean --root="$work" "$work/Audit.lean" > "$work/axioms.txt"
' _ "$work" "$module" "$src"
python3 - "$work/axioms.txt" "${names[@]}" <<'PYTHON'
import pathlib, re, sys
log = pathlib.Path(sys.argv[1]).read_text()
for name in sys.argv[2:]:
    match = re.search(r"'" + re.escape(name) + r"' (?:depends on axioms: \[(.*?)\]|does not depend on any axioms)", log, re.S)
    if not match:
        raise SystemExit(f"No axiom report for {name}")
    used = {x.strip() for x in (match.group(1) or "").split(",") if x.strip()}
    if used - {"propext", "Classical.choice", "Quot.sound"}:
        raise SystemExit(f"Unexpected axiom in {name}: {used}")
    print(f"Verified {name}")
PYTHON
