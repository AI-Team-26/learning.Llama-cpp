# Muse Glimmer 30B

| File                                                                     | GB   | Result                             |
| ---                                                                      | ---- | ---                                |
| 1.5                                                                      | ---  |                                    |
| Muse-Glimmer-1.5-30B-UD-IQ3_M_unsloth.gguf                               | 12.4 |                                    |
| 1.0                                                                      | ---  |                                    |
| Muse-Glimmer-30B-MIX20_Q3Q4_capefm.gguf                                  | 13.2 | ❌ Too slow                        |
| Muse-Glimmer-30B-Heretic-Abliterated-BF16.Q3_K_M_mradermacher.gguf       |      | ❌ Too slow                        |


## DFlash
spec=draft-dflash
draft-dflash2
draft_model=dflash-Muse-Glimmer-1.5-30B-Q4_K_M_unsloth.gguf                 1.8 GB

## Muse-Glimmer-1.5-30B-UD-IQ3_M_unsloth.gguf 
Muse-Glimmer-1.5-30B-UD-IQ3_M_unsloth.gguf


## ❌ MIX20 Q3Q4 (by capefm)
Muse-Glimmer-30B-MIX20_Q3Q4_capefm.gguf                   13.2 GB
Always use 2000 tokens for the test  ?!


## ❌ Heretic-Abliterated BF16 Q3_K_M (by mradermacher)
Muse-Glimmer-30B-Heretic-Abliterated-BF16.Q3_K_M_mradermacher.gguf


```bash

model=Muse-Glimmer-1.5-30B-UD-IQ3_M_unsloth.gguf
ple=none
#draft_model=none
draft_model=dflash-Muse-Glimmer-1.5-30B-Q4_K_M_unsloth.gguf
ctx_k=72
gpu_layers=99
cpu_moe=3
quant=q8_0/q8_0
spec=draft-dflash2
predict_token=1/8
ngram_values=24/24/1
jinja=0
batch=1024
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  55 t/s |  64 k |   3 | 53/53 | 15.1 | 11.7/0.1  | q8_0 (q8_0) |    638 |  11s | draft-dflash 1/4                             |  1024/512 |                   |
|  44 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    563 |  12s | draft-dflash 1/3                             |  1024/512 |                   |
|  39 t/s |  72 k |   3 | 53/53 | 15.1 | 11.7/0.1  | q8_0 (q8_0) |    587 |  15s | 78% = DFlash2 1/8 (94%)                      |  1024/512 |                   |
|  37 t/s |  72 k |   3 | 53/53 | 14.9 | 11.7/0.1  | q4_0 (q4_0) |    705 |  19s | 77% = DFlash2 1/7 (91%)                      |  1024/512 |                   |
|  34 t/s |  72 k |   7 | 53/53 | 14.9 | 11.7/0.1  | q4_0 (q4_0) |    705 |  21s | 77% = DFlash2 1/7 (91%)                      |  1024/512 |                   |
|  36 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  16s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  34 t/s |  64 k |   4 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  16s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  33 t/s |  64 k |   5 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  17s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  32 t/s |  64 k |   5 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    628 |  20s | 80% = DFlash2 1/6 (93%)                      |  1024/512 |                   |
|  31 t/s |  64 k |   2 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  18s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  30 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    628 |  21s | draft-dflash 1/6                             |  1024/512 |                   |
|  28 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    650 |  23s | 86% = DFlash2 1/4 (94%)                      |  1024/512 |                   |
|  25 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    563 |  22s | 91% = DFlash2 1/3 (95%)                      |  1024/512 |                   |
|  23 t/s |  64 k |   5 | 53/53 | 15.1 | 11.7/0.1  | q8_0 (q8_0) |    136 |   6s | --                                           |  1024/512 |                   |
|  19 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    563 |  29s | draft-dflash 1/3                             |  1024/512 |                   |
|  19 t/s |  32 k |   3 | 53/53 | 12.4 | 11.7/0.1  | q8_0 (q8_0) |    141 |   7s | --                                           |  1024/512 |                   |
|  18 t/s |  64 k |   5 | 53/53 | 12.6 | 11.7/0.1  | q8_0 (q8_0) |    141 |   8s | --                                           |  1024/512 |                   |
|  18 t/s |  32 k |   0 | 53/53 | 12.4 | 11.7/0.1  | q8_0 (q8_0) |    141 |   8s | draft-dflash 1/4                             |  1024/512 |                   |
|  14 t/s |  64 k |   5 | 53/53 | 15.1 | 11.7/0.1  | q8_0 (q8_0) |    136 |  10s | draft-dflash2 1/4                            |  1024/512 |                   |



model=Muse-Glimmer-30B-MIX20_Q3Q4_capefm.gguf
ctx_k=96
gpu_layers=99
cpu_moe=5
spec=0
draft_model=none
predict_token=0/0
jinja=0
batch=1024
ubatch=256
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | Cache | Tokens | Time | Prediction                       | Batch/Ub. | Note       |
| ------- | ----- | --- | ----- | ---- | --------- | ----- | ------ | ---- | -------------------------------- | --------- |----------- |
|  17 t/s |  96 k |   7 | 53/53 | 13.6 | 12.6/0.1  | q8_0  |   2048 | 122s | none                          -- |  1024/256 |            |
|  17 t/s |  64 k |   6 | 53/53 | 13.3 | 12.6/0.0  | q8_0  |   2048 | 122s | none                          -- |  1024/256 |            |
|  17 t/s |  64 k |   7 | 53/53 | 13.3 | 12.6/0.0  | q8_0  |   2048 | 122s | none                          -- |  1024/256 |            |


model=Muse-Glimmer-30B-Heretic-Abliterated-BF16.Q3_K_M_mradermacher.gguf
ctx_k=64
gpu_layers=99
cpu_moe=11
#spec=draft-mtp  # NOT supporteed
spec=none
draft_model=none
predict_token=0/0
jinja=0
batch=1024
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                  | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | --------------------------------------- | --------- |------------------ |
|  17 t/s |  64 k |   0 | 53/53 | 13.1 | 12.2/0.1  | q8_0 (q8_0) |    621 |  37s | none                                 -- |  1024/512 |                   |
|  17 t/s |  64 k |   5 | 53/53 | 13.1 | 12.2/0.1  | q8_0 (q8_0) |    621 |  36s | none                                 -- |  1024/512 |                   |
|  17 t/s |  64 k |   7 | 53/53 | 13.1 | 12.2/0.1  | q8_0 (q8_0) |    621 |  36s | none                                 -- |  1024/512 |                   |

```