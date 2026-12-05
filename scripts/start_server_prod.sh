## This script starts serving specific models for production (minimal log, no monitoring)

# Usage: 
# Use a subshell to temporary access source file (avoiding override functions)
# (source "$LLAMACPP_SCRIPTS_DIRECTORY/start_server_prod.sh"; start_server)

source common.sh
source server_common.sh

models_config_file="models_config.yaml"

# This file defines its own start_server() (pick a model from a menu, read its
# YAML settings, launch it). That replaces the start_server() from server_common.sh,
# which just launches the server. Save the launcher as start_server_unified first,
# so the menu version below can still call it instead of calling itself.
if ! declare -f start_server > /dev/null; then
    echo "❌ server_common.sh did not define start_server" >&2
    return 1
fi
eval "start_server_unified() $(declare -f start_server | tail -n +2)"

# Set terminal window title
set_title() {
    printf '\033]2;%s\007' "$1"
}

if [[ ! -f "$models_config_file" ]]; then
    echo "File \"$models_config_file\" not found"
    return 1
fi

start_server() {
    local model_id="${1:-}"

    set_title "🦙 🟡 starting"

    # 1. If no model ID provided, show a selection menu
    if [[ -z "$model_id" ]]; then
        echo "Select a model:"
        # Extract keys from YAML
        local models_list
        local win_path; win_path=$(cygpath -w "$models_config_file") # yq is a .exe
        models_list=$(yq '.models | keys | .[]' "$win_path")
       
        # Check if list is empty
        if [[ -z "$models_list" ]]; then
            echo "Error: No models found in $models_config_file"
            return 1
        fi

        # Create an array for the select loop
        local -a choices
        while IFS= read -r model_id; do
            local file; file=$(yq -e ".models[\"$model_id\"].file" "$models_config_file")
            if [[ -f  "$GGUF_FOLDER/$file" ]]; then exist="🟢"; else exist="🔴"; fi
            choices+=("$model_id $exist")
        done <<< "$models_list"

        # Show the menu
        set_title "🦙 🟡 selecting model..."
        PS3="Please enter the model number to start (or Ctrl+C to quit): "
        select choice in "${choices[@]}"; do
            if [[ -n "$choice" ]]; then
                model_id=${choice%% *} # remove suffix (exists)
                echo "$model_id"
                break
            else
                echo "Invalid selection. Please try again."
            fi
        done
        
        # If user pressed Ctrl+C during select, $model_id will be empty
        if [[ -z "$model_id" ]]; then
            echo "Aborted by user."
            set_title "🦙 ⚪ aborted"
            return 0
        fi
    fi

    if ! yq -e ".models[\"$model_id\"]" "$models_config_file" > /dev/null 2>&1; then
        echo -e "❌ Error: Model '$model_id' not found in ${yellow}$models_config_file${reset}"
        set_title "🦙 🔴 error $model_id"
        return 1
    fi

    set_title "🦙 🟡 loading $model_id"

    debug "Loading configuration for '$model_id'"

    # Dynamically load variables
    # This loop reads every key from the YAML and creates a bash variable with that name
    for key in $(yq ".models[\"$model_id\"] | keys | .[]" $models_config_file); do
        val=$(yq ".models[\"$model_id\"].$key" $models_config_file)
        print_value "$key" "$val"
        declare "$key=$val"
    done

    # Map the YAML keys to the positional parameters of the unified launcher.
    # The draft min/max and ngram sizes live in separate YAML keys; the unified
    # launcher takes them as "min/max" and "n/m/min_hits" strings.
    local predict_token="${spec_draft_n_min:-0}/${spec_draft_n_max:-0}"
    local ngram_values=""
    if [[ -n "${spec_ngram_simple_size_n:-}" ]]; then
        ngram_values="${spec_ngram_simple_size_n}/${spec_ngram_simple_size_m:-0}/${spec_ngram_simple_min_hits:-1}"
    fi

    # cache_reuse 64: reuse KV cache chunks across requests (big win for similar prompts)
    # spec_type and the other YAML keys are assigned by the declare loop above.
    # shellcheck disable=SC2154
    if start_server_unified \
        "$file" \
        "$ctx_k" \
        "$gpu_layers" \
        "$cpu_moe" \
        "$quant" \
        "$spec_type" \
        "${draft_model:-none}" \
        "$predict_token" \
        "$ngram_values" \
        "${jinja:-}" \
        "$batch" \
        "$ubatch" \
        "${ple:-none}" \
        "${alias:-$model_id}" \
        64; then
        set_title "🦙 🟢 ready $model_id"
        return 0
    fi

    set_title "🦙 🔴 error $model_id"
    return 1
}
