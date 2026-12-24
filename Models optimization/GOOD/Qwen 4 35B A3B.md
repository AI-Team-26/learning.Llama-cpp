# Qwen 4 35B A3B

| File                                                           | GB   | Result                                    |
| -------------------------------------------------------------- | ---- | ----------------------------------------- |
| jfish123 / Qwen4-35B-A3B-UD-IQ2_XXS_jfish123.gguf              | 21.7 | ✔️ 30/40 t/s constant good                |
| anik-jha / Qwen4-35B-A3B-16GB-REAP50-UD-Q4_K_XL_anik-jha.gguf  | 32.1 | ✔️ 0/40 t/s constant good   ❌ Looping   |
| xxrickyxx / Qwen4-35B-A3B-Turbo-Q3K                            | 30.0 |                                           |  
| foobarbif / 16GB-Fit                                           | 23.6 |                                           |
| tmiland / REAP-UD-Q4_K_XL                                      | 34.0 |                                           |
| Unsloth_IQ3_XXS / Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf | 26.7 | ✔️ ❌ Looping                             |


# ✔️ Smart-16GB (by jfish123)

https://huggingface.co/Jfish123/Qwen4-35B-A3B-Smart-16GB-GGUF
Qwen4-35B-A3B-UD-IQ2_XXS.gguf
Qwen4-35B-A3B-engram-IQ4_NL.gguf

# ✔️ REAP (by tmiland)

https://huggingface.co/tmiland/Qwen4-35B-A3B-REAP-GGUF
UD-Q4_K_XL/Qwen4-35B-A3B-REAP-UD-Q4_K_XL-00001-of-00002.gguf (weights, 12.55 GB)
UD-Q4_K_XL/Qwen4-35B-A3B-REAP-UD-Q4_K_XL-00002-of-00002.gguf (engram, 11.52 GB)

❌ Took all the RAM

# 16GB Fit (by foobarbif)

Ask AI how to call it

Qwen4-35B-A3B-16GB-Fit_foobarbif.gguf
incoai-dflash2-Qwen4-35B-A3B-Q4_K_M.gguf 240 Mb
dflash2-Qwen4-35B-A3B-Q8_0_foobarbif.gguf 420 Mb



# Qwen4-35B-A3B-Turbo-Q3K-GGUF (xxrickyxx)

https://huggingface.co/xxrickyxx/Qwen4-35B-A3B-Turbo-Q3K-GGUF 28 GB (downloading)

Qwen4 35B A3B with only the MoE expert tensors requantized to Q3_K — everything else bit-for-bit identical to Q4_K_M.
28.16 GiB instead of 33.59 GiB, built to run on a laptop with 16 GB RAM and 8 GB VRAM at ~39 tokens/s with ~90k tokens of context.

# anik-jha

anik-jha/Qwen4-35B-A3B-16GB-REAP50-UD-Q4_K_XL_anik-jha.gguf
anik-jha/Qwen4-35B-A3B-ngram-table-IQ4_NL.gguf_file

# ❌ Unsloth_IQ3_XXS

https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF
Unsloth_IQ3_XXS/Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf
Unsloth_IQ3_XXS/Qwen4-35B-A3B-UD-IQ3_XXS-00002-of-00002.gguf

❌ loop

```bash


# anik-jha
model=anik-jha/Qwen4-35B-A3B-16GB-REAP50-UD-Q4_K_XL.gguf
ple=anik-jha/Qwen4-35B-A3B-ngram-table-IQ4_NL.gguf_file
draft_model=none
ctx_k=80
gpu_layers=99
cpu_moe=0
quant=q8_0
spec=ngram-simple
draft_model=none
predict_token=0/0
ngram_values=32/24
jinja=chat_template.jinja
#jinja=1
batch=2048
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  49 t/s |  80 k |   0 | 41/41 | 13.8 | 12.2/0.0  | q8_0 (q8_0) |   1733 |  36s | N-gram 32/24/1 (---)                         |  2048/512 |                   |
|  47 t/s |  80 k |   0 | 41/41 | 13.8 | 12.2/0.0  | q8_0 (q8_0) |   1733 |  36s | N-gram 32/32/1 (---)                         |  2048/512 |                   |
|  45 t/s |  64 k |   0 | 41/41 | 13.6 | 12.2/0.0  | q8_0 (q8_0) |   2048 |  45s | 78% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |

# anik-jha with MTP
model=anik-jha/Qwen4-35B-A3B-16GB-REAP50-UD-Q4_K_XL.gguf
ple=anik-jha/Qwen4-35B-A3B-ngram-table-IQ4_NL.gguf_file
draft_model=mtp-Qwen4-35B-A3B-Q4_0.gguf
#draft_model=mtp-Qwen4-35B-A3B-Q4_K_unsloth.gguf
ctx_k=80
gpu_layers=99
cpu_moe=0
quant=q8_0/q4_0
spec=draft-mtp,ngram-simple
predict_token=1/2
ngram_values=32/32
jinja=chat_template.jinja
#jinja=1
batch=2048
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  85 t/s |  80 k |   0 | 41/41 | 14.7 | 12.2/0.0  | q8_0 (q8_0) |   2048 |  24s | 90% = MTP 1/3 (90%) N-gram 24/24/1 (100%)    |  2048/512 | Q4_0 MTP          |
|  63 t/s |  76 k |   0 | 41/41 | 14.6 | 12.2/0.0  | q8_0 (q8_0) |   2048 |  32s | 88% = MTP 1/2 (88%) N-gram 32/32/1 (100%)    |  2048/512 | Q4_0 MTP          |
|  57 t/s |  76 k |   0 | 41/41 | 14.6 | 12.2/0.0  | q8_0 (q8_0) |   2048 |  36s | 86% = MTP 1/2 (88%) N-gram 24/24/1 (100%)    |  2048/512 | Q4_0 MTP          |
|  46 t/s |  80 k |   0 | 41/41 | 15.0 | 12.2/0.0  | q8_0 (q8_0) |   2048 |  45s | 72% = MTP 1/3 (85%) N-gram 24/24/1 (100%)    |  2048/512 | Unloth MTP        |


# jfish123
model=jfish123/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf
ple=jfish123/Qwen4-35B-A3B-engram-IQ4_NL.gguf
draft_model=none
ctx_k=80
gpu_layers=99
cpu_moe=0
quant=q8_0/q8_0
spec=draft-mtp,ngram-simple
#spec=ngram-simple
predict_token=1/6
ngram_values=32/24

jinja=chat_template.jinja
batch=2048
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  55 t/s |  80 k |   0 | 42/42 | 11.9 | 10.3/0.0  | q8_0 (q8_0) |   1154 |  21s | N-gram 32/24/1 (---)                         |  2048/512 |                   |
|  54 t/s |  80 k |   0 | 42/42 | 11.5 | 10.3/0.0  | q4_0 (q4_0) |   2048 |  38s | 47% = N-gram 32/32/1 (100%)                  |  2048/512 |                   |
|  50 t/s |  32 k |   0 | 41/41 | 12.9 | 12.2/0.0  | q4_0 (q4_0) |   2048 |  41s | 79% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |
|  50 t/s |  64 k |   0 | 41/41 | 13.2 | 12.2/0.0  | q4_0 (q4_0) |   2048 |  41s | 79% = N-gram 24/24/1 (100%)                  |  2048/512 |                   |
|  33 t/s |  80 k |   0 | 42/42 | 12.6 | 10.8/0.0  | q8_0 (q8_0) |   1858 |  56s | 74% = MTP 1/3 (98%) N-gram 32/24/1 (---)     |  2048/512 |                   |
|  30 t/s |  80 k |   0 | 42/42 | 12.6 | 10.8/0.0  | q8_0 (q8_0) |   1212 |  40s | 66% = MTP 1/6 (97%) N-gram 32/24/1 (---)     |  2048/512 |                   |

# jfish123 with MTP
model=jfish123/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf
ple=jfish123/Qwen4-35B-A3B-engram-IQ4_NL.gguf
draft_model=mtp-Qwen4-35B-A3B-Q4_0.gguf
ctx_k=80
gpu_layers=99
cpu_moe=0
quant=q8_0/q8_0
spec=draft-mtp,ngram-simple
#spec=ngram-simple
predict_token=1/4
ngram_values=24/24
jinja=chat_template.jinja
batch=2048
ubatch=1024
_test_model

## with these parameter I get th e best speed in real coding

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  84 t/s |  80 k |   0 | 42/42 | 13.5 | 10.8/0.1  | q8_0 (q8_0) |   1137 |  13s | 92% = MTP 1/5 (96%)                          | 2048/1024 |                   |
|  80 t/s |  72 k |   0 | 42/42 | 13.3 | 10.8/0.1  | q8_0 (q8_0) |   1162 |  14s | 85% = MTP 1/6 (93%) N-gram 24/24/1 (100%)    | 2048/1024 |                   |
|  80 t/s |  80 k |   0 | 42/42 | 13.3 | 10.8/0.0  | q8_0 (q8_0) |   1619 |  20s | 89% = MTP 1/6 (96%) N-gram 32/24/1 (---)     |  2048/512 |                   |
|  74 t/s |  80 k |   0 | 42/42 | 13.8 | 10.8/0.2  | q8_0 (q8_0) |   1820 |  25s | 89% = MTP 1/4 (92%) N-gram 24/24/1 (100%)    | 2048/2048 |                   |
|  72 t/s |  80 k |   0 | 42/42 | 13.3 | 10.8/0.0  | q8_0 (q8_0) |   1216 |  17s | 93% = MTP 1/3 (96%) N-gram 32/24/1 (---)     |  2048/512 |                   |
|  40 t/s |  80 k |   0 | 42/42 | 13.4 | 10.8/0.1  | q8_0 (q8_0) |   2048 |  51s | 61% = MTP 1/5 (80%)                          | 2048/1024 |                   |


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
