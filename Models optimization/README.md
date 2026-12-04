# Models

Script for test models:  
```bash

# need to set a default
pre=none
ngram_values=none
ple=none

source test_models_common.sh 

_test_model() {

    start_server \
        "$model" \
        #"$pre"
        "$ctx_k" \
        "$gpu_layers" \
        "$cpu_moe" \
        "$quant" \
        "$spec" \
        "$draft_model" \
        "$predict_token" \
        "$ngram_values" \
        "$jinja" \
        "$batch" \
        "$ubatch" \
        "$ple"

    if (( $? != 0 )); then
        echo "⛔ start_server failed (rc=$rc) — skipping the test call" >&2
        return 0
    fi

    print_test_call
}


# example of call:
model=GPT-OSS-20b-UD-Q8_K_XL_unsloth.gguf
pre=none
ctx_k=64
gpu_layers=99
cpu_moe=0
quant=q8_0/q4_0
spec=none / draft-mtp,ngram-simple 
draft_model=none
predict_token=0/0
ple=none
jinja=0
batch=1024
ubatch=512
_test_model

```