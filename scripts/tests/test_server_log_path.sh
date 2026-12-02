#!/usr/bin/env bash
# Checks that SERVER_LOG points inside scripts/logs with an absolute path,
# even when common.sh is sourced from a different working directory.

set -u
export LLAMACPP=/tmp
repo_dir="$(cd "$(dirname "$0")/../.." && pwd)"

fail=0
work_dir=$(mktemp -d)
cd "$work_dir" || exit 1
source "$repo_dir/scripts/debug.sh" >/dev/null 2>&1
source "$repo_dir/scripts/common.sh" >/dev/null 2>&1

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
