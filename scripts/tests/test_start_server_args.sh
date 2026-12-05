#!/usr/bin/env bash
# Unit tests for the arg-building helpers in server_common.sh (Feature 8)

# shellcheck disable=SC2015  # test idiom: ok/bad always succeed, so "A && B || C" behaves like if-then-else

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/../.." || exit 1
source scripts/debug.sh >/dev/null 2>&1
source scripts/common.sh >/dev/null 2>&1
source scripts/server_common.sh >/dev/null 2>&1

fail=0

ok()   { echo "PASS $1"; }
bad()  { echo "FAIL $1"; fail=1; }

# No-op overrides so tests never touch tasklist/taskkill or poll a real server
stop_server()            { :; }
wait_for_server_ready()  { return "${STUB_WAIT_RC:-0}"; }

GGUF_FOLDER=$(mktemp -d)
SERVER_LOG=$(mktemp)
trap 'rm -rf "$GGUF_FOLDER" "$SERVER_LOG"' EXIT

touch "$GGUF_FOLDER/main.gguf" "$GGUF_FOLDER/draft.gguf"

# has_flag <array-name> <flag> [expected-value]
has_flag() {
    local name="$1" flag="$2" want="${3:-}"
    local -n arr="$name"
    local i=0
    while (( i < ${#arr[@]} )); do
        if [[ "${arr[i]}" == "$flag" ]]; then
            [[ -z "$want" || "${arr[i+1]:-}" == "$want" ]] && return 0
            return 1
        fi
        (( i++ ))
    done
    return 1
}

# --- extract_cache_types -----------------------------------------------------

out=$(extract_cache_types "q8_0/q4_0")
[[ "$out" == "q8_0 q4_0" ]] && ok "cache types split on /" || bad "cache types split: got [$out]"

out=$(extract_cache_types "q8_0")
[[ "$out" == "q8_0 q8_0" ]] && ok "cache types without / reuse main" || bad "cache types single: got [$out]"

# --- build_base_args ----------------------------------------------------------

args=()
build_base_args args
has_flag args --host 127.0.0.1 && ok "base: host" || bad "base: host missing"
has_flag args --port "$SERVER_PORT" && ok "base: port" || bad "base: port missing"
has_flag args --seed 1 && ok "base: seed unified to 1" || bad "base: seed missing"
has_flag args --samplers "penalties;dry;top_k;top_p;min_p;temperature" && ok "base: samplers order" || bad "base: samplers wrong"
has_flag args --log-verbosity 4 && ok "base: log verbosity" || bad "base: log verbosity missing"
has_flag args --reasoning-effort medium && ok "base: reasoning effort" || bad "base: reasoning effort missing"
has_flag args --ctx-checkpoints 4 && ok "base: ctx checkpoints" || bad "base: ctx checkpoints missing"

# --- apply_model_sampling ------------------------------------------------------

args=()
apply_model_sampling args "SomeModel.gguf"
has_flag args --temperature 0.3 && ok "sampling: general temperature" || bad "sampling: general temperature wrong"

args=()
apply_model_sampling args "Swift-something.gguf"
has_flag args --temperature 1 && ok "sampling: Swift temperature" || bad "sampling: Swift temperature wrong"

args=()
apply_model_sampling args "Liquid-LFM-x.gguf"
has_flag args --temperature 0.1 && ok "sampling: LFM temperature" || bad "sampling: LFM temperature wrong"

args=()
apply_model_sampling args "AnyModel.gguf"
has_flag args --chat-template-kwargs '{"reasoning_effort": "medium"}' \
    && ok "sampling: Qwen3.8 chat template kwargs" || bad "sampling: kwargs missing/wrong"

# --- apply_speculative_args ----------------------------------------------------

args=()
apply_speculative_args args "none" "0/0" "" "none"
(( ${#args[@]} == 0 )) && ok "spec: none adds nothing" || bad "spec: none added [${args[*]}]"

args=()
apply_speculative_args args "0" "0/0" "" "none"
(( ${#args[@]} == 0 )) && ok "spec: 0 treated as off" || bad "spec: 0 added [${args[*]}]"

args=()
rc=0
apply_speculative_args args "draft-mtp,ngram-simple" "1/3" "" "none" || rc=$?
if (( rc != 0 )); then bad "spec: valid call failed (rc=$rc)"
elif has_flag args --spec-type "draft-mtp,ngram-simple" \
    && has_flag args --spec-draft-n-min 1 && has_flag args --spec-draft-n-max 3 \
    && has_flag args --spec-ngram-simple-size-n 1 && has_flag args --spec-ngram-simple-size-m 3 \
    && has_flag args --spec-ngram-simple-min-hits 1; then
    ok "spec: mtp+ngram fallback to predict_token"
else
    bad "spec: mtp+ngram flags wrong [${args[*]}]"
fi

args=()
rc=0
apply_speculative_args args "ngram-simple" "whatever" "24/24/2" "none" || rc=$?
if (( rc != 0 )); then bad "spec: unused garbage predict_token must not fail (rc=$rc)"
elif has_flag args --spec-ngram-simple-size-n 24 && has_flag args --spec-ngram-simple-size-m 24 \
    && has_flag args --spec-ngram-simple-min-hits 2; then
    ok "spec: ngram_values parsed, predict_token ignored when set"
else
    bad "spec: ngram flags wrong [${args[*]}]"
fi

args=()
rc=0
apply_speculative_args args "draft-mtp" "abc" "" "none" || rc=$?
(( rc != 0 )) && ok "spec: malformed predict_token rejected" || bad "spec: malformed predict_token accepted"

args=()
rc=0
apply_speculative_args args "draft-dflash,ngram-simple" "1/4" "" "none" || rc=$?
(( rc != 0 )) && ok "spec: dflash without draft model rejected" || bad "spec: dflash without draft model accepted"

args=()
rc=0
apply_speculative_args args "draft-dflash,ngram-simple" "1/4" "" "draft.gguf" || rc=$?
if (( rc != 0 )); then bad "spec: dflash with existing draft failed (rc=$rc)"
elif has_flag args --spec-draft-model "$GGUF_FOLDER/draft.gguf"; then
    ok "spec: dflash resolves draft model path"
else
    bad "spec: dflash missing --spec-draft-model [${args[*]}]"
fi

# --- start_server interface ----------------------------------------------------

rc=0
start_server > /dev/null 2>&1 || rc=$?
(( rc == 1 )) && ok "start_server: empty call returns 1" || bad "start_server: empty call rc=$rc"

quant="q8_0/q4_0"
STUB_WAIT_RC=0
rc=0
start_server main.gguf 64 99 0 none none 0/0 0 2048 512 > /dev/null 2>&1 || rc=$?
(( rc == 0 )) && ok "start_server: positional interface works without global \$model" \
    || bad "start_server: valid call rc=$rc (global model was unset)"

exit $fail
