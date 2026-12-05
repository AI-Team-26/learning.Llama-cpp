#!/usr/bin/env bash
# Unit tests for check_load_model_fail() in server_common.sh

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/../.." || exit 1
source scripts/debug.sh >/dev/null 2>&1
source scripts/common.sh >/dev/null 2>&1
source scripts/server_common.sh >/dev/null 2>&1

fail=0

# Case 1: unknown model architecture error (Bug 26)
log1=$(mktemp)
cat > "$log1" <<'LOG'
0.03.226.185 E llama_model_load: error loading model: unknown model architecture: 'gigachat4'
LOG
out=$(check_load_model_fail "$log1")
expected="error loading model: unknown model architecture: 'gigachat4'"
if [[ "$out" == "$expected" ]]; then echo "PASS case1"; else echo "FAIL case1: got [$out] want [$expected]"; fail=1; fi

# Case 2: MTP warning message
log2=$(mktemp)
cat > "$log2" <<'LOG'
0.00.005.678 W llama_init_from_model: context type MTP requested but model doesn't contain MTP layers
LOG
out=$(check_load_model_fail "$log2")
expected="context type MTP requested but model doesn't contain MTP layers"
if [[ "$out" == "$expected" ]]; then echo "PASS case2"; else echo "FAIL case2: got [$out] want [$expected]"; fail=1; fi

# Case 3: server-exit line (requires exact spacing as seen in real logs)
log3=$(mktemp)
cat > "$log3" <<'LOG'
0.00.010.999 E srv  llama_server: exiting due to model loading error
LOG
out=$(check_load_model_fail "$log3")
expected="llama_server: exiting due to model loading error"
if [[ "$out" == "$expected" ]]; then echo "PASS case3"; else echo "FAIL case3: got [$out] want [$expected]"; fail=1; fi

# Case 4: healthy log -> no output
log4=$(mktemp)
cat > "$log4" <<'LOG'
srv    llama_server: loading model
srv    llama_server: model loaded
listening on http://127.0.0.1:8001
LOG
out=$(check_load_model_fail "$log4")
if [[ -z "$out" ]]; then echo "PASS case4"; else echo "FAIL case4: unexpected [$out]"; fail=1; fi

# Case 5: missing file -> no output, no crash
out=$(check_load_model_fail "/nonexistent/log/file.log")
if [[ -z "$out" ]]; then echo "PASS case5"; else echo "FAIL case5: unexpected [$out]"; fail=1; fi

rm -f "$log1" "$log2" "$log3" "$log4"
exit $fail
