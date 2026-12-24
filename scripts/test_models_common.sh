#!/usr/bin/env bash
source common.sh
source server_common.sh

test_code_file="test_code.fs"

# Constrained-decoding check: the request asks for STRUCTURED_SCHEMA through
# response_format json_schema; llama-server compiles it into a GBNF grammar.
STRUCTURED_SCHEMA='{"type":"object","properties":{"status":{"type":"string"},"items":{"type":"array","items":{"type":"string"}}},"required":["status","items"],"additionalProperties":false}'
STRUCTURED_PROMPT='Reply with a single JSON object and nothing else. Keys: status (a string), items (an array of two strings naming any fruits).'

# Validate an answer against STRUCTURED_SCHEMA: a JSON object whose keys are exactly
# status (string) and items (array of strings). Prints one violation per line and
# returns 1 when the answer does not match.
check_structured_answer() {
    local answer="${1:-}"
    [[ -n "$answer" ]] || { echo "empty answer"; return 1; }

    printf '%s' "$answer" | jq -e 'type == "object"' >/dev/null 2>&1 || { echo "not a JSON object"; return 1; }

    local problems; problems=$(printf '%s' "$answer" | jq -r '
        (if (.status | type?) != "string" then "status: expected string, got \((.status | type?))" else empty end),
        (if (.items | type?) != "array" then "items: expected array, got \((.items | type?))" else empty end),
        (if ((.items | type?) == "array") and ([.items[] | type?] | any(. != "string")) then "items: every entry must be a string" else empty end),
        (if ((keys | sort)) != ["items", "status"] then "unexpected keys: \(keys | sort | join(", "))" else empty end)
    ')
    if [[ -n "$problems" ]]; then
        echo "$problems"
        return 1
    fi
}

# call the model with a pompt that check if the model supports OpenAI tools calling
test_call() {
    debug_function "test_call"
    # TODO... get info from server log and avoid passing this variable
    #local use_prediction="$1"

    wait_for_server_ready || return 1
    
    local run_output
    if [[ "${1:-tools}" == "json" ]]; then
        run_output=$(run_with_spinner "(llama.cpp JSON)" llamacpp_run "$STRUCTURED_PROMPT" json)
    else
        local code_payload; code_payload=$(cat "$test_code_file")
        run_output=$(run_with_spinner "(llama.cpp RUN)" llamacpp_run "$code_payload")
    fi
    #debug "run_output: $run_output"
    return_output_values "$run_output" 1
    if_error && return 1

    local server_output; server_output=$(extract_info_from_server_log)
    #debug "server_output: $server_output"
    return_output_values "$server_output" 1
}


print_structured_call() {
    debug_function "print_structured_call"
    declare -g error="" # reset the global error

    local call_output; call_output="$(test_call json)"
    declare_output_values "$call_output" 0
    if_error && return 1

    local verdict="❌ invalid"; [[ "${valid_json:-0}" == "1" ]] && verdict="✔️ valid"
    print_value "Structured output (json_schema)" "$verdict"
    [[ "${valid_json:-0}" != "1" ]] && print_value "Problems" "${json_problems:-unknown}"
    print_value "Speed" "$eval_rate t/s"
    print_value "Tokens" "$eval_count"
}


print_test_call() {
    debug_function "print_test_call"
    declare -g error="" # reset the global error

    ### !!! Rely on the cpu_moe parameter passed to start_server(), because this input is not present in the log
    if [[ ! -v cpu_moe ]]; then
        echo "❌ ERROR: cpu_moe variable not found" >&2
        return 1
    fi
    
    local call_output; call_output="$(test_call "$@")"

    declare_output_values "$call_output" 0
    if_error && return 1

    local tool_flag="❌"
    [[ "$has_tools" == "1" ]] && tool_flag="✔️"

    #printf "------------ ------------ ------------ ------------ ------------ ------------ ------------" >&2    
    #printf "------------ ------------ ------------ ------------ ------------ ------------ ------------\n"   
    print_value "Max context"  "$ctx_train_k k"
    print_value "OpenAI tools compatibility"  "$tool_flag"
    
    local vram_used=${vram_usage%%/*}  # %% remove the longhest match from the end of the string, /* matches everything after the first "/"
    local cuda_vram_gb; cuda_vram_gb=$(awk "BEGIN{printf \"%.1f\", $cuda_vram/1024}")
    local host_ram_gb; host_ram_gb=$(awk "BEGIN{printf \"%.1f\", $host_ram/1024}")

    # normalize (where is the "--" value came from??)
    [[ "$accepted_pct" == "n.a." ]] && accepted_pct=""

    if [[ "$accepted_pct" != "" ]]; then
        print_value "Accepted prediction %" "$accepted_pct"
    fi

    # speculative prediction cell: whole acceptance rate prefix followed by
    # "<Name> <params> (<accepted %>)" per detected type, e.g.
    # "95% = MTP 2/4 (95%)", "95% = DFlash 1/4 (85%) N-gram 32/24/1 (---)"
    # Per-type rates come from each implementation's statistics line in the
    # server log; fall back to the global rate when a single type is active,
    # else "(---)"
    local spec_cell="--"
    if [[ "$pred_type" != "none" ]]; then
        local names=()
        local infos=()
        local accepted=()
        read -ra names <<< "$pred_type"
        # shellcheck disable=SC2154  # global set by declare_output_values
        read -ra infos <<< "$pred_info"
        # shellcheck disable=SC2128  # scalar global set by declare_output_values
        read -ra accepted <<< "$pred_accepted"
        spec_cell=""
        for i in "${!names[@]}"; do
            # (---) keeps the same width as (NN%) so rows stay aligned
            local ap="(---)"
            if [[ "${accepted[$i]:--}" != "-" ]]; then
                ap="(${accepted[$i]}%)"
            elif (( ${#names[@]} == 1 )) && [[ "$accepted_pct" != "" ]]; then
                ap="($(printf "%.0f" "$accepted_pct")%)"
            fi
            [[ -n "$spec_cell" ]] && spec_cell+=" "
            # :-? makes a future names/infos desync visible instead of rendering empty params
            spec_cell+="${names[$i]} ${infos[$i]:-?} $ap"
        done
        # whole acceptance rate as cell prefix when available
        [[ "$accepted_pct" != "" ]] && spec_cell="$(printf "%.0f" "$accepted_pct")% = $spec_cell"
        # guard: overflow beyond the 44-char column would break row alignment
        spec_cell="${spec_cell:0:44}"
    fi

    local note=""

    [[ "${model:-}" == Qwen3.8* ]] && note="R: ${QWEN38_REASONING_EFFORT:-}"

    #[[ "$K_Q8_CACHE" == "1" ]] && note+=" K:q8_0"
    
    printf "| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |\n"
    printf "| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |\n"
    printf "| %3.0f t/s | %3s k | %3s | %5s | %4.1f | %-9s | %-3s (%3s) | %6s | %3.0fs | %-44s | %9s | %-17s |\n" \
        "$eval_rate" \
        "$ctx_k" \
        "$cpu_moe" \
        "$layers_info" \
        "$vram_used" \
        "$cuda_vram_gb/$host_ram_gb" \
        "$cache_kv" \
        "$cache_kv_draft" \
        "$eval_count" \
        "$total_duration_s" \
        "$spec_cell" \
        "$batch/$ubatch" \
        "$note" 
}


# return "error=... total_duration=... eval_duration=... eval_count=... eval_rate=... has_tools=..."
# $2 = mode: "tools" (default) or "json" (constrained decoding via response_format json_schema)
llamacpp_run() {
    local prompt="$1"
    local mode="${2:-tools}"

    if [ -z "$prompt" ]; then
        echo "‼️ llamacpp_run_ called with empty prompt" >&2
        return 1
    fi

    # 1. Build the payload with your exact parameters (OpenAI compatible schema)
    local temperature=0.3
    local max_tokens=2048
    #local max_tokens=4096  # allow more reasoning

    local json_payload; json_payload=$(jq -n \
        --arg code "$prompt" \
        --arg schema "$STRUCTURED_SCHEMA" \
        --arg temperature "$temperature" \
        --arg max_tokens "$max_tokens" \
        --arg mode "$mode" \
'{
  messages: [
    {
      role: "user",
      content: (if $mode == "json" then $code else ("Fix the bug in the bytesToHex function of this code, then execute the corrected script using your available code runner tool to verify it:\n\n" + $code) end)
    }
  ],
  temperature: ($temperature | tonumber),
  max_tokens: ($max_tokens | tonumber),  
  top_k: 20,
  top_p: 0.80,
  min_p: 0.05,
  repeat_penalty: 1.05,
  repeat_last_n: 256,
  stream: true,
  "stream_options": { "include_usage": true }
} | if $mode == "json" then
    . + { response_format: { type: "json_schema", json_schema: { name: "structured_answer", strict: true, schema: ($schema | fromjson) } } }
  else
    . + { tools: [
    {
      type: "function",
      function: {
        name: "run_code",
        description: "Executes a given script on the local machine environment runner",
        parameters: {
          type: "object",
          properties: {
            language: { type: "string", description: "The programming language, e.g., fsharp" },
            code: { type: "string", description: "The complete corrected script code to execute" }
          },
          required: ["language", "code"]
        }
      }
    }
  ] } end')

    # 2 (simple). Query the endpoint with client-side clock tracking
    #local raw
    #raw=$(curl -s http://localhost:$SERVER_PORT/v1/chat/completions -d "$json_payload")


    # 2. Query the endpoint with real-time speed monitoring
    local SPEED_THRESHOLD="5.0"  # minimum allowable tokens/sec threshold here

    local response_log="logs/llama_api_response.log"

    # Run curl in the background so we can monitor logs simultaneously
    #echo "" > $SERVER_LOG
    echo "" > "$response_log"
    curl -s http://localhost:$SERVER_PORT/v1/chat/completions -d "$json_payload" > "$response_log"  &
    local curl_pid=$!

    # monitor the log for lines like this, to capture the t/s at the end:
    # 5.27.807.417 I slot print_timing: id  0 | task 0 | n_decoded =    735, tg =   3.79 t/s, tg_3s =   3.33 t/s
    (
        # -n 0: only new lines; --pid: exit when curl dies, so no orphan tail keeps the terminal open
        tail -n 0 -f --pid="$curl_pid" "$SERVER_LOG" 2>/dev/null | while read -r line; do
            if [[ "$line" == *"print_timing"* ]]; then
                if [[ "$line" =~ tg_3s[[:space:]]*=[[:space:]]*([0-9.]+) ]]; then
                    local speed="${BASH_REMATCH[1]}"
                    
                    # Float comparison using awk
                    local is_slow; is_slow=$(awk -v s="$speed" -v t="$SPEED_THRESHOLD" 'BEGIN {print (s < t) ? 1 : 0}')
                    if [[ "$is_slow" -eq 1 ]]; then
                        echo -e "\n🛑 [ABORT] Generation speed dropped to ${speed} t/s (Threshold: ${SPEED_THRESHOLD} t/s)." >&2
                        # Write a flag file to drop a persistent signal
                        #echo "$speed" > logs/speed_abort.flag
                        kill -15 "$curl_pid" 2>/dev/null
                        break
                    fi
                fi
            fi
        done
    ) &
    local monitor_pid=$!

    # 143 = killed by the monitor; || keeps set -e from aborting here
    local curl_status=0
    wait "$curl_pid" 2>/dev/null || curl_status=$?

    # the monitor exits by itself once curl is gone (tail --pid)
    wait "$monitor_pid" 2>/dev/null || true


    # If curl_status is 143, it means it was terminated by our monitor code
    if [[ "$curl_status" -eq 143 ]]; then
        local slow_speed; slow_speed=$(grep -a -oE "tg_3s\s*=\s*[0-9.]+" "$SERVER_LOG" | tail -n 1 | awk '{print $3}')
        [[ -z "$slow_speed" ]] && slow_speed="<${SPEED_THRESHOLD}"
        
        local vram_usage; vram_usage=$(get_readable_VRAM_usage)
        return_value "vram_usage" "$vram_usage"
        return_value "eval_rate" "$slow_speed"
        return_value "error" "Aborted_Low_Speed_Detected_${slow_speed}_ts"
        return 1
    fi

    # UNCOMMENT THE LINE BELOW TO INSPECT API RAW OUTPUT IN TERMINAL:
    #echo "DEBUG RAW OUTPUT: $raw" >&2
    #echo "$raw" > logs/llama_api_response.log
    local raw
    raw=$(cat "$response_log")

    # "Compact" the streaming response to a single text
    # Strip the "data: " prefix, drop the terminator line, feed each JSON object to jq
    local reasoning; reasoning=$(grep '^data: ' "$response_log" | sed 's/^data: //' | grep -v '^\[DONE\]' \
        | jq -j '.choices[0].delta.reasoning_content // empty')

    local content; content=$(grep '^data: ' "$response_log" | sed 's/^data: //' | grep -v '^\[DONE\]' \
        | jq -j '.choices[0].delta.content // empty')
    
    #local tool_calls=$(grep '^data: ' "$response_log" | sed 's/^data: //' | grep -v '^\[DONE\]' \
    #    | jq -c '.choices[0].delta.tool_calls // empty')

    local tool_calls; tool_calls=$(grep '^data: ' "$response_log" | sed 's/^data: //' | grep -v '^\[DONE\]' | \
        jq -s '[ .[] | select(.choices[0].delta.tool_calls != null) |
            .choices[0].delta.tool_calls[0] |
            {
                id: (.id // null),
                name: (.function.name // null),
                arguments: (.function.arguments // null)
            }
        ] |
        group_by(.id) |
        map({
            name: .[0].name,
            arguments: (map(.arguments // "") | join(""))
        }) |
        map(select(.name != null)) |
        .')

    local response_log_text="logs/llama_api_response.txt"
    {
        echo ""
        echo "=== REASONING ==="
        echo "$reasoning"
        echo ""
        echo "=== ANSWER ==="
        echo "$content"
        echo "=== TOOL CALLS ==="
        echo "$tool_calls"
    } > "$response_log_text"

    # last lines in llama_api_response.log
    # data: {"choices":[{"finish_reason":"tool_calls","index":0,"delta":{}}],"created":1779349198,"id":"chatcmpl-nFCxRKKHfmmnVXEHbeKtPcEqHXBZvQCr","model":"Qwen3.5-9B-Q4_K_M.gguf","system_fingerprint":"b9251-e2b129e1b","object":"chat.completion.chunk"}
    # data: {"choices":[],"created":1779349198,"id":"chatcmpl-nFCxRKKHfmmnVXEHbeKtPcEqHXBZvQCr","model":"Qwen3.5-9B-Q4_K_M.gguf","system_fingerprint":"b9251-e2b129e1b","object":"chat.completion.chunk","usage":{"completion_tokens":665,"prompt_tokens":808,"total_tokens":1473,"prompt_tokens_details":{"cached_tokens":804}},"timings":{"cache_n":804,"prompt_n":4,"prompt_ms":128.301,"prompt_per_token_ms":32.07525,"prompt_per_second":31.17668607415375,"predicted_n":665,"predicted_ms":20629.211,"predicted_per_token_ms":31.021369924812028,"predicted_per_second":32.235842660196745,"draft_n":604,"draft_n_accepted":515}}
    # data: [DONE]

    # Robust space-insensitive streaming line cleaner
    local json_stream; json_stream=$(echo "$raw" | sed -n 's/^data: *{/{/p')
    if [ -z "$json_stream" ]; then
        echo "❌ ERROR: json_stream is empty from API response" >&2
        printf "error=Failed_to_read_json_stream\n"
        return 1
    fi

    # Stream Extraction (Handles both normal content and Qwen reasoning_content safely)
    local text_response; text_response=$(echo "$json_stream" | jq -j 'select(.choices[0] != null) | .choices[0].delta.content // .choices[0].delta.reasoning_content // empty' 2>/dev/null)

    if [[ "$mode" == "json" ]]; then
        # $content holds the answer alone; $text_response also carries the reasoning trace
        local problems; problems=$(check_structured_answer "$content")
        {
            echo ""
            echo "=== STRUCTURED CHECK ==="
            printf '%s\n' "${problems:-ok}"
        } >> "$response_log_text"
        if [[ -z "$problems" ]]; then
            return_value "valid_json" "1"
        else
            return_value "valid_json" "0"
            return_value "json_problems" "$(paste -sd '; ' <<< "$problems")"
        fi
    fi
    
    # last line, containing timings/metrics
    #local final_usage_chunk=$(jq -c 'select(.usage.completion_tokens != null)' <<< "$json_stream" | tail -1)
    local final_usage_chunk; final_usage_chunk=$(jq -cs '[.[] | select(.usage.completion_tokens != null)][-1]' <<< "$json_stream")

    if [[ -z "$final_usage_chunk" ]]; then
         echo "❌ ERROR: Failed to extract .usage.completion_tokens from json_stream" >&2
         printf 'error=Failed to extract .usage.completion_tokens\n'
         return 1
    fi

    #local first_created=$(jq -r 'select(.created != null) | .created' <<< "$json_stream" | head -1)
    local first_created; first_created=$(jq -rs '[.[] | select(.created != null) | .created][0]' <<< "$json_stream")
    local last_created; last_created=$(jq -r '.created' <<< "$final_usage_chunk")
    if [[ -z "$first_created" || -z "$last_created" ]]; then
         echo "❌ ERROR: Failed to extract .created from json_stream" >&2
         printf 'error=Failed_to_extract_total_duration\n'
         return 1
    fi
    local total_duration_s=$(( last_created - first_created ))    

    # Extract completion_tokens with error checking
    local eval_count; eval_count=$(jq -r '.usage.completion_tokens' <<< "$final_usage_chunk" 2>/dev/null)
    if [ -z "$eval_count" ] || [ "$eval_count" = "null" ]; then
        echo "❌ ERROR: Failed to extract .usage.completion_tokens from API response" >&2
        printf "error=Failed_to_extract_completion_tokens\n"
        return 1
    fi

    # Extract predicted_ms with error checking
    local eval_ms; eval_ms=$(jq -r '.timings.predicted_ms' <<< "$final_usage_chunk" 2>/dev/null)
    if [ -z "$eval_ms" ] || [ "$eval_ms" = "null" ]; then
        echo "❌ ERROR: Failed to extract .timings.predicted_ms from API response" >&2
        printf "error=Failed_to_extract_predicted_ms\n"
        return 1
    fi

    local predicted_tps; predicted_tps=$(jq -r '.timings.predicted_per_second' <<< "$final_usage_chunk" 2>/dev/null)
    if [ -z "$predicted_tps" ] || [ "$predicted_tps" = "null" ]; then
        echo "❌ ERROR: Failed to extract .timings.predicted_per_second from API response" >&2
        printf "error=Failed_to_extract_predicted_tps\n"
        return 1
    fi

    # Calculate the TPS
    local eval_s; eval_s=$(from_ms "$eval_ms")
    local eval_rate; eval_rate=$(float_div "$eval_count" "$eval_s" 6)
      
    local has_tools=0


    # select(.choices[0] != null)                           --> filter choices hat are not empty
    # | .choices[0].delta.tool_calls[0].function.arguments  --> peek the first choice and extract the arguments
    # // empty                                              --> return nothing if the pick return nothing
    #local tool_chunks=$(echo "$json_stream" | jq -j 'select(.choices[0] != null) | .choices[0].delta.tool_calls[0].function.arguments // empty' 2>/dev/null)
    local tool_chunks; tool_chunks=$(echo "$json_stream" | jq -j '.choices[0].delta.tool_calls[0].function.arguments // empty' 2>/dev/null)
    if [ -n "$tool_chunks" ]; then
        has_tools=1

        local tool_code; tool_code=$(jq -r '.code // empty' <<< "$tool_chunks" 2>/dev/null) # set to empty means NOT set it

        if [[ -z "$tool_code" ]]; then
            echo "❌ ERROR: Failed to extract .code from API response" >&2
            printf "error=FAild to extract .code\n"
            return 1
        fi
    fi

    # 4. Assemble Response
    local response
    if [ -n "$tool_chunks" ]; then
        response="${text_response}${text_response:+$'\n\n'}[EXECUTING TOOL: run_code]\n${tool_chunks}"
    else
        # shellcheck disable=SC2034  # kept for the debug output below
        response="$text_response"
    fi
    #print_value "Response" "$response"

    # collect data of memory usage (memory used/free)
    local vram_usage; vram_usage=$(get_readable_VRAM_usage)
    return_value "vram_usage" "$vram_usage"

    return_value "total_duration_s" "$total_duration_s"
    return_value "eval_duration_s" "$eval_s"
    return_value "eval_count" "$eval_count"
    return_value "eval_rate" "$eval_rate"
    return_value "has_tools" "$has_tools"

    #data: {"choices":[],"created":1780561441,"id":"chatcmpl-tQCE8GXcHvGYWTBwLbPqLpyuCYh7rEU0","model":"unsloth_GLM-4.7-Flash-REAP-23B-A3B-UD-Q4_K_XL.gguf","system_fingerprint":"b9371-f12cc6d0f","object":"chat.completion.chunk","usage":{"completion_tokens":2048,"prompt_tokens":666,"total_tokens":2714,"prompt_tokens_details":{"cached_tokens":0}},"timings":{"cache_n":0,"prompt_n":666,"prompt_ms":4471.659,"prompt_per_token_ms":6.7142027027027025,"prompt_per_second":148.93801159703816,"predicted_n":2048,"predicted_ms":59833.466,"predicted_per_token_ms":29.2155595703125,  "predicted_per_second":34.22833636279737,"draft_n":176,"draft_n_accepted":92}}
    #data: {"choices":[],"created":1780562537,"id":"chatcmpl-AfHMaYacIwtKpzgubMMZ5MbURozImBIV","model":"unsloth_GLM-4.7-Flash-REAP-23B-A3B-UD-Q4_K_XL.gguf","system_fingerprint":"b9371-f12cc6d0f","object":"chat.completion.chunk","usage":{"completion_tokens":971 ,"prompt_tokens":666,"total_tokens":1637,"prompt_tokens_details":{"cached_tokens":0}},"timings":{"cache_n":0,"prompt_n":666,"prompt_ms":3928.869,"prompt_per_token_ms":5.899202702702703, "prompt_per_second":169.51443277950983,"predicted_n":971, "predicted_ms":27352.182,"predicted_per_token_ms":28.169085478887745,"predicted_per_second":35.49991002545976}}

    local draft_n; draft_n=$(jq -r '.timings.draft_n' <<< "$final_usage_chunk" 2>/dev/null)
    local draft_n_accepted; draft_n_accepted=$(jq -r '.timings.draft_n_accepted' <<< "$final_usage_chunk" 2>/dev/null)

    if [[ "$draft_n" != "null" && "$draft_n_accepted" != "null" ]]; then
    #if [[ "${draft_n:null}" != "null" && "${draft_n_accepted:null}" != "null" ]]; then

        #if [ -z "$draft_n" ] || [ "$draft_n" = "null" ]; then
        #    echo "❌ ERROR: Failed to extract .timings.draft_n from API response" >&2
        #    printf "error=Failed to extract .timings.draft_n \n"
        #    return 1
        #fi

        if [ -z "$draft_n_accepted" ] || [ "$draft_n_accepted" = "null" ]; then
            echo "❌ ERROR: Failed to extract .timings.draft_n_accepted from API response" >&2
            printf "error=Failed to extract .timings.draft_n_accepted \n"
            return 1
        fi

        local accepted_pct; accepted_pct=$(awk -v a="$draft_n_accepted" -v n="$draft_n" 'BEGIN {
            if (n > 0) printf "%.1f\n", (a / n) * 100
            else printf "0.0\n"
        }')

        #return_value "predicted_s" "$predicted_s"
        #return_value "predicted_tps" "$predicted_tps"
        return_value "accepted_pct" "$accepted_pct"
    else 
        return_value "accepted_pct" "n.a."   
    fi
}
