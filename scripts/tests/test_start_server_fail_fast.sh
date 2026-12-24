#!/usr/bin/env bash
# End-to-end test for Bug 29: when llama-server exits immediately on an invalid
# argument, the startup wait must fail fast instead of burning the whole timeout.
# Covers both detection paths: the known-PID check and the no-PID log fallback.

set -u
export LLAMACPP=/tmp
cd "$(dirname "$0")/../.." || exit 1
source scripts/debug.sh >/dev/null 2>&1
source scripts/common.sh >/dev/null 2>&1
source scripts/server_common.sh >/dev/null 2>&1

# Windows-only helpers are not present here; stub them so stop_server stays quiet.
tasklist() { :; }
taskkill() { :; }

fail=0
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/gguf" "$work/bins" "$work/logs"
touch "$work/gguf/dummy.gguf"
cat > "$work/bins/llama-server.exe" <<'EXE'
#!/usr/bin/env bash
echo 'error: invalid argument: --chat-template-kwargs{"reasoning-effort":"$"$QWEN-REASONING-EFFORT""}' >&2
exit 1
EXE
chmod +x "$work/bins/llama-server.exe"

GGUF_FOLDER="$work/gguf"
LLAMA_BINS_FOLDER="$work/bins"
SERVER_LOG="$work/logs/llama_server.log"
SERVER_START_TIMEOUT_S=6
SERVER_START_POLL_INTERVAL_S=1

# Case A: known PID — start_server_unified launches the dying server and waits.
t0=$SECONDS
outA=$(start_server_unified dummy.gguf 8000 99 auto q4_0 none "" "0/0" "" "" 512 512 "" alias 64 2>&1) && rcA=0 || rcA=$?
elapsedA=$((SECONDS - t0))
if [[ $rcA -eq 0 ]]; then echo "FAIL caseA: expected non-zero rc"; fail=1
elif [[ $elapsedA -ge 5 ]]; then echo "FAIL caseA: waited ${elapsedA}s (should fail fast)"; fail=1
elif [[ "$outA" != *"llama-server exited"* || "$outA" != *"error=Failed to start model"* ]]; then
    echo "FAIL caseA: missing diagnostics in output:"; printf '%s\n' "$outA"; fail=1
else echo "PASS caseA (failed in ${elapsedA}s)"
fi

# Case B: no PID known — launch manually, drop SERVER_PID, then wait on the log.
"$LLAMA_BINS_FOLDER/llama-server.exe" --dummy > "$SERVER_LOG" 2>&1 &
SERVER_PID=$!
disown "$SERVER_PID" 2>/dev/null || true
sleep 0.3            # let the fake server write its error line and exit
SERVER_PID=""

t0=$SECONDS
outB=$(wait_for_server_ready 2>&1) && rcB=0 || rcB=$?
elapsedB=$((SECONDS - t0))
if [[ $rcB -eq 0 ]]; then echo "FAIL caseB: expected non-zero rc"; fail=1
elif [[ $elapsedB -ge 4 ]]; then echo "FAIL caseB: waited ${elapsedB}s (should fail fast)"; fail=1
elif [[ "$outB" != *"startup error:"* || "$outB" != *"invalid argument"* || "$outB" != *"error=Failed to start model"* ]]; then
    echo "FAIL caseB: missing diagnostics in output:"; printf '%s\n' "$outB"; fail=1
else echo "PASS caseB (failed in ${elapsedB}s)"
fi

exit $fail
