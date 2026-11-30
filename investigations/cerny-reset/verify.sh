#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo 'Usage: bash verify.sh /path/to/prepared/formal-conjectures [machine.json]' >&2
  exit 2
fi
src=$(cd "$(dirname "$0")" && pwd)
checkout=$(cd "$1" && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp "$src/ResetCertificate.lean" "$src/ShiftRegister.lean" "$work/"
if [[ $# == 2 ]]; then
  python3 "$src/certify_reset.py" < "$2" > "$work/Generated.lean"
else
  python3 "$src/certify_reset.py" > "$work/Generated.lean" <<'JSON'
{"states":4,"buttons":[[1,2,3,0],[0,1,2,0]]}
JSON
fi
cd "$checkout"
lake env bash -eu -c '
  work=$1
  export LEAN_PATH="$work:$LEAN_PATH"
  lean --root="$work" -o "$work/ResetCertificate.olean" "$work/ResetCertificate.lean"
  lean --root="$work" "$work/ShiftRegister.lean"
  lean --root="$work" "$work/Generated.lean"
' _ "$work" | tee "$work/check.log"
python3 - "$work/check.log" <<'PY'
import pathlib
import re
import sys

text = pathlib.Path(sys.argv[1]).read_text()
expected = {
    "ResetCertificate." + s for s in (
        "reset_length_bound", "row_count_bound", "certificate_iff", "Example.exact_threshold",
        "TwoPress.threshold_two", "TwoPress.minimum_rows", "TwoPress.table_size",
        "binary_upper", "ShiftRegister.threshold", "ShiftRegister.exponential_rows",
        "ShiftRegister.exact_minimum",
    )
} | {"GeneratedReset.exact_threshold"}
for theorem, axioms in re.findall(r"'([^']+)' (?:depends on axioms: \[([^\]]*)\]|does not depend on any axioms)", text):
    used = {a.strip() for a in axioms.split(",") if a.strip()}
    if used - {"propext", "Classical.choice", "Quot.sound"}:
        sys.exit(f"Unexpected axiom for {theorem}: {used}")
    expected.discard(theorem)
if expected:
    sys.exit(f"Missing axiom reports: {sorted(expected)}")
PY
