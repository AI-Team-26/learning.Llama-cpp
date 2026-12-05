#!/usr/bin/env bash
# Regression tests for Bug 30: a failed llama-server start must not close the
# user's shell. Checks that:
#   1. sourcing test_models_common.sh does not turn errexit on in the caller
#   2. sourcing common.sh turns errexit off in an interactive shell
#   3. wait_for_server_ready returning 1 does not kill an interactive shell
#      that had errexit enabled (e.g. from .bashrc)

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/../.." || exit 1

fail=0

# Case 1: sourcing the library must not enable errexit in the caller
if bash -c 'source scripts/test_models_common.sh >/dev/null 2>&1; [[ $- != *e* ]]'; then
    echo "PASS case1"
else
    echo "FAIL case1: sourcing test_models_common.sh enabled errexit in the caller"
    fail=1
fi

# Case 2: interactive shell with errexit survives a failing command after common.sh
out=$(printf '%s\n' \
    'set -e' \
    'source scripts/common.sh' \
    'false' \
    'echo SURVIVED' \
    'exit 0' \
    | bash --norc -i 2>/dev/null)
if [[ "$out" == *SURVIVED* ]]; then
    echo "PASS case2"
else
    echo "FAIL case2: interactive shell died on a failing command"
    fail=1
fi

# Case 3: a failed server wait returns 1 but the interactive shell stays alive
out=$(cd scripts && printf '%s\n' \
    'set -e' \
    'source server_common.sh' \
    'is_server_healthy() { return 1; }' \
    'check_startup_error() { return 0; }' \
    'SERVER_START_TIMEOUT_S=1' \
    'SERVER_START_POLL_INTERVAL_S=1' \
    'wait_for_server_ready >/dev/null 2>&1' \
    'echo "SURVIVED rc=$?"' \
    'exit 0' \
    | bash --norc -i 2>/dev/null)
if [[ "$out" == *"SURVIVED rc=1"* ]]; then
    echo "PASS case3"
else
    echo "FAIL case3: interactive shell died when wait_for_server_ready failed (got [$out])"
    fail=1
fi

exit $fail
