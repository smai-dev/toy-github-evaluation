#!/usr/bin/env bash
# Shared binary test driver. Paths are relative to the distribution.
TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
DIST_DIR=$(cd -- "$TEST_DIR/.." && pwd) || exit 1
BINARY="$DIST_DIR/github_cli.dist/toy-github"
CONFIG_DIR="$DIST_DIR/configurations"
TEST_TIMEOUT=${TEST_TIMEOUT:-600}
STRUCTURAL_TIMEOUT_MS=${STRUCTURAL_TIMEOUT_MS:-10000}

if [[ ! -x "$BINARY" ]]; then
    printf 'Missing executable: %s\n' "$BINARY" >&2
    exit 1
fi
if ! command -v timeout >/dev/null 2>&1; then
    echo 'GNU timeout is required.' >&2
    exit 1
fi

run_case() {
    local config=$1 property=$2 status
    shift 2
    local -a cmd=("$BINARY" "$CONFIG_DIR/$config.json" --property "$property" "$@")
    printf '\n=== %s | %s ===\n' "$config" "$property"
    printf 'COMMAND:'; printf ' %q' "${cmd[@]}"; printf '\n'
    timeout "$TEST_TIMEOUT" "${cmd[@]}"
    status=$?
    printf 'Exit status: %s\n' "$status"
    # Continue with the next property regardless of the verifier result.
    return 0
}
