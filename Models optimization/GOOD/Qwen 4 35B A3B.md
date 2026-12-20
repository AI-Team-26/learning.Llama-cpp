# Qwen 4 35B A3B

| File                                                            | GB   | Result                                  |
| --------------------------------------------------------------- | ---- | --------------------------------------- |
| jfish123 / Qwen4-35B-A3B-UD-IQ2_XXS_jfish123.gguf               | 21.7 | ✔️                                      |
| anik-jha / Qwen4-35B-A3B-16GB-REAP50-UD-Q4_K_XL_anik-jha.gguf              | 32.1 | 
| Unsloth_IQ3_XXS / Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf  | 26.7 | ✔️ ❌ Looping                           |


# ✔️ jfish123
Qwen4-35B-A3B-UD-IQ2_XXS.gguf
Qwen4-35B-A3B-engram-IQ4_NL.gguf

# anik-jha
anik-jha/Qwen4-35B-A3B-16GB-REAP50-UD-Q4_K_XL_anik-jha.gguf
anik-jha/Qwen4-35B-A3B-ngram-table-IQ4_NL.gguf_file

# ❌ Unsloth_IQ3_XXS
https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF
Unsloth_IQ3_XXS/Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf
Unsloth_IQ3_XXS/Qwen4-35B-A3B-UD-IQ3_XXS-00002-of-00002.gguf

❌ loop

```bash

<<<<<<< Updated upstream
# anik-jha
model=anik-jha/Qwen4-35B-A3B-16GB-REAP50-UD-Q4_K_XL_anik-jha.gguf 
ple=anik-jha/Qwen4-35B-A3B-ngram-table-IQ4_NL.gguf_file
ctx_k=64
gpu_layers=99
cpu_moe=0
quant=q8_0
spec=ngram-simple
draft_model=none
predict_token=1/2
ngram_values=24/24
=======
model=jfish123/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf
ple=jfish123/Qwen4-35B-A3B-engram-IQ4_NL.gguf
ctx_k=96
gpu_layers=99
cpu_moe=0
quant=q4_0
#spec=draft-mtp,ngram-simple
spec=ngram-simple
draft_model=none
predict_token=1/3
ngram_values=32/32
>>>>>>> Stashed changes
jinja=chat_template.jinja
batch=2048
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  50 t/s |  32 k |   0 | 41/41 | 12.9 | 12.2/0.0  | q4_0 (q4_0) |   2048 |  41s | 79% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |
|  50 t/s |  64 k |   0 | 41/41 | 13.2 | 12.2/0.0  | q4_0 (q4_0) |   2048 |  41s | 79% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |


# Unsloth_IQ3_XXS
model=Unsloth_IQ3_XXS/Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf
ple=Unsloth_IQ3_XXS/Qwen4-35B-A3B-UD-IQ3_XXS-00002-of-00002.gguf
ctx_k=32
gpu_layers=99
cpu_moe=3
quant=q4_0
spec=ngram-simple
draft_model=none
predict_token=1/2
ngram_values=24/24
jinja=chat_template.jinja
batch=2048
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  36 t/s |  32 k |   3 | 42/42 | 15.2 | 14.4/0.0  | q4_0 (q4_0) |   2048 |  57s | 86% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |
|  34 t/s |  32 k |   3 | 42/42 | 15.2 | 14.4/0.0  | q4_0 (q4_0) |   2048 |  60s | 86% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |
|  29 t/s |  32 k |   5 | 42/42 | 14.7 | 13.8/0.0  | q8_0 (q8_0) |   1624 |  55s | 94% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |
|  20 t/s |  32 k |  11 | 42/42 | 12.8 | 12.0/0.0  | q4_0 (q4_0) |   1948 |  97s | 96% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |



# 
model=jfish123/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf
ple=jfish123/Qwen4-35B-A3B-engram-IQ4_NL.gguf
ctx_k=128
gpu_layers=99
cpu_moe=0
quant=q8_0
spec=ngram-simple
draft_model=none
predict_token=1/2
ngram_values=32/32/1
jinja=chat_template.jinja
batch=4096
ubatch=1024
_test_model


| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  71 t/s | 128 k |   0 | 42/42 | 13.1 | 10.3/0.1  | q8_0 (q8_0) |   1815 |  25s | 91% = N-gram 32/32/1 (100%)                  | 4096/1024 |                   |
|  75 t/s | 128 k |   0 | 42/42 | 12.1 | 10.3/0.1  | q4_0 (q4_0) |   1609 |  22s | 91% = N-gram 32/32/1 (100%)                  |  4096/512 |                   |
|  79 t/s |  96 k |   0 | 42/42 | 11.7 | 10.3/0.0  | q4_0 (q4_0) |   1623 |  21s | 84% = N-gram 32/48/1 (100%)                  |  2048/512 |                   |
|  76 t/s |  96 k |   0 | 42/42 | 12.5 | 10.3/0.1  | q8_0 (q8_0) |   1815 |  24s | 84% = N-gram 32/48/1 (100%)                  | 2048/1024 |                   |
|  65 t/s |  96 k |   0 | 42/42 | 12.5 | 10.3/0.1  | q8_0 (q8_0) |   1200 |  19s | 93% = N-gram 24/24/1 (100%)                  | 2048/1024 |                   |
|  53 t/s |  96 k |   0 | 42/42 | 12.5 | 10.3/0.1  | q8_0 (q8_0) |   1217 |  22s | --                                           | 2048/1024 |                   |
|  54 t/s |  64 k |   0 | 42/42 | 11.4 | 10.3/0.0  | q4_0 (q4_0) |   1151 |  22s | --                                           |  1024/512 |                   |
|  32 t/s |  96 k |   0 | 42/42 | 12.8 | 10.8/0.0  | q4_0 (q4_0) |   1161 |  36s | 78% = MTP 1/3 (96%) N-gram 32/32/1 (100%)    |  2048/512 |                   |



```

