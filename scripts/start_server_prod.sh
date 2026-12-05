## This script starts serving specific models for production (minimal log, no monitoring)

# Usage: 
# Use a subshell to temporary access source file (avoiding override functions)
# (source "$LLAMACPP_SCRIPTS_DIRECTORY/start_server_prod.sh"; start_server)

source common.sh
source server_common.sh

# The prod menu function below takes over the start_server name, so keep the
# unified launcher from server_common.sh reachable under another name.
if ! declare -f start_server > /dev/null; then
    echo "❌ server_common.sh did not define start_server" >&2
    return 1
fi
eval "start_server_unified() $(declare -f start_server | tail -n +2)"

models_config_file="models_config.yaml"

# Set terminal window title
set_title() {
    printf '\033]2;%s\007' "$1"
}
#path="$(dirname $BASH_SOURCE[1])"  # this works but we need to be in this folder anyway because of the previous sourcing (common.sh)


if [[ ! -f "$models_config_file" ]]; then
    echo "File \"$models_config_file\" not found"
    return 1
fi

required_var() {
    local var_name="$1"
    if [[ ! -v "$var_name" ]]; then 
        echo -e "❌ Variable \"$var_name\" is missing!" >&2
        set_title "🦙 🔴 error $model_id"
        return 1
    fi

    if [[ -z "$var_name" ]]; then 
        echo -e "❌ Variable \"$var_name\" is empty!" >&2
        set_title "🦙 🔴 error $model_id"
        return 1
    fi
}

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
            #choices+=("$exist $model_id")  # concatenate
            choices+=("$model_id $exist")  # concatenate
        done <<< "$models_list"

        # Show the menu
        set_title "🦙 🟡 selecting model..."
        PS3="Please enter the model number to start (or Ctrl+C to quit): "
        select choice in "${choices[@]}"; do
            if [[ -n "$choice" ]]; then
                #model_id="$choice"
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
        #echo "Available models: $(yq '.models | keys | .[]' $models_config_file | tr '\n' ' ')"
        set_title "🦙 🔴 error $model_id"
        return 1
    fi

    set_title "🦙 🟡 loading $model_id"

    debug "Loading configuration for '$model_id'"

    # Dynamically load variables
    # This loop reads every key from the YAML and creates a bash variable with that name
    for key in $(yq ".models[\"$model_id\"] | keys | .[]" "$models_config_file"); do
        # Get the value (yq outputs strings with quotes, we strip them)
        val=$(yq ".models[\"$model_id\"].$key" "$models_config_file")
        
        print_value "$key" "$val"

        #eval "$key=$val"
        declare "$key=$val"

        # (Alternative): Using printf to avoid quoting issues if val has spaces
        # declare "$(printf '%s=%s' "$key" "$val")"
    done

    # check mandatory variables
    required_var "spec_type" || { set_title "🦙 🔴 error $model_id"; return 1; }
    required_var "quant" || { set_title "🦙 🔴 error $model_id"; return 1; }

    # Map the YAML keys onto the unified start_server() interface.
    local predict_token="${spec_draft_n_min:-}/${spec_draft_n_max:-}"
    local ngram_values=""
    if [[ "${spec_type:-}" == *ngram-simple* ]]; then
        if [[ -z "${spec_ngram_simple_size_n:-}" || -z "${spec_ngram_simple_size_m:-}" || -z "${spec_ngram_simple_min_hits:-}" ]]; then
            echo "❌ Missing ngram-simple settings for '$model_id'" >&2
            set_title "🦙 🔴 error $model_id"
            return 1
        fi
        ngram_values="$spec_ngram_simple_size_n/$spec_ngram_simple_size_m/$spec_ngram_simple_min_hits"
    fi

    # Read by start_server_unified() through dynamic scoping
    local alias="${alias:-$model_id}"
    local cache_reuse=64

    start_server_unified "$file" "$ctx_k" "$gpu_layers" "$cpu_moe" "${spec_type:-}" \
        "${draft_model:-none}" "$predict_token" "${jinja:-}" "$batch" "$ubatch" "${ple:-}"
    local rc=$?

    if (( rc == 0 )); then
        set_title "🦙 🟢 ready $model_id"
    else
        set_title "🦙 🔴 error $model_id"
    fi
    return $rc
}
