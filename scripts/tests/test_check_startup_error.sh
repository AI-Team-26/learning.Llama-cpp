#!/usr/bin/env bash
# Unit tests for check_startup_error() in server_common.sh
# Contract: prints the first fatal startup-error line from $SERVER_LOG and
# returns 0 when one is found; prints nothing and returns 1 otherwise.

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/../.." || exit 1
source scripts/debug.sh >/dev/null 2>&1
source scripts/common.sh >/dev/null 2>&1
source scripts/server_common.sh >/dev/null 2>&1

fail=0
logs=()

# Write the given lines to a fresh temp log and point SERVER_LOG at it.
make_log() {
    local f; f=$(mktemp)
    logs+=("$f")
    printf '%s\n' "$@" > "$f"
    SERVER_LOG="$f"
}

check() {
    local name="$1" want_rc="$2" out="$3" got_rc="$4" expect_sub="${5:-}"
    if [[ "$got_rc" != "$want_rc" ]]; then
        echo "FAIL $name: rc=$got_rc want=$want_rc"; fail=1; return
    fi
    if [[ -n "$expect_sub" && "$out" != *"$expect_sub"* ]]; then
        echo "FAIL $name: output [$out] missing [$expect_sub]"; fail=1; return
    fi
    echo "PASS $name"
}

# Case 1: Bug 29 — raw invalid-argument line, printed verbatim
# shellcheck disable=SC2016  # the literal bug-29 text is intentional here
make_log 'error: invalid argument: --chat-template-kwargs{"reasoning-effort":"$"$QWEN-REASONING-EFFORT""}'
out=$(check_startup_error); check case1 0 "$out" $? 'invalid argument'

# Case 2: timestamped "while handling argument" line, prefix stripped
make_log '0.00.005.678 E error while handling argument "--spec-type": unknown speculative type: draft-mtp.ngram-simple'
out=$(check_startup_error); check case2 0 "$out" $? 'error while handling argument "--spec-type"'

# Case 3: flag missing its value
make_log 'expected value for argument'
out=$(check_startup_error); check case3 0 "$out" $? 'expected value for argument'

# Case 4: E-level model-load failure (unknown architecture), timestamp+level stripped
make_log '0.00.005.678 E llama_model_load: error loading model: unknown model architecture: gigachat4'
out=$(check_startup_error); check case4 0 "$out" $? 'unknown model architecture'

# Case 5: MTP mismatch warning
make_log "0.00.002.345 W llama_init_from_model: context type MTP requested but model doesn't contain MTP layers"
out=$(check_startup_error); check case5 0 "$out" $? 'MTP requested but model'

# Case 6: healthy log -> no match
make_log \
    'srv    llama_server: loading model' \
    'warn: CUDA_VISIBLE_DEVICES environment variable is set, but will be overwritten by command line argument --device' \
    "0.00.001.234 W srv    llama_server: DEPRECATED: argument '--spec-type' specified multiple times, use comma-separated values instead (only last value will be used)" \
    'listening on http://127.0.0.1:8001/health'
out=$(check_startup_error); check case6 1 "$out" $? ''

# Case 7: missing file -> no crash, no match
SERVER_LOG="/nonexistent/log/file.log"
out=$(check_startup_error); check case7 1 "$out" $? ''

rm -f "${logs[@]}"
exit $fail
