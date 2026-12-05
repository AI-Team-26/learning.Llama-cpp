#!/usr/bin/env bash
# Tests that start_server() builds the expected llama-server arguments, for the
# test path (server_common.sh) and the prod path (start_server_prod.sh, yq stubbed).
# A fake llama-server.exe captures the argument list instead of starting a server.
set -u
cd "$(dirname "$0")/.." || exit 1 # scripts dir, so the relative sources work
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export LLAMACPP="$tmp/bin"
mkdir -p "$tmp/bin" "$tmp/gguf"; touch "$tmp/gguf/test-model.gguf"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@" > "$CAPTURE_FILE"\n' > "$tmp/bin/llama-server.exe"
chmod +x "$tmp/bin/llama-server.exe"
source common.sh; source server_common.sh
# Replace the Windows-only / network helpers with no-ops.
stubs() { GGUF_FOLDER="$tmp/gguf"; SERVER_LOG="$tmp/server.log"; stop_server() { :; }; wait_for_server_ready() { return 0; }; }
stubs
fail=0
capture_args() {
    export CAPTURE_FILE="$tmp/args.txt"; rm -f "$CAPTURE_FILE"
    "$@" || return 1
    for i in $(seq 1 50); do [[ -s "$CAPTURE_FILE" ]] && return 0; sleep 0.1; done
    echo "FAIL: server stub did not capture args" >&2; fail=1; return 1
}
# expect <desc> <flag> <value>: value must directly follow flag.
expect() {
    if awk -v f="$2" -v v="$3" 'prev==f && $0==v {ok=1} {prev=$0} END{exit !ok}' "$tmp/args.txt"; then
        echo "PASS $1"; else echo "FAIL $1: expected $2 $3" >&2; fail=1; fi
}
flag() { if grep -Fxq -- "$2" "$tmp/args.txt"; then echo "PASS $1"; else echo "FAIL $1: missing $2" >&2; fail=1; fi; }
no_flag() { if grep -Fxq -- "$2" "$tmp/args.txt"; then echo "FAIL $1: unexpected $2" >&2; fail=1; else echo "PASS $1"; fi; }

### Test path: unified start_server with draft-mtp, jinja off
capture_args start_server test-model.gguf 16 99 0 q8_0/q4_0 draft-mtp none 1/3 "" "" 1024 512 none
expect "model path" --model "$tmp/gguf/test-model.gguf"
expect "context" --ctx-size 16384
expect "cache v draft" --cache-type-v-draft q4_0
expect "spec type" --spec-type draft-mtp
expect "draft n min" --spec-draft-n-min 1
expect "draft n max" --spec-draft-n-max 3
expect "cache reuse default" --cache-reuse 0
no_flag "jinja off" --jinja
no_flag "no alias by default" --alias

### Bug 19: the model parameter is validated, not the global $model
if start_server "" 16 99 0 q8_0 none none 0/0 "" 0 1024 512 >/dev/null 2>&1; then
    echo "FAIL empty model parameter accepted" >&2; fail=1
else echo "PASS empty model parameter rejected"; fi

### Optional alias and cache_reuse parameters
capture_args start_server test-model.gguf 16 99 0 q8_0 none none 0/0 "" 0 1024 512 none my-alias 64
expect "alias" --alias my-alias
expect "cache reuse" --cache-reuse 64
no_flag "spec none adds no spec-type" --spec-type

### Prod path: YAML keys map to the unified launcher
source start_server_prod.sh
stubs
yq() {
    local expr="${@: -2:1}"
    case "$expr" in
        *"keys | .[]"*) printf '%s\n' file ctx_k gpu_layers cpu_moe quant batch ubatch spec_type spec_draft_n_min spec_draft_n_max jinja ;;
        *"].file") echo "test-model.gguf" ;;
        *"].ctx_k") echo 16 ;;
        *"].gpu_layers") echo 99 ;;
        *"].cpu_moe") echo 0 ;;
        *"].quant") echo "q8_0/q4_0" ;;
        *"].batch") echo 1024 ;;
        *"].ubatch") echo 512 ;;
        *"].spec_type") echo "draft-mtp" ;;
        *"].spec_draft_n_min") echo 1 ;;
        *"].spec_draft_n_max") echo 3 ;;
        *"].jinja") echo 1 ;;
        *) return 0 ;;
    esac
}
capture_args start_server TestModel
expect "prod delegates model" --model "$tmp/gguf/test-model.gguf"
expect "prod alias from model id" --alias TestModel
expect "prod cache reuse 64" --cache-reuse 64
expect "prod draft n min" --spec-draft-n-min 1
expect "prod draft n max" --spec-draft-n-max 3
flag "prod jinja" --jinja
exit $fail
