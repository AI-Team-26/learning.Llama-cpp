# Muse Glimmer 30B

| File                                                                     | GB   | Result                             |
| ---                                                                      | ---- | ---                                |
| 1.5                                                                      | ---  |                                    |
| Muse-Glimmer-1.5-30B-UD-IQ3_M_unsloth.gguf                               | 12.4 | ✔️                                 |
| Muse-Glimmer-1.5-30B-FiskQ-IQ4_XS_0xref.gguf                             | 13.9 |                                    |
| Muse-Glimmer-1.5-30B-Uncensored-SpeedD3-12GB_jakevin.gguf                | 11.6 |                                    |
| 1.0                                                                      | ---  |                                    |
| Muse-Glimmer-30B-MIX20_Q3Q4_capefm.gguf                                  | 13.2 | ❌ Too slow                        |
| Muse-Glimmer-30B-Heretic-Abliterated-BF16.Q3_K_M_mradermacher.gguf       |      | ❌ Too slow                        |



# Uncensored-SpeedD3-12GB (by jakevin)
Muse-Glimmer-1.5-30B-Uncensored-SpeedD3-12GB_jakevin.gguf
dflash-Muse-Glimmer-1.5-30B-SpeedD3-Compact_jakevin.gguf
https://huggingface.co/Jakevin/Muse-Glimmer-1.5-30B-Uncensored-SpeedD3-12GB-GGUF

https://huggingface.co/HauhauCS/Muse-Glimmer-1.5-30B-Uncensored-HauhauCS-Aggressive   (downloading)
https://huggingface.co/sambit9238/Muse-Glimmer-1.5-30B-FFN-Pruned10-GGUF


## DFlash
spec=draft-dflash
draft-dflash2
draft_model=dflash-Muse-Glimmer-1.5-30B-Q4_K_M_unsloth.gguf                 1.8 GB

## Muse-Glimmer-1.5-30B-UD-IQ3_M_unsloth.gguf 
Muse-Glimmer-1.5-30B-UD-IQ3_M_unsloth.gguf



# FiskQ IQ4_XS (by 0xref)
Muse-Glimmer-1.5-30B-FiskQ-IQ4_XS_0xref.gguf                               13.9 GB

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
ctx_k=64
gpu_layers=99
cpu_moe=3
quant=q8_0
spec=draft-dflash2
predict_token=1/5
ngram_values=24/24/1
jinja=1
batch=2048
ubatch=512
_test_model



| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  39 t/s |  72 k |   3 | 53/53 | 15.1 | 11.7/0.1  | q8_0 (q8_0) |    587 |  15s | 78% = DFlash2 1/8 (94%)                      |  1024/512 |                   |
|  37 t/s |  72 k |   3 | 53/53 | 14.9 | 11.7/0.1  | q4_0 (q4_0) |    705 |  19s | 77% = DFlash2 1/7 (91%)                      |  1024/512 |                   |
|  34 t/s |  72 k |   7 | 53/53 | 14.9 | 11.7/0.1  | q4_0 (q4_0) |    705 |  21s | 77% = DFlash2 1/7 (91%)                      |  1024/512 |                   |

|  59 t/s |  64 k |   3 | 53/53 | 15.4 | 11.7/0.3  | q8_0 (q8_0) |    634 |  11s | 87% = DFlash2 1/5 (96%)                      | 2048/1024 |                   |
|  58 t/s |  64 k |   3 | 53/53 | 15.2 | 11.7/0.1  | q8_0 (q8_0) |    594 |  10s | 87% = DFlash2 1/5 (96%)                      |  2048/512 |                   |
|  53 t/s |  64 k |   3 | 53/53 | 15.2 | 11.7/0.1  | q8_0 (q8_0) |    655 |  12s | 82% = DFlash2 1/5 (93%)                      |  2048/512 |                   |
|  53 t/s |  64 k |   3 | 53/53 | 15.1 | 11.7/0.1  | q8_0 (q8_0) |    653 |  12s | 88% = DFlash2 1/4 (94%)                      |  1024/512 |                   |
|  52 t/s |  64 k |   3 | 53/53 | 15.7 | 11.7/0.2  | q8_0 (q8_0) |    634 |  12s | 85% = DFlash2 1/5 (92%)                      | 2048/1024 |                   |
|  41 t/s |  64 k |   3 | 53/53 | 15.1 | 11.7/0.1  | q8_0 (q8_0) |    683 |  17s | 84% = DFlash2 1/3 (88%)                      |  1024/512 |                   |
|  36 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  16s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  34 t/s |  64 k |   4 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  16s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  33 t/s |  64 k |   5 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  17s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  32 t/s |  64 k |   5 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    628 |  20s | 80% = DFlash2 1/6 (93%)                      |  1024/512 |                   |
|  31 t/s |  64 k |   2 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    549 |  18s | 89% = DFlash2 1/5 (96%)                      |  1024/512 |                   |
|  28 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    650 |  23s | 86% = DFlash2 1/4 (94%)                      |  1024/512 |                   |
|  25 t/s |  64 k |   3 | 53/53 | 14.8 | 11.7/0.1  | q4_0 (q4_0) |    563 |  22s | 91% = DFlash2 1/3 (95%)                      |  1024/512 |                   |


model=Muse-Glimmer-1.5-30B-FiskQ-IQ4_XS_0xref.gguf
ple=none
#draft_model=none
draft_model=dflash-Muse-Glimmer-1.5-30B-Q4_K_M_unsloth.gguf
ctx_k=64
gpu_layers=99
cpu_moe=0
quant=q4_0
spec=draft-dflash2
predict_token=1/5
ngram_values=24/24/1
jinja=1
batch=1024
ubatch=512
_test_model


| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  36 t/s |  64 k |   0 | 53/53 | 15.7 | 12.9/0.3  | q8_0 (q8_0) |    670 |  18s | 78% = DFlash2 1/6 (89%)                      | 2048/1024 |                   |
|  31 t/s |  64 k |   0 | 53/53 | 15.7 | 12.9/0.1  | q4_0 (q4_0) |    205 |   6s | 63% = DFlash2 1/5 (82%)                      |  2048/512 |                   |
|  23 t/s |  64 k |   3 | 53/53 | 15.7 | 12.9/0.3  | q8_0 (q8_0) |    670 |  30s | 78% = DFlash2 1/6 (89%)                      | 2048/1024 |                   |
|  21 t/s |  64 k |   0 | 53/53 | 15.7 | 12.9/0.3  | q8_0 (q8_0) |    671 |  32s | 85% = DFlash2 1/5 (92%)                      | 2048/1024 |                   |
|  21 t/s |  64 k |   0 | 53/53 | 15.7 | 12.9/0.3  | q8_0 (q8_0) |    692 |  33s | 77% = DFlash2 1/7 (89%)                      | 2048/1024 |                   |


model=Muse-Glimmer-1.5-30B-Uncensored-SpeedD3-12GB_jakevin.gguf
draft_model=dflash-Muse-Glimmer-1.5-30B-SpeedD3-Compact_jakevin.gguf
ctx_k=64
gpu_layers=99
cpu_moe=0
quant=q8_0/q8_0
spec=draft-dflash2
predict_token=1/7
jinja=1
batch=1024
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  36 t/s |  64 k |   0 | 53/53 | 13.5 | 10.9/0.1  | q8_0 (q8_0) |    649 |  18s | 80% = DFlash2 1/7 (91%)                      |  1024/512 |                   |
|  36 t/s |  64 k |   0 | 53/53 | 13.5 | 10.9/0.1  | q8_0 (q8_0) |    665 |  18s | 79% = DFlash2 1/6 (92%)                      |  1024/512 |                   |
|  33 t/s |  64 k |   0 | 53/53 | 13.5 | 10.9/0.1  | q8_0 (q8_0) |    752 |  23s | 83% = DFlash2 1/5 (93%)                      |  1024/512 |                   |
|  32 t/s |  32 k |   0 | 53/53 | 13.0 | 10.9/0.0  | q4_0 (q4_0) |    672 |  21s | 90% = DFlash2 1/4 (93%)                      |  1024/256 |                   |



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