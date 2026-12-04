#!/usr/bin/env bash
# Unit tests for add_ple_arg() in server_common.sh

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/../.." || exit 1
source scripts/debug.sh >/dev/null 2>&1
source scripts/common.sh >/dev/null 2>&1
source scripts/server_common.sh >/dev/null 2>&1

fail=0
gguf_dir=$(mktemp -d)
outside_dir=$(mktemp -d)
# shellcheck disable=SC2034  # read by add_ple_arg() from the sourced server_common.sh
GGUF_FOLDER="$gguf_dir"
touch "$gguf_dir/model-engrams.gguf"
touch "$outside_dir/elsewhere.gguf"

check() {
    local label="$1"
    shift
    if "$@"; then
        echo "PASS $label"
    else
        echo "FAIL $label"
        fail=1
    fi
}

# Case 1: file name inside GGUF_FOLDER -> "--ple <folder>/<file>"
args=()
add_ple_arg args "model-engrams.gguf" 2>/dev/null
check case1_ple_from_gguf_folder \
    test "${args[*]}" = "--ple $gguf_dir/model-engrams.gguf"

# Case 2: path that exists as given is used unchanged
args=()
add_ple_arg args "$outside_dir/elsewhere.gguf" 2>/dev/null
check case2_ple_full_path \
    test "${args[*]}" = "--ple $outside_dir/elsewhere.gguf"

# Case 3: "none" adds nothing
args=()
add_ple_arg args "none" 2>/dev/null
check case3_none_is_ignored \
    test "${#args[@]}" -eq 0

# Case 4: empty value adds nothing
args=()
add_ple_arg args "" 2>/dev/null
check case4_empty_is_ignored \
    test "${#args[@]}" -eq 0

# Case 5: missing file fails and adds nothing
args=()
add_ple_arg args "missing.gguf" 2>/dev/null
rc=$?
check case5_missing_file_fails \
    test "$rc" -eq 1 -a "${#args[@]}" -eq 0

rm -rf "$gguf_dir" "$outside_dir"
exit $fail