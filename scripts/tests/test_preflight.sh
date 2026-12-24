#!/usr/bin/env bash
# Test the pre-flight context check and the /props context read.
# A stub curl answers like llama-server, so no server is needed.

set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

stub_dir=$(mktemp -d)
trap 'rm -rf "$stub_dir"' EXIT

# Stub curl: /props returns STUB_N_CTX, /tokenize returns one token per word.
cat > "$stub_dir/curl" <<'STUB'
#!/usr/bin/env bash
url=""
body=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        -d) body="$2"; shift 2 ;;
        -H|-m) shift 2 ;;
        -*) shift ;;
        *) url="$1"; shift ;;
    esac
done

case "$url" in
    */props)
        value="${STUB_N_CTX:-8192}"
        [[ "$value" =~ ^[0-9]+$ ]] || value=null
        printf '{"default_generation_settings":{"n_ctx":%s}}\n' "$value"
        ;;
    */tokenize)
        [[ -n "${STUB_TOKENIZE_FAIL:-}" ]] && exit 22
        words=$(jq -r '.content' <<< "$body" | wc -w)
        jq -n --argjson n "$words" '{tokens: [range(0; $n)]}'
        ;;
    *) exit 7 ;;
esac
STUB
chmod +x "$stub_dir/curl"

export PATH="$stub_dir:$PATH"
export LLAMACPP="$stub_dir"
export GGUF_FOLDER="$stub_dir"

# shellcheck disable=SC1091  # paths are relative to the scripts folder
source server_common.sh
# shellcheck disable=SC1091
source test_models_common.sh

fails=0
check() {
    local label="$1" expected="$2" actual="$3"
    if [[ "$expected" == "$actual" ]]; then
        echo "ok: $label"
    else
        echo "FAIL: $label (expected '$expected', got '$actual')"
        fails=$((fails + 1))
    fi
}

payload='{"messages":[{"role":"user","content":"one two three"}],"max_tokens":2048,"tools":[{"type":"function"}]}'

# n_ctx read from /props
check "get_server_n_ctx" "8192" "$(STUB_N_CTX=8192 get_server_n_ctx)"
check "get_server_n_ctx fails without a number" "1" "$(STUB_N_CTX=abc get_server_n_ctx > /dev/null; echo $?)"

# token count from /tokenize
check "count_tokens" "3" "$(count_tokens "one two three")"
check "count_tokens fails when /tokenize fails" "1" "$(STUB_TOKENIZE_FAIL=1 count_tokens "x" > /dev/null; echo $?)"

# 3 prompt + 1 tools + 2048 max_tokens = 2052 tokens
out=$(STUB_N_CTX=8192 preflight_prompt_check "$payload"); rc=$?
check "fits in a big context" "0" "$rc"
check "fits in a big context prints nothing" "" "$out"

out=$(STUB_N_CTX=2052 preflight_prompt_check "$payload"); rc=$?
check "fits exactly" "0" "$rc"

out=$(STUB_N_CTX=2051 preflight_prompt_check "$payload" 2>/dev/null); rc=$?
check "too small fails" "1" "$rc"
check "too small reports the error" "error=Prompt_does_not_fit_in_context" "$out"

if (( fails > 0 )); then
    echo "❌ $fails test(s) failed"
    exit 1
fi
echo "✔️ all pre-flight context check tests passed"
