# Qwen 4 35B A3B

| File                                                    | GB   | Result                                  |
| ------------------------------------------------------- | ---- | --------------------------------------- |
| Qwen4-35B-A3B-UD-IQ2_XXS_jfish123.gguf                  | 11.0 | ✔️ Really Good but only 64k             |
| + pre: Qwen4-35B-A3B-engram-IQ4_NL_jfish123.gguf        | 10.7 |                                         |



```bash

model=Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf
ple=Qwen4-35B-A3B-engram-IQ4_NL.gguf
ctx_k=128
gpu_layers=99
cpu_moe=0
quant=q4_0
spec=ngram-simple
draft_model=none
predict_token=1/2
ngram_values=32/32
jinja=chat_template.jinja
batch=2048
ubatch=512
_test_model


| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  79 t/s |  96 k |   0 | 42/42 | 11.7 | 10.3/0.0  | q4_0 (q4_0) |   1623 |  21s | 84% = N-gram 32/48/1 (100%)                  |  2048/512 |                   |
|  76 t/s |  96 k |   0 | 42/42 | 12.5 | 10.3/0.1  | q8_0 (q8_0) |   1815 |  24s | 84% = N-gram 32/48/1 (100%)                  | 2048/1024 |                   |
|  65 t/s |  96 k |   0 | 42/42 | 12.5 | 10.3/0.1  | q8_0 (q8_0) |   1200 |  19s | 93% = N-gram 24/24/1 (100%)                  | 2048/1024 |                   |
|  53 t/s |  96 k |   0 | 42/42 | 12.5 | 10.3/0.1  | q8_0 (q8_0) |   1217 |  22s | --                                           | 2048/1024 |                   |
|  54 t/s |  64 k |   0 | 42/42 | 11.4 | 10.3/0.0  | q4_0 (q4_0) |   1151 |  22s | --                                           |  1024/512 |                   |



```

