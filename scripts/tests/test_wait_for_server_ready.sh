#!/usr/bin/env bash
# Unit tests for the fail-fast PID check in wait_for_server_ready()
# (server_common.sh). is_server_healthy is stubbed, so no real server is needed.

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/../.." || exit 1
source scripts/debug.sh >/dev/null 2>&1
source scripts/common.sh >/dev/null 2>&1
source scripts/server_common.sh >/dev/null 2>&1

fail=0
SERVER_START_TIMEOUT_S=30
SERVER_START_POLL_INTERVAL_S=1
SERVER_LOG=$(mktemp)

check() { # name expected_status actual_status output_must_contain
    if [[ "$3" -eq "$2" && "$4" == *"$5"* ]]; then
        echo "PASS $1"
    else
        echo "FAIL $1: status=$3 want $2, output=[$4] want containing [$5]"
        fail=1
    fi
}

# Case 1: dead PID fails fast even though /health never answers and the
# timeout is 30 s. The log has no known fatal pattern, so only the PID
# check can catch this exit.
is_server_healthy() { return 1; }
echo "some unrecognised startup failure" > "$SERVER_LOG"
sleep 0.1 &
SERVER_PID=$!
wait "$SERVER_PID" 2>/dev/null
start_s=$SECONDS
out=$(wait_for_server_ready 2>/dev/null); status=$?
elapsed=$(( SECONDS - start_s ))
if (( elapsed > 5 )); then echo "FAIL case1: took ${elapsed}s, not fail-fast"; fail=1; fi
check case1 1 "$status" "$out" "error=Failed to start model"

# Case 2: alive PID + healthy server -> ready.
is_server_healthy() { return 0; }
sleep 30 &
SERVER_PID=$!
out=$(wait_for_server_ready 2>/dev/null); status=$?
kill "$SERVER_PID" 2>/dev/null; wait "$SERVER_PID" 2>/dev/null
check case2 0 "$status" "$out" ""

# Case 3: alive PID but never healthy -> waits for the timeout, not fail-fast.
is_server_healthy() { return 1; }
SERVER_START_TIMEOUT_S=2
sleep 30 &
SERVER_PID=$!
out=$(wait_for_server_ready 2>/dev/null); status=$?
kill "$SERVER_PID" 2>/dev/null; wait "$SERVER_PID" 2>/dev/null
check case3 1 "$status" "$out" "error=Failed to start model"

# Case 4: no PID known -> log-pattern fallback still fails fast.
SERVER_PID=""
printf 'error while handling argument "--spec-type": unknown speculative type: x\n' > "$SERVER_LOG"
out=$(wait_for_server_ready 2>/dev/null); status=$?
check case4 1 "$status" "$out" "error=Failed to start model"

rm -f "$SERVER_LOG"
exit $fail
