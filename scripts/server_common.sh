#!/usr/bin/env bash
source common.sh

#set -euo pipefail

## This is called by specific models, look at their specific .md file.

# Functions
# is_server_started: return 0/1
# start_server: used to start Lllama.cpp server
# stop_server: used to stop the Llama.cpp server instance
# extract_info_from_server_log: rertrieve information from the server log

# sampling config
PARALLEL=1
TEMPERATURE=0.3    # 0.3
TOP_K=20    #  20
TOP_P=0.85  # 0.85
MIN_P=0.02
DRAFT_P_MIN=0.4  # 0.20
REPEAT_PENALTY=1.10

## Swift model values
SWIFT_TEMPERATURE=1
SWIFT_TOP_K=20
SWIFT_TOP_P=0.95
SWIFT_MIN_P=0
SWIFT_DRAFT_P_MIN=0.0
SWIFT_REPEAT_PENALTY=1.0

## Swift model values
LIQUID_TEMPERATURE=0.1
LIQUID_TOP_K=50
LIQUID_TOP_P=0.85
LIQUID_MIN_P=0.02
LIQUID_DRAFT_P_MIN=0.2
LIQUID_REPEAT_PENALTY=1.05

QWEN38_REASONING_EFFORT=medium
REASONING_EFFORT=medium

is_server_started() {
    local PROCESS_NAME="llama-server"   # Define the exact name of the executable to look for
    # -a is required to treat it as text
    # shellcheck disable=SC2009  # keep the ps pipeline: pgrep -f would also match unrelated command lines
    if ps -ef | grep -av grep | grep -a "$PROCESS_NAME" > /dev/null; then
        return 0
    else
        return 1
    fi
}


server_info() {
    local command
    # shellcheck disable=SC2009  # same ps pipeline as is_server_started()
    command=$(ps -ef | grep -a llama-server | sed 's/ -/\n-/g' | sed 's/^.*\llama-b/"llama-b/')
    echo "$command"
}

get_current_model() {
    local command; command=$(server_info)
    if [[ -z "$command" ]]; then
        echo "model= alia="
        return
    fi
    local model_path; model_path=$(echo "$command" | grep -- '--model' | awk '{print $2}')
    local model_file; model_file=$(basename "$model_path")    
    local alias; alias=$(echo "$command" | grep -- '--alias' | awk '{print $2}')

    echo "model=$model_file alias=$alias"
}


# add_file_arg <args-array> <flag> <value> <label>
# Adds "<flag> <path>" for a file name inside $GGUF_FOLDER, or a path that exists as given.
# "none" or empty adds nothing. Returns 1 when the file cannot be found.
add_file_arg() {
    local -n out_args="$1"
    local flag="$2"
    local value="$3"
    local label="$4"

    [[ -z "$value" || "$value" == "none" ]] && return 0

    local path="$value"
    [[ -f "$path" ]] || path="$GGUF_FOLDER/$value"

    if [[ ! -f "$path" ]]; then
        echo -e "‼️ $label file '$value' not found" >&2
        return 1
    fi

    out_args+=("$flag" "$path")
    print_value "$label" "$value"
}


# add_jinja_arg <args-array> <jinja>
# The "jinja" model config value:
#   empty or "0" -> the template engine stays off, no argument is added
#   "1"         -> the template engine is enabled (--jinja)
#   anything else is a chat template file inside $GGUF_FOLDER, used by the engine
#                 (--chat-template-file); --jinja has to come first
add_jinja_arg() {
    # the name differs from add_file_arg's nameref on purpose: the same name would
    # make bash report a circular reference and drop the extra arguments
    local -n jinja_args="$1"
    local jinja="$2"

    case "$jinja" in
        ""|"0") return 0 ;;
        "1") jinja_args+=(--jinja); return 0 ;;
    esac

    # resolve first: a missing template file must not leave a half-built argument list
    local -a template_args=()
    add_file_arg template_args --chat-template-file "$jinja" "Chat template" || return 1
    # --jinja has to come before --chat-template-file, otherwise the file is rejected
    jinja_args+=(--jinja "${template_args[@]}")
}


# apply_model_sampling <args-array> <model_file>
# Adds the sampling flags tuned for the model family: Swift, Liquid (LFM), or general.
apply_model_sampling() {
    # nameref differs from the caller's array name to avoid a bash circular reference
    local -n sampling_args="$1"
    local model_file="$2"

    if [[ "$model_file" == *Swift* ]]; then
        debug "Apply SWIFT models values"
        sampling_args+=(--temperature "$SWIFT_TEMPERATURE")
        sampling_args+=(--top-k "$SWIFT_TOP_K")
        sampling_args+=(--top-p "$SWIFT_TOP_P")
        sampling_args+=(--min-p "$SWIFT_MIN_P")
        sampling_args+=(--spec-draft-p-min "$SWIFT_DRAFT_P_MIN")
        sampling_args+=(--repeat-penalty "$SWIFT_REPEAT_PENALTY")
    elif [[ "$model_file" == *LFM* ]]; then
        debug "Apply Liquid models values"
        sampling_args+=(--temperature "$LIQUID_TEMPERATURE")
        sampling_args+=(--top-k "$LIQUID_TOP_K")
        sampling_args+=(--top-p "$LIQUID_TOP_P")
        sampling_args+=(--min-p "$LIQUID_MIN_P")
        sampling_args+=(--spec-draft-p-min "$LIQUID_DRAFT_P_MIN")
        sampling_args+=(--repeat-penalty "$LIQUID_REPEAT_PENALTY")
    else
        debug "Apply general models values"
        sampling_args+=(--temperature "$TEMPERATURE")
        sampling_args+=(--top-k "$TOP_K")
        sampling_args+=(--top-p "$TOP_P")
        sampling_args+=(--min-p "$MIN_P")
        sampling_args+=(--spec-draft-p-min "$DRAFT_P_MIN")
        sampling_args+=(--repeat-penalty "$REPEAT_PENALTY")
    fi
}


# start_server_unified
#   model: the model name
#   ctx_k: context size (8 for 8k, 16 for 16k...) 
#   gpu_layers: max. number of layers to store in VRAM, either an exact number, 'auto', or 'all'
#   cpu_moe: expert layer to offload to the CPU, the lower the better (ignored for non-MOE models) 
#   quant: quantization of main model and draft model (optional) (examples: "q8_0", "q8_0/q4_0", "q4_0/q5_1") 
#   spec: Speculative draft. 0=off, 1=on   or use "dflash", "simple", "mtp"
#   draft_model: draft model
#   predict_token: number of token to predict, min/max (5/10)
#   ple: extra GGUF shard with the per-layer embeddings (optional, "none" = off)
#   jinja: 0/1 to (dis)able the jinja template engine, or a chat template file inside $GGUF_FOLDER
#   batch: batch and ubatch size
#   alias: optional model alias shown by the server (optional, $14)
#   cache_reuse: KV cache chunks reused across requests (optional, $15, default 0 for clean benchmarks)
# Test scripts call start_server; it just forwards to start_server_unified.
# The prod script defines its own start_server (a model menu) and calls
# start_server_unified directly.
start_server() { start_server_unified "$@"; }

start_server_unified() {
    debug_function "start_server_unified"

    local model_file="$1"
    #local pre=
    local ctx_k="${2:?Missing parameter 2 ctx_k}"
    local gpu_layers="${3:?missing paramter 3}"
    local cpu_moe="$4"
    local quant="$5"
    local spec="$6"
    local draft_model="$7"
    local predict_token="$8"
    local ngram_values="$9"
    local jinja="${10}"
    local batch="${11}"
    local ubatch="${12}"
    local ple="${13:-}"
    local alias="${14:-}"
    local cache_reuse="${15:-0}"

    # stop running server
    stop_server >&2

    if [ -z "$model_file" ]; then
        echo "‼️ start_server was called with empty model" >&2
        return 1
    fi

    if [ -z "$ctx_k" ]; then
        echo "‼️ start_server was called with empty ctx_k" >&2
        return 1
    fi

    if [ -z "$gpu_layers" ]; then
        echo "‼️ start_server was called with empty gpu_layers" >&2
        return 1
    fi

    if [ -z "$quant" ]; then
        echo "‼️ start_server was called with empty quant" >&2
        return 1
    fi

    if [ -z "$spec" ]; then
        echo "‼️ start_server was called with empty spec" >&2
        return 1
    fi

    echo >&2
    echo "=========================================================" >&2
    echo "START SERVER "
    echo "MODEL:   ${yellow}$model_file${reset}" >&2
    echo "CONTEXT: ${yellow}$ctx_k k${reset}" >&2
    echo "=========================================================" >&2
    
    local model_path="$GGUF_FOLDER/$model_file"

    if [ ! -f "$model_path" ]; then
        echo "‼️ File not found: \"$model_path\"" >&2
        return 1
    fi

    local context=$((ctx_k * 1024))

    # estrapolate Quantization parameters
    local cache_type_kv="${quant%%/*}"  # everyhing before the "/"
    local cache_type_draft_kv=$cache_type_kv  # same cache type as default
    [[ "$quant" == */* ]] && cache_type_draft_kv="${quant#*/}"

    #local cache_kv=$(set_cache_for_model "$model")
    local cache_type_k=$cache_type_kv
    local cache_type_v=$cache_type_kv
    local cache_type_draft_k=$cache_type_draft_kv
    local cache_type_draft_v=$cache_type_draft_kv

    # A good rule: batch-size = 2x your ubatch-size.
    if [[ "$ubatch" == "auto" || "$ubatch" == "0" || "$ubatch" == "-1" ]]; then
        ubatch=$((batch / 2))
    fi

    #--defrag-thold 0.1
    #--draft-min 1             # min tokens to draft before verifying
    #--draft-p-min 0.6 \       # stop drafting if token probability drops below this   (default: 0.75)

    local args=(
        --host 127.0.0.1 \
        --port "$SERVER_PORT" \
        --cors-origins "http://host.docker.internal:8001" \
        --seed "1" \
        --model "$model_path" \
        #--alias 'unsloth/Qwen3.6-27B-MTP-GGUF'
        --ctx-size "$context" \
        --parallel "$PARALLEL" \
        --prio 3 \
        --flash-attn on \
        --n-gpu-layers "$gpu_layers" \
        --n-cpu-moe "$cpu_moe" \
        --n-cpu-ffn 0 \
        --kv-unified \
        --cache-type-k "$cache_type_k"  \
        --cache-type-v "$cache_type_v" \
        --cache-type-k-draft "$cache_type_draft_k" \
        --cache-type-v-draft "$cache_type_draft_v" \

        --load-mode mmap \
        --fit off \

        --no-mmproj \
        --agent \

        --batch-size "$batch" \
        --ubatch-size "$ubatch" \

        # EXPERIMENTAL for 80k of Qwen3.8 27B
        #--ctx-checkpoints 4 --checkpoint-min-step 16384
        #--ctx-checkpoints 2 --checkpoint-min-step 8192 \
        #--ctx-checkpoints 16 --checkpoint-min-step 256 \
        #--ctx-checkpoints 8 --checkpoint-min-step 2048 \
        --ctx-checkpoints 4 --checkpoint-min-step 4096 \
        #--ctx-checkpoints 2 --checkpoint-min-step 2048 \   # for Qwen Q4 and simila, trick to prevent memory accumulation and OOM crashes.

        #--hip-fa-force-vec on \

        #--draft-p-min 0.7 \   ### old parameter
        #--spec-draft-p-min $DRAFT_P_MIN \
        #--spec-mtp-cr-depth 1 \
        #--spec-draft-adaptive \

        # --cache-ram 16384    # it use RAM that can be used for bigger context
        #--cache-ram 2048 \    # set lower

        #--metrics \
        #--perf \

        #--temperature $TEMPERATURE \
        #--top-k $TOP_K \
        #--top-p $TOP_P \
        #--min-p $MIN_P \
        #--repeat-penalty $REPEAT_PENALTY \
        --repeat-last-n 512 \

        --samplers "penalties;dry;top_k;top_p;min_p;temperature"

        #--dry_multiplier 0.05 \

        --cache-reuse "$cache_reuse" \

        #--context-shift \  not supported by Qwen3.8 27B
        --reasoning-preserve \

        --reasoning on \
        --reasoning-effort "$REASONING_EFFORT"
        --reasoning-budget 4096 \
        --reasoning-budget-message "... Considering the limited time by the user, I have to give the solution based on the thinking directly now."
    )

    add_jinja_arg args "$jinja" || return 1

    [[ -n "$alias" ]] && args+=(--alias "$alias")

    [[ -n "$QWEN38_REASONING_EFFORT" ]] && args+=(--chat-template-kwargs "{\"reasoning_effort\": \"$QWEN38_REASONING_EFFORT\"}")

    apply_model_sampling args "$model_file"

    # Logging settings
    args+=(--log-verbosity 4) # default is 3, we need this level to print out the GPU layers

    # shellcheck disable=SC2034  # kept as the documented default for the "pred_type" output key
    local pred_type="none" # default value

    # Reduce RAM "cache" if no MoE or GPU offloading
    if [[ "$cpu_moe" != "0" || "$gpu_layers" != "99" ]]; then
        args+=(--cache-ram 4096) 
    else
        #args+=(--cache-ram 0)
        args+=(--cache-ram 2048)
    fi

    [[ "$spec" != "none" ]] && args+=(--spec-type "$spec")

    if [[ "$spec" == *draft-simple* || "$spec" == *ngram-simple* || "$spec" == *draft-dflash* || "$spec" == *draft-dflash2* || "$spec" == *draft-mtp* ]]; then
        local pred_min
        local pred_max
        # Split the string by '/'
        IFS='/' read -r pred_min pred_max <<< "$predict_token"
        if [[ -z "$pred_min" || -z "$pred_max" ]]; then
            echo "‼️ start_server was called with predict_token that does not follow the format 'min/max'" >&2
            return 1
        fi
    fi

    if [[ "$spec" == *draft-simple* ]]; then
        #args+=(--spec-type "draft-simple")
        args+=(--spec-draft-n-min "$pred_min")
        args+=(--spec-draft-n-max "$pred_max")
        print_value "Speculative type" "draft-simple (min: $pred_min, max: $pred_max)"
    fi

    if [[ "$spec" == *draft-mtp* ]]; then
        args+=(--spec-draft-n-min "$pred_min")
        args+=(--spec-draft-n-max "$pred_max")
        print_value "Speculative type" "draft-mtp (min: $pred_min, max: $pred_max)"
    fi

    # accept 32/24 and also 16/16/1
    if [[ "$spec" == *ngram-simple* ]]; then
        local spec_ngram_simple_size_n   # lookup size
        local spec_ngram_simple_size_m   # draft size
        local spec_ngram_simple_min_hits # minimum hits
        local ngram_array

        if [[ -n "$ngram_values" ]]; then
            # Split the string by '/' into an array
            IFS='/' read -ra ngram_array <<< "$ngram_values"

            # Assign values based on array length
            if [[ ${#ngram_array[@]} -eq 3 ]]; then
                spec_ngram_simple_size_n="${ngram_array[0]}"
                spec_ngram_simple_size_m="${ngram_array[1]}"
                spec_ngram_simple_min_hits="${ngram_array[2]}"
            elif [[ ${#ngram_array[@]} -eq 2 ]]; then
                spec_ngram_simple_size_n="${ngram_array[0]}"
                spec_ngram_simple_size_m="${ngram_array[1]}"
                spec_ngram_simple_min_hits=1  # Default if not provided
            else
                echo "❌ start_server was called with ngram_values that does not follow the format 'n/m' or 'n/m/min_hits'" >&2
                return 1
            fi
        else
            # Fallback to generic predict_tokens argument
            spec_ngram_simple_size_n="$pred_min"
            spec_ngram_simple_size_m="$pred_max"
            spec_ngram_simple_min_hits=1
        fi

        args+=(--spec-ngram-simple-size-n "$spec_ngram_simple_size_n")
        args+=(--spec-ngram-simple-size-m "$spec_ngram_simple_size_m")
        args+=(--spec-ngram-simple-min-hits "$spec_ngram_simple_min_hits")
        print_value "Speculative type" "ngram-simple (size_N: $spec_ngram_simple_size_n, size_M: $spec_ngram_simple_size_m, min_hits: $spec_ngram_simple_min_hits)"
    fi

    if [[ "$spec" == *draft-dflash* || "$spec" == *draft-dflash2* ]]; then

        if [[ -z "$draft_model" ||  "$draft_model" == "none" ]]; then
            echo -e "‼️ draft_model has to be set with Speculative type DFlash" >&2
            return 1
        fi
        
        args+=(--spec-draft-n-min "$pred_min")
        args+=(--spec-draft-n-max "$pred_max")
        print_value "Speculative type" "$spec (min: $pred_min, max: $pred_max)"
    fi

    if [[ "$spec" == *ngram-mod* ]]; then
        # EXPERIMENTAL: ngram-mod
        #args+=(--spec-type "draft-mtp,ngram-mod")
        args+=(--spec-ngram-mod-n-match 24)  # default:
        args+=(--spec-ngram-mod-n-min 8)     # default:
        args+=(--spec-ngram-mod-n-max 32)    # default:
    fi

    # External draft model
    if [[ -n "$draft_model" && "$draft_model" != "none" ]]; then
        local draft_model_path="$GGUF_FOLDER/$draft_model"

        if [[ ! -f "$draft_model_path" ]]; then
            echo -e "‼️ Draft model '$draft_model' file not found" >&2
            return 1
        fi 

        args+=(--spec-draft-model "$draft_model_path")
        print_value "Draft Model" "$draft_model"
    fi

    add_file_arg args --ple "$ple" "PLE (extra GGUF shard)" || return 1

    # clean log
    echo "" > $SERVER_LOG

    # Start the server in the background and keep its PID: wait_for_server_ready()
    # uses it to fail fast when the process exits for any reason.
    # TODO: on Git Bash the PID is an MSYS PID; if kill -0 proves unreliable there,
    # fall back to checking tasklist for llama-server.exe instead.
    "$LLAMA_BINS_FOLDER/llama-server.exe" "${args[@]}" > "$SERVER_LOG" 2>&1 &
    SERVER_PID=$!
    disown "$SERVER_PID" 2>/dev/null || true

    # Wait for the server to come alive (up to SERVER_START_TIMEOUT_S)
    wait_for_server_ready
}


## Returns 0 when llama-server answers 200 on /health, 1 otherwise.
is_server_healthy() {
    curl -s -f -m 2 "http://127.0.0.1:${SERVER_PORT}/health" > /dev/null
}


## Return 0 only when a known SERVER_PID is no longer running.
# Returns 1 when the process is alive or when no PID is known, so callers
# never fail fast on a guess. Any exit reason counts: bad argument, port
# already in use, missing DLL, CUDA failure, bad draft model, and so on.
server_process_died() {
    [[ -n "${SERVER_PID:-}" && "$SERVER_PID" =~ ^[0-9]+$ ]] || return 1
    ! kill -0 "$SERVER_PID" 2>/dev/null
}


## Return 0 when the server log contains a fatal startup error, 1 otherwise.
# Fallback for when no PID is known; the PID check above covers every exit.
# The helper functions keep the fatal-pattern lists in one place.
check_startup_error() {
    [[ -f "$SERVER_LOG" ]] || return 1

    local err_msg
    err_msg=$(check_arg_error "$SERVER_LOG")
    [[ -n "$err_msg" ]] && return 0
    err_msg=$(check_load_model_fail "$SERVER_LOG")
    [[ -n "$err_msg" ]] && return 0

    grep -a -q 'failed to load model' "$SERVER_LOG"
}


## Wait until the server answers on /health, polling every SERVER_START_POLL_INTERVAL_S.
# Fails fast as soon as the server process dies, whatever the reason, instead
# of waiting for the whole timeout. When no PID is known, the server log is
# inspected on every tick as a fallback.
# Prints "error=Failed to start model" on stdout and returns 1 when the server
# cannot start. Timeout and poll interval must be positive integers. Callers own
# the terminal title.
wait_for_server_ready() {
    debug_function "wait_for_server_ready"
    if [[ ! "$SERVER_START_TIMEOUT_S" =~ ^[1-9][0-9]*$ || ! "$SERVER_START_POLL_INTERVAL_S" =~ ^[1-9][0-9]*$ ]]; then
        printf '❌ ERROR: Server startup timeout settings must be positive integers\n' >&2
        printf 'error=Invalid server startup timeout settings\n'
        return 1
    fi

    local max_ticks=$(( SERVER_START_TIMEOUT_S / SERVER_START_POLL_INTERVAL_S ))
    (( max_ticks < 1 )) && max_ticks=1

    echo -n "Waiting for llama-server to load model..." >&2
    for (( tick = 1; tick <= max_ticks; tick++ )); do
        if server_process_died; then
            echo " ❌ llama-server exited (PID $SERVER_PID)" >&2
            [[ -f "$SERVER_LOG" ]] && tail -n 20 "$SERVER_LOG" >&2
            printf '❌ ERROR: Failed to start model\n' >&2
            printf 'error=Failed to start model\n'
            return 1
        fi

        if is_server_healthy; then
            echo " 🚀 Ready!" >&2
            return 0
        fi

        if [[ -z "${SERVER_PID:-}" ]] && check_startup_error; then
            printf '❌ ERROR: Failed to start model\n' >&2
            printf 'error=Failed to start model\n'
            return 1
        fi

        if (( tick < max_ticks )); then
            echo -n "." >&2
            sleep "$SERVER_START_POLL_INTERVAL_S"
        fi
    done

    echo " not ready after ${SERVER_START_TIMEOUT_S} seconds" >&2
    printf '❌ ERROR: Failed to start model\n' >&2
    printf 'error=Failed to start model\n'
    return 1
}


stop_server() {
    debug_function "stop_server"
    local PID
    #PID=$(tasklist | grep "llama-server" | awk '{print $2}' | head -n 1)  # return 1 when grep find nothing
    PID=$(tasklist | awk '/llama-server/ { print $2; exit }')

    if [[ -n "$PID" ]]; then

        taskkill /F /PID "$PID" > /dev/null     
        #wait "$PID" > /dev/null   

        # Loop and wait for the process to actually disappear
        # (We cannot use 'wait' because it's not a child of this shell)
        local count=0
        while ps -p "$PID" > /dev/null 2>&1; do
            sleep 0.5
            count=$((count + 1))
            # Safety timeout (e.g., 5 seconds) to avoid infinite loop
            if [[ $count -ge 25 ]]; then
                echo "Warning: Process $PID did not terminate gracefully." >&2
                break
            fi
        done

        #sleep 3
    fi
}


# usage: local cache_kv=get_cache_for_model "Qwen3.5-27B-UD-Q4_K_M.gguf"
set_cache_for_model() {
    local model="$1"
    
    # Check each pattern
    for pattern in "${Q4_QUANTIZATION_MODELS[@]}"; do
        # shellcheck disable=SC2053  # array entries are glob patterns (e.g. "Qwen3.6-27B*")
        if [[ "$model" == $pattern ]]; then
            echo "q4_0"
            return 0
        fi
    done
    
    # Default case
    echo "q8_0"
}

## Check for fatal argument-handling errors in the server log.
# llama-server exits immediately when an invalid argument is passed, printing:
#   error while handling argument "--spec-type": unknown speculative type: ...
# so the /health endpoint never comes up and callers would wait forever.
# TODO: extend with other fatal startup patterns as they are discovered.
# Prints the offending line (timestamp/level prefix stripped) when detected;
# prints nothing otherwise. Always returns 0 (callers check non-empty output).
check_arg_error() {
    local log="$1"
    [[ -f "$log" ]] || return 0

    local err_line; err_line=$(grep -a 'error while handling argument' "$log" | head -n 1)
    if [[ -n "$err_line" ]]; then
        printf '%s\n' "$(echo "$err_line" | sed -E 's/^[[:space:]]*([0-9]+(\.[0-9]+)+[[:space:]]+[A-Z][[:space:]]+)?//')"
    fi
}


## Check for model-loading failure messages in the server log.
# Prints the specific model-loading error message to stdout when one is
# detected in $SERVER_LOG; prints nothing otherwise.
# Detection is based on the printed text (callers check for non-empty output),
# so this function always returns 0.
check_load_model_fail() {
    local log="$1"
    [[ -f "$log" ]] || return 0

    # 1) Unknown model architecture (e.g. gigachat4 not supported by this build)
    local arch_err; arch_err=$(grep -a 'error loading model: unknown model architecture' "$log" | tail -n 1)
    if [[ -n "$arch_err" ]]; then
        printf '%s\n' "$(echo "$arch_err" | sed -E 's/^ *[0-9.]+ *E llama_model_load: //')"
        return 0
    fi

    # 2) Exact MTP warning message
    local mtp_msg; mtp_msg=$(grep -a 'llama_init_from_model: context type MTP requested but model doesn'\''t contain MTP layers' "$log" | tail -n 1)
    if [[ -n "$mtp_msg" ]]; then
        printf '%s\n' "$(echo "$mtp_msg" | sed -E 's/^ *[0-9.]+ *W llama_init_from_model: //')"
        return 0
    fi

    # 3) Exact server-exit line
    local exit_line; exit_line=$(grep -a 'srv  llama_server: exiting due to model loading error' "$log" | tail -n 1)
    if [[ -n "$exit_line" ]]; then
        printf '%s\n' "$(echo "$exit_line" | sed -E 's/^ *[0-9.]+ *E srv +//')"
        return 0
    fi

    return 0
}

extract_info_from_server_log() {
    debug_function "extract_info_from_server_log"
    local log=$SERVER_LOG

    # TODO: extract "Quantized by"
    #0.01.849.268 I llama_model_loader: - kv   6:                       general.quantized_by str              = Unsloth  
    
    # Extract context from server log   
    local ctx; ctx=$(grep "llama_context: n_ctx" "$log" | head -1 | awk -F'=' '{print $2}' | xargs)
    if [ "$ctx" -eq "0" ]; then
        echo "❌ ERROR: Failed to extract context size from server log" >&2
        printf "error=FAild to extract context size \n"
        return 1
    fi

    # Extracts the number after "n_ctx_train"
    local ctx_train; ctx_train=$(grep "n_ctx_train" "$log" | head -1 | awk -F'=' '{print $2}' | xargs)
    if [ "$ctx" -gt "$ctx_train" ]; then
        echo "WARNING: Context (${ctx}) is greater than training context (${ctx_train})." >&2
    fi

    local ctx_k; ctx_k=$((ctx / 1024))
    local ctx_train_k; ctx_train_k=$((ctx_train / 1024))

    return_value "ctx_k" "$ctx_k"
    return_value "ctx_train_k" "$ctx_train_k"


    # Extracts graphic card info
    local gpu_info
    # shellcheck disable=SC2034  # parsed for later GPU reporting
    gpu_info=$(grep -E "CUDA0.*:" "$log" | sed -E 's/.*:\s+(.*)\s+\(.*/\1/' | head -1)
    
    # MOE 9 GPU 40
    # 0.03.187.029 I load_tensors: offloading 39 repeating layers to GPU
    # 0.03.187.030 I load_tensors: offloaded 40/49 layers to GPU
    # 
    # MOE 9 GPU -1 
    # 0.03.585.034 I load_tensors: offloading 47 repeating layers to GPU
    # 0.03.585.036 I load_tensors: offloaded 49/49 layers to GPU


    # Extracts layers: GPU_offload/total ("41/41")
    local layers_info; layers_info=$(grep -oE "offloaded [0-9]+/[0-9]+" "$log" | awk '{print $2}' | head -1)

    # Calculates offload %
    local layers_match; layers_match=$(grep -oE "offloaded\s+[0-9]+/[0-9]+" "$log" | head -1)
    if [ -n "$layers_match" ]; then
        layers_info=$(echo "$layers_match" | awk '{print $2}')
    else
        # Fallback for explicit layer counting lines
        local num_offloaded; num_offloaded=$(grep -oE "offloading [0-9]+ repeating layers" "$log" | head -1 | awk '{print $2}')
        local total_layers; total_layers=$(grep -oE "n_layer = [0-9]+" "$log" | head -1 | awk '{print $3}')
        if [ -n "$num_offloaded" ] && [ -n "$total_layers" ]; then
            layers_info="${num_offloaded}/${total_layers}"
        else
            layers_info="?"
        fi
    fi

    local gpu_pct="?"
    if [[ "$layers_info" =~ ([0-9]+)/([0-9]+) ]]; then
        curr="${BASH_REMATCH[1]}"
        total="${BASH_REMATCH[2]}"
        if [ "$total" -gt 0 ]; then
            gpu_pct=$(( curr * 100 / total ))
        else
            gpu_pct="0"
        fi
    else
        # shellcheck disable=SC2034  # "?" marks an unknown offload ratio
        gpu_pct="?"
    fi

    #  Extract exact static buffers (Useful to calculate KV cache overhead later)
    local cuda_vram; cuda_vram=$(grep "CUDA0 model buffer size" "$log" | head -1 | awk -F'=' '{print $2}' | awk '{print $1}' )
    local host_ram; host_ram=$(grep -E "CUDA_Host (model|compute) buffer size" "$log"  | head -1 | awk -F'=' '{print $2}' | awk '{print $1}')
    #[[ -z "$cuda_vram" ]] && local cuda_vram_gb=$(awk "BEGIN{printf \"%.1f\", $cuda_vram/1024}"); return_value "cuda_vram_gb" "$cuda_vram_gb"    
    #[[ -z "$host_ram" ]] && local host_ram_gb=$(awk "BEGIN{printf \"%.1f\", $host_ram/1024}"); return_value "host_ram_gb" "$host_ram_gb"   

    return_value "cuda_vram" "$cuda_vram"    
    return_value "host_ram" "$host_ram"

    # Extract Batch and UBatch parameters
    # 0.15.035.996 I llama_context: n_batch       = 2048
    # 0.15.035.996 I llama_context: n_ubatch      = 1024
    local batch; batch=$(grep "llama_context: n_batch" "$log" | head -1 | sed -E 's/.*n_batch\s*=\s*([0-9]+).*/\1/')
    local ubatch; ubatch=$(grep "llama_context: n_ubatch" "$log" | head -1 | sed -E 's/.*n_ubatch\s*=\s*([0-9]+).*/\1/')

    return_value "batch" "$batch"
    return_value "ubatch" "$ubatch"

    return_value "layers_info" "$layers_info"

    return_output_values "$(get_prediction_info)" 1

    # Extract caches quantization  (example: main + MTP)
    # I llama_kv_cache: size =  680.00 MiB ( 65536 cells,  10 layers,  1/1 seqs), K (q8_0):  340.00 MiB, V (q8_0):  340.00 MiB
    # I llama_kv_cache: size =   96.00 MiB ( 65536 cells,   1 layers,  1/1 seqs), K (q5_1):   48.00 MiB, V (q5_1):   48.00 MiB

    # Grab every kv_cache "size =" line as "TYPE LAYERS" pairs, sorted by layer count desc.
    # The block with the most layers is always the main model; a second block (if present) is the draft/MTP head.
    # NOTE. Capture only K, assume V = K

    # produces q4_0 16 and q5_1 1   # sort by layer, n=treat as number r=reverse
    local cache_rows; cache_rows=$(grep -E "llama_kv_cache:.*size.*layers.*K \(" "$log" \
        | sed -E 's/.*size *= *[0-9.]+ MiB \( *[0-9]+ cells, *([0-9]+) layers.*K \(([^)]+)\).*/\2 \1/' \
        | sort -k2,2 -nr) 

    local cache_kv; cache_kv=$(echo "$cache_rows" | sed -n '1p' | awk '{print $1}')
    local cache_kv_draft; cache_kv_draft=$(echo "$cache_rows" | sed -n '2p' | awk '{print $1}')
    [[ -z "$cache_kv_draft" ]] && cache_kv_draft="none"  # if empty set default value
    return_value "cache_kv" "$cache_kv"
    return_value "cache_kv_draft" "$cache_kv_draft"
}


# Extract the cumulative acceptance rate (%) of one speculative implementation
# from its statistics line(s), e.g.:
# I spec common_specu: statistics     draft-dflash: #calls(b,g,a) = 1 119 119, #gen drafts = 119, #acc drafts = 110, ...
# NOTE: the implementation name is padded with multiple spaces after "statistics"
# Prints an integer percentage, or nothing when no usable stats are found.
get_spec_acceptance_rate() {
    local spec_name="$1"
    local stats_line; stats_line=$(grep -E "statistics +${spec_name}:.*#gen drafts *= *[0-9]+, *#acc drafts *= *[0-9]+" "$log" | tail -n 1)
    [[ -z "$stats_line" ]] && return 0

    local gen acc
    read -r gen acc < <(echo "$stats_line" | sed -E 's/.*#gen drafts *= *([0-9]+), *#acc drafts *= *([0-9]+).*/\1 \2/')
    (( gen > 0 )) || return 0

    awk -v g="$gen" -v a="$acc" 'BEGIN{printf "%.0f", (a/g)*100}'
}

# Extract the speculative prediction used settings
get_prediction_info() {
    debug_function "get_prediction_info"
	local pred_types=()
    local pred_infos=()
    local pred_accepted=()

    # b12992
    ### draft-dflash
    #0.12.004.469 I common_speculative_impl_draft_dflash: adding speculative implementation 'draft-dflash'
    #0.12.004.484 I common_speculative_impl_draft_dflash: - n_max=4, n_min=1, p_min=0.20
    #0.12.004.486 I common_speculative_impl_draft_dflash: - block_size=8, mask_token_id=128756, n_extract=5, sample_from_anchor=true
    
    #0.35.553.849 I common_speculative_impl_draft_dflash: adding speculative implementation 'draft-dflash2'
    #0.35.553.869 I common_speculative_impl_draft_dflash: - n_max=3, n_min=1, p_min=0.40
    #0.35.553.870 I common_speculative_impl_draft_dflash: - block_size=16, mask_token_id=201818, n_extract=5

    #local draft_dflash; draft_dflash=$(grep -E "I common_speculative_impl_draft_dflash: adding speculative implementation 'draft-dflash'" "$log" | tail -n 1)
    local draft_line;     draft_line=$(grep -E "I common_speculative_impl_draft_dflash: adding speculative implementation 'draft-dflash2?'" "$log" | tail -n 1)
    
    if [[ -n "$draft_line" ]]; then
        local variant="DFlash"
        local impl="draft-dflash"
        if [[ "$draft_line" == *"'draft-dflash2'"* ]]; then
            variant="DFlash2"
            impl="draft-dflash2"
        fi

        #0.12.004.484 I common_speculative_impl_draft_dflash: - n_max=4, n_min=1, p_min=0.20
        local spec_line; 
        #spec_line=$(grep -E 'common_speculative_impl_draft_dflash:.*n_max=.*n_min=.*p_min=.*' "$log" | tail -n 1)
        spec_line=$(grep -E 'common_speculative_impl_draft_dflash:.*n_max=[0-9]+.*n_min=[0-9]+' "$log" | tail -n 1)
        
        #if [[ -n "$spec_line" ]]; then
        #    # p_min (min acceptance probability) is intentionally not extracted: compact cell shows only <n_min>/<n_max>
        #    read -r n_max n_min < <(echo "$spec_line" | awk '
        #            /.*/ {
        #                split($0, a, /,|n_max=|n_min=|p_min=/)
        #                print a[2], a[4]
        #            }
        #        ')
        #    pred_types+=("DFlash")
        #    pred_infos+=("$n_min/$n_max")
        #    local rate; rate=$(get_spec_acceptance_rate "draft-dflash")
        #    pred_accepted+=("${rate:--}")
        #else
        #    return_value "error" "found spec type 'DFlash' but failed to find its parameters'"
        #    printf "ERROR: found spec type 'DFlash' but failed to find its parameters"
        #    return 1
        #fi

        if [[ -n "$spec_line" ]]; then
            local n_max n_min
            n_max=$(printf '%s\n' "$spec_line" | sed -n 's/.*n_max=\([0-9]\+\).*/\1/p')
            n_min=$(printf '%s\n' "$spec_line" | sed -n 's/.*n_min=\([0-9]\+\).*/\1/p')

            pred_types+=("$variant")
            pred_infos+=("${n_min}/${n_max}")
            local rate
            rate=$(get_spec_acceptance_rate "$impl")
            pred_accepted+=("${rate:--}")
        else
            return_value "error" "found spec type '$variant' but failed to find its parameters"
            printf "ERROR: found spec type '%s' but failed to find its parameters\n" "$variant"
            return 1
        fi
    fi

    ### draft-mtp
    # b9856
    # 0.57.644.917 I spec common_specu: adding speculative implementation 'draft-mtp'
    local draft_mtp; draft_mtp=$(grep -E "I spec common_specu: adding speculative implementation 'draft-mtp'" "$log" | tail -n 1)
    
    if [[ -n $draft_mtp ]]; then
        # b10456
        # I spec common_specu: - n_max=4, n_min=2, p_min=0.70, n_embd=2688, backend_sampling=1
        # I spec common_specu: - gpu_layers=-1, cache_k=f16, cache_v=f16, ctx_tgt=yes, ctx_dft=yes, devices=[default]        

        local spec_line; spec_line=$(grep -E 'common_specu:.*n_max=.*n_min=.*p_min=.*' "$log" | tail -n 1)

        if [[ -n $spec_line ]]; then
            # p_min (min acceptance probability) is intentionally not extracted: compact cell shows only <n_min>/<n_max>
            read -r n_max n_min < <(echo "$spec_line" | awk '
                    /.*/ {
                        split($0, a, /,|n_max=|n_min=|p_min=/)
                        print a[2], a[4]
                    }
                ')
            pred_types+=("MTP")
            pred_infos+=("$n_min/$n_max")
            local rate; rate=$(get_spec_acceptance_rate "draft-mtp")
            pred_accepted+=("${rate:--}")
        else
            return_value "error" "found spec type 'MTP' but failed to find its parameters'"
            printf "ERROR: found spec type 'MTP' but failed to find its parameters"
            return 1
        fi
    fi

    ### ngram-simple
    # 0.32.990.479 I statistics     statistics #calls(b,g,a) =    1   1263      0, #gen drafts =      0, #acc drafts =     0, #gen tokens =      0, #acc tokens =     0, dur(b,g,a) = 0.003, 2.524, 0.000 ms
    # 0.14.367.078 I spec common_specu: adding speculative implementation 'ngram-simple'
    local ngram_simple; ngram_simple=$(grep -E "I spec common_specu: adding speculative implementation 'ngram-simple'" "$log" | tail -n 1)
    
    if [[ -n $ngram_simple ]]; then
        #b9937
        # I spec common_specu: - size_n=12, size_m=24, min_hits=1
        local spec_line; spec_line=$(grep -E 'common_specu:.*size_n=.*size_m=.*min_hits=.*' "$log" | tail -n 1)
        if [[ -n $spec_line ]]; then
            read -r size_n size_m min_hits < <(echo "$spec_line" | awk '
                    /size_n=/ {
                        split($0, a, /size_n=|,|size_m=|,|min_hits=/)
                        print a[2], a[4], a[6]
                    }
                ')
            pred_types+=("N-gram")
            pred_infos+=("$size_n/$size_m/$min_hits")
            local rate; rate=$(get_spec_acceptance_rate "ngram-simple")
            pred_accepted+=("${rate:--}")

        else
            return_value "error" "found spec type 'ngram-simple' but failed to find its parameters'"
            printf 'ERROR: found spec type "ngram-simple" but failed to find its parameters'
            return 1
        fi
    fi

    # per-type acceptance rates, aligned with pred_type/pred_info; "-" = not available
    if ((${#pred_types[@]} == 0)); then
        return_value "pred_type" "none"
        return_value "pred_info" "--"
        return_value "pred_accepted" "--"
    else
        return_value "pred_type" "${pred_types[*]}"
        return_value "pred_info" "${pred_infos[*]}"
        return_value "pred_accepted" "${pred_accepted[*]}"
    fi
}

