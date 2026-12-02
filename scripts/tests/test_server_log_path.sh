#!/usr/bin/env bash
# Checks that SERVER_LOG points inside scripts/logs with an absolute path,
# and that the source chain works, even when the scripts are sourced
# from a different working directory.

set -u
export LLAMACPP=/tmp
repo_dir="$(cd "$(dirname "$0")/../.." && pwd)"

fail=0
work_dir=$(mktemp -d)
cd "$work_dir" || exit 1
if source "$repo_dir/scripts/server_common.sh" && declare -F debug_function >/dev/null; then
    echo "PASS source chain works from a foreign CWD"
else
    echo "FAIL source chain broken from a foreign CWD"
    fail=1
fi

expected="$repo_dir/scripts/logs/llama_server.log"
if [[ "$SERVER_LOG" == "$expected" ]]; then
    echo "PASS SERVER_LOG is absolute under scripts/logs"
else
    echo "FAIL SERVER_LOG=[$SERVER_LOG] want [$expected]"
    fail=1
fi

if [[ -d "$repo_dir/scripts/logs" ]]; then
    echo "PASS log folder exists"
else
    echo "FAIL log folder missing: $repo_dir/scripts/logs"
    fail=1
fi

cd "$repo_dir" || exit 1
rm -rf "$work_dir"
exit "$fail"
