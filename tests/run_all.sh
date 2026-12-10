#!/usr/bin/env bash
# Execute every numbered scenario and save the complete output.
set -uo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")" || exit 1
shopt -s nullglob
scripts=([0-9][0-9]_*.sh)
if (( ${#scripts[@]} == 0 )); then
    echo "No numbered tests found." >&2
    exit 1
fi
: > results.txt || exit 1
failed=0
for script in "${scripts[@]}"; do
    {
        echo "============================================================"
        echo "RUNNING: $script"
        echo "============================================================"
        bash "$script"
    } 2>&1 | tee -a results.txt
    statuses=("${PIPESTATUS[@]}")
    if (( statuses[0] != 0 || statuses[1] != 0 )); then failed=1; fi
done
# Generate a summary of actual verification results.
awk '
function report() {
    if (config == "") return
    printf "%-38s %-33s %-12s %10s\n", config, property, result, elapsed
    count[result]++
    total++
}

BEGIN {
    printf "%-38s %-33s %-12s %10s\n",
        "CONFIGURATION", "PROPERTY", "RESULT", "TIME (s)"
}

/^=== .* \| .* ===$/ {
    report()
    line = $0
    sub(/^=== /, "", line)
    sub(/ ===$/, "", line)
    split(line, fields, " [|] ")
    config = fields[1]
    property = fields[2]
    result = "NO_RESULT"
    elapsed = "-"
}

/^SOLVER_RESULT=/ {
    result = $0
    sub(/^SOLVER_RESULT=/, "", result)
}

/^\[SOLVE\] Solving time:/ {
    elapsed = $4
}

END {
    report()
    printf "\nSAFE: %d | UNSAFE: %d | UNKNOWN: %d | ERROR: %d | NO_RESULT: %d | TOTAL: %d\n",
        count["SAFE"], count["UNSAFE"], count["UNKNOWN"],
        count["ERROR"], count["NO_RESULT"], total
}
' results.txt > summary.txt || failed=1

cat summary.txt

printf '\nFull output: %s/results.txt\nSummary: %s/summary.txt\n' "$PWD" "$PWD"

exit "$failed"