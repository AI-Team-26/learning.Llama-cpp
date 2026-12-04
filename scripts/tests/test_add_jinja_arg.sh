#!/usr/bin/env bash
# Unit tests for add_jinja_arg() and add_file_arg() in server_common.sh

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/.." || exit 1
# shellcheck source=../debug.sh
source debug.sh >/dev/null 2>&1
# shellcheck source=../common.sh
source common.sh >/dev/null 2>&1
# shellcheck source=../server_common.sh
source server_common.sh >/dev/null 2>&1

GGUF_FOLDER=$(mktemp -d)
touch "$GGUF_FOLDER/qwen3.8.jinja" "$GGUF_FOLDER/model.gguf"

fail=0

# run_jinja <value>: fills the global args array, returns the helper return code
run_jinja() {
    args=()
    add_jinja_arg args "$1" >/dev/null 2>&1
}

check() {
    local name="$1" expected="$2"
    local actual="${args[*]-}"
    if [[ "$actual" == "$expected" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: got [$actual] want [$expected]"
        fail=1
    fi
}

run_jinja ""
check "empty adds nothing" ""

run_jinja "0"
check "0 adds nothing" ""

run_jinja "1"
check "1 enables the engine" "--jinja"

run_jinja "qwen3.8.jinja"
check "file name resolves inside GGUF_FOLDER" "--jinja --chat-template-file $GGUF_FOLDER/qwen3.8.jinja"

run_jinja "$GGUF_FOLDER/qwen3.8.jinja"
check "path as given is kept" "--jinja --chat-template-file $GGUF_FOLDER/qwen3.8.jinja"

run_jinja "missing.jinja"
rc=$?
check "missing file adds nothing" ""
if [[ $rc -eq 1 ]]; then
    echo "PASS missing file returns 1"
else
    echo "FAIL missing file returns 1 (rc=$rc)"
    fail=1
fi

# add_file_arg still handles --ple the same way
args=()
add_file_arg args --ple "model.gguf" "PLE (extra GGUF shard)" >/dev/null 2>&1
check "--ple is resolved the same way" "--ple $GGUF_FOLDER/model.gguf"

rm -rf "$GGUF_FOLDER"
exit $fail