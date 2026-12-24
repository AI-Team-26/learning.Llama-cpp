#!/usr/bin/env bash
# Offline tests for check_structured_answer, the structured-output validator used by
# print_structured_call. Fixture answers are fed straight into the validator, so no
# llama-server or model download is needed.
set -u

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1 # run from scripts/, where the sourced files live

export LLAMACPP="${LLAMACPP:-/nonexistent}" # common.sh requires this variable; its value is unused here

if ! command -v jq >/dev/null 2>&1; then
    echo "SKIP: jq is required"
    exit 0
fi

# shellcheck source=/dev/null # resolved at runtime from this folder (scripts/)
source test_models_common.sh

failures=0

check() {
    local name="$1" expected_rc="$2" expected_fragment="${3:-}" answer="$4"
    local out rc=0
    out=$(check_structured_answer "$answer"); rc=$?
    if [[ "$rc" != "$expected_rc" ]] || { [[ -n "$expected_fragment" ]] && [[ "$out" != *"$expected_fragment"* ]]; }; then
        printf 'FAIL %s (rc=%s, output=%q)\n' "$name" "$rc" "$out" >&2
        failures=$((failures + 1))
    else
        printf 'ok   %s\n' "$name"
    fi
}

check "valid answer"                   0 "" '{"status":"ok","items":["apple","banana"]}'
check "empty answer"                   1 "empty" ''
check "prose around JSON"              1 "not a JSON object" 'Sure! Here you go: {"status":"ok"}'
check "JSON array instead of object"   1 "not a JSON object" '[{"status":"ok"}]'
check "status not a string"            1 "status" '{"status":42,"items":["a"]}'
check "items not an array"             1 "items" '{"status":"ok","items":"a"}'
check "item not a string"              1 "entry" '{"status":"ok","items":[1,2]}'
check "extra key"                      1 "unexpected keys" '{"status":"ok","items":[],"extra":true}'
check "missing status key"             1 "keys" '{"items":["a"]}'

if (( failures > 0 )); then
    printf '%d test(s) failed\n' "$failures" >&2
    exit 1
fi
echo "All structured-output validator tests passed."
