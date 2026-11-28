#!/usr/bin/env bash
# Regression test: llamacpp_run() must not leave background processes behind.
# A leftover "tail -f" keeps the Git Bash terminal open and unresponsive after
# the script ends. Covers the slow-speed abort and a normal completion.

set -u
repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
export LLAMACPP=/tmp

work=$(mktemp -d)
mkdir -p "$work/logs"
trap 'pkill -f "$work/server.log" 2>/dev/null; rm -rf "$work"' EXIT
cd "$work" || exit 1

# scripts on PATH so the relative "source common.sh" lines resolve
export PATH="$repo_root/scripts:$PATH"
# shellcheck source=/dev/null
source "$repo_root/scripts/test_models_common.sh" >/dev/null 2>&1
set +e +o pipefail

SERVER_LOG="$work/server.log"
: > "$SERVER_LOG"
fail=0

# stubs: no real server, no GPU
# shellcheck disable=SC2317,SC2329  # called indirectly by llamacpp_run
get_readable_VRAM_usage() { printf '1.0/16.0'; }

# run llamacpp_run in the background and wait up to 20 s for it to finish
run_and_wait() {
    llamacpp_run "test prompt" > out.txt 2> err.txt &
    run_pid=$!
    local _
    for _ in $(seq 1 40); do
        kill -0 "$run_pid" 2>/dev/null || break
        # keep feeding a slow timing line; the monitor only sees new lines
        [[ "${1:-}" == "slow" ]] && printf '0.00.001.000 I slot print_timing: id 0 | task 0 | tg_3s = 3.52 t/s\n' >> "$SERVER_LOG"
        sleep 0.5
    done
    if kill -0 "$run_pid" 2>/dev/null; then
        kill "$run_pid" 2>/dev/null
        return 1
    fi
    wait "$run_pid"
}

check_no_tail() {
    if pgrep -f "tail -n 0 -f.*$SERVER_LOG" > /dev/null; then
        echo "FAIL $1: orphan tail still running"
        fail=1
    else
        echo "PASS $1: no orphan tail"
    fi
}

# Case 1: slow speed aborts the run and reports the error
# shellcheck disable=SC2317,SC2329  # called indirectly by llamacpp_run
curl() { exec sleep 30; }
if run_and_wait slow; then
    echo "FAIL abort: expected non-zero exit"
    fail=1
elif grep -q "error=Aborted_Low_Speed_Detected" out.txt; then
    echo "PASS abort: error reported"
else
    echo "FAIL abort: error not reported, output: $(cat out.txt)"
    fail=1
fi
check_no_tail abort

# Case 2: normal completion parses the canned stream
: > "$SERVER_LOG"
# shellcheck disable=SC2317,SC2329  # called indirectly by llamacpp_run
curl() {
    printf 'data: {"choices":[{"delta":{"content":"hi"}}],"created":100}\n'
    printf 'data: {"choices":[],"created":110,"usage":{"completion_tokens":10},"timings":{"predicted_ms":1000,"predicted_per_second":10}}\n'
    printf 'data: [DONE]\n'
}
if run_and_wait && grep -q "eval_count=10" out.txt; then
    echo "PASS normal: values returned"
else
    echo "FAIL normal: output: $(cat out.txt)"
    fail=1
fi
check_no_tail normal

exit $fail
