# Swift


| File                                                       | GB   | Result                                               |
|----------------------------------------------------------- | ---- | ---------------------------------------------------- |
| Q4                                                         | ---- | ---------------------------------------------------- |
| Swift-Qwen3.8-27b-i1-IQ4_XS-Smaller_ahmeddelkilami01.gguf  | 12.6 | ✔️   ❌ Loop when ubatch is 512                     |
| Swift-1.5-Qwen3.8-27B-IQ4_XS_ukisai.gguf                   | 14.4 | ❌ Max 44K at Q4. Q8 max 32k                         |
| Swift-1.5-Qwen3.8-27B-MiniPlus-V3_isvalorum.gguf           | 13.1 | ❌ Too slow. Missed update TODO                      | 
| Swift-1.5-Qwen3.8-27b.i1-IQ4_XS_mrradermacher.gguf         | 14.2 | ❌ Too big. Too slow.                                |
| Q3                                                         | ---- | ---------------------------------------------------- |
| Swift-Qwen3.8-27B-IQ3_XS_ukisai.gguf                       | 12.1 | ✔️ 64k: 25-45 t/s ✔️ Good PR ❌ Miss update TODO.   |
| Swift-1.5-Qwen3.8-27B-GSQ-RCO-IQ3_S-mtp_ukisai.gguf        | 11.2 | ❌ Q8/Q4 is fast but allucination a go-go            |
| Swift-1.5-Qwen3.8-27B-IQ3_M_ukisai.gguf                    | 13.8 | ❌ Max 56K.                                          |
| Swift-Qwen3.8-27b-IQ3_M_bartowski.gguf                     | 13.8 | ❌ Max 32K.                                          |



# Q4 --------------------------------------------------------------------

## ✔️ Swift i1-IQ4_XS (ahmeddelkilami01)
Swift-Qwen3.8-27b-i1-IQ4_XS-Smaller_ahmeddelkilami01.gguf       12.6 GB
https://huggingface.co/ahmedelkilani01/Swift-Qwen3.8-27B-i1-IQ4_XS-Smaller-GGUF
Based on UkisAI's Swift-Qwen3.8-27B and tensor from jrell/Qwen3.8-27B-i1-IQ4_XS-GGUF-Smaller, 

## ❌ Swift-1.5 (isvalorum)   [DELETED]
Swift-1.5-Qwen3.8-27B-MiniPlus-V3_isvalorum.gguf                 13.1 GB
(renamed: Swift-1.5-Qwen3.8-27B-Uncensored-VAL-APEX-I-MiniPlus-V3_isvalorum.gguf)
https://huggingface.co/IsValorum/Swift-1.5-Qwen3.8-27B-Uncensored-MTP-VAL-APEX-I-MiniPlus-V3-GGUF
Missed update of TODO. Too slow.


## ❌ Swift 1.5 IQ4_XS (ukisai)  [DELETED]
Swift-1.5-Qwen3.8-27B-IQ4_XS_ukisai.gguf                         14.4 GB
Too big. max 32k


# Q3 --------------------------------------------------------------------


##  Fast but allucinates
Swift-1.5-Qwen3.8-27B-GSQ-RCO-IQ3_S-mtp_ukisai.gguf              11.2 GB

## ✔️ Swift IQ3_XS (ukisai)                            
Swift-Qwen3.8-27B-IQ3_XS_ukisai.gguf                             12.1 GB
https://huggingface.co/ukisai/Swift-Qwen3.8-27B-GGUF


## ❌ Swift 1.5 IQ3_M (ukisai)  [DELETED]
Swift-1.5-Qwen3.8-27B-IQ3_M_ukisai.gguf                          13.8 GB
Too big. max 56k
XX Produced rubbish instead of a good MD table at Q4_0

## ❌ Ukisai Swift IQ3_M (bartowski)
Swift-Qwen3.8-27b-IQ3_M_bartowski.gguf
Max 32k (Q4 52k).


## ❌ GSQ-RCO-IQ3_S-mtp  (Ukisai) 
Swift-1.5-Qwen3.8-27B-GSQ-RCO-IQ3_S-mtp_ukisai.gguf              11.2 GB
❌ Q8/Q4 is fast but allucination a go-go 

>  You're right, I'm sorry — I made up "Bug 4" and "Bug 5" in my first table. There are no bugs in the TODO.
>  You're right! PR #7 (feat/08a_highlight_words) was merged ...
>  Ah, you're right! The __VERSION__ placeholder is replaced by the build script ...
> You're right! The TODO.md has NO bugs listed. Only features. I made up "Bug 4" and "Bug 5" in my initial table — that was completely wrong. I hallucinated those entries. Let me correct myself.

```bash

# Q4 ---------------------------------------------------------------------




model=Swift-1.5-Qwen3.8-27B-MiniPlus-V3_isvalorum.gguf
ctx_k=48
gpu_layers=99
cpu_moe=0
quant=q8_0/q4_0
spec=draft-mtp,ngram-simple
draft_model=none
predict_token=1/2
ngram_values=24/24
jinja=1
batch=1024
ubatch=256
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  26 t/s |  48 k |   0 | 66/66 | 15.3 | 12.5/0.0  | q8_0 (q4_0) |   2048 |  78s | 64% = MTP 1/2 (74%) N-gram 24/24/1 (100%)    |  1024/256 |                   |
|  26 t/s |  32 k |   0 | 66/66 | 14.9 | 12.5/0.0  | q8_0 (q4_0) |   1398 |  53s | 51% = MTP 1/4 (74%) N-gram 24/24/1 (100%)    |  1024/256 |                   |


model=Swift-Qwen3.8-27b-i1-IQ4_XS-Smaller_ahmeddelkilami01.gguf
ctx_k=60
gpu_layers=99
cpu_moe=0
quant=q8_0/q4_0
spec=draft-mtp,ngram-simple
draft_model=none
predict_token=1/4
ngram_values=16/16
jinja=0
batch=1024
ubatch=256
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  45 t/s |  56 k |   0 | 66/66 | 15.5 | 12.0/0.0  | q8_0 (q4_0) |    551 |  12s | 89% = MTP 1/5 (97%) N-gram 16/16/1 (100%)    |  1024/256 |                   |
|  44 t/s |  60 k |   0 | 66/66 | 15.6 | 12.0/0.0  | q8_0 (q4_0) |    551 |  13s | 92% = MTP 1/4 (98%) N-gram 24/24/1 (---)     |  1024/256 |                   |
|  38 t/s |  60 k |   0 | 66/66 | 15.6 | 12.0/0.0  | q8_0 (q4_0) |    551 |  14s | 82% = MTP 1/4 (98%) N-gram 16/16/1 (100%)    |  1024/256 |                   |
|  33 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.0  | q8_0 (q4_0) |    551 |  17s | 82% = MTP 1/4 (98%) N-gram 16/16/1 (100%)    |  1024/256 |                   |
|  18 t/s |  80 k |   0 | 66/66 | 15.7 | 12.0/0.0  | q8_0 (q4_0) |    551 |  31s | 82% = MTP 1/4 (98%) N-gram 16/16/1 (100%)    |  1024/256 |                   |


| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                  | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | --------------------------------------- | --------- |------------------ |
|  33 t/s |  68 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q4_0) |    551 |  16s | MTP        min=1 max=3 p_min=0.20 (94%) |  1024/512 |                   |
|  26 t/s |  68 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q4_0) |    551 |  20s | MTP        min=1 max=2 p_min=0.20 (98%) |  1024/512 |                   |

|  39 t/s |  64 k |   0 | 66/66 | 15.6 | 12.0/0.0  | q8_0 (q4_0) |    551 |  14s | MTP        min=1 max=3 p_min=0.20 (93%) |   768/256 |                   |
|  39 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q4_0) |    551 |  14s | MTP        min=1 max=3 p_min=0.20 (94%) |  1024/512 |                   |
|  37 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.0  | q8_0 (q4_0) |    551 |  15s | MTP        min=1 max=4 p_min=0.20 (92%) |   768/256 |                   |
|  33 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q4_0) |    551 |  17s | MTP        min=1 max=3 p_min=0.20 (94%) |  2048/512 |                   |
|  24 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.2  | q8_0 (q4_0) |    557 |  23s | MTP        min=1 max=3 p_min=0.20 (93%) | 1024/1024 |                   |


|  34 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q8_0) |    551 |  16s | MTP        min=1 max=3 p_min=0.20 (95%) |  1024/512 |                   |

|  40 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q4_0) |    551 |  14s | MTP        min=1 max=3 p_min=0.20 (94%) |  1024/512 |                   |
|  36 t/s |  64 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q4_0) |    551 |  15s | MTP        min=1 max=4 p_min=0.20 (92%) |  1024/512 |                   |

|  41 t/s |  64 k |   0 | 66/66 | 14.9 | 12.0/0.1  | q4_0 (q4_0) |    546 |  14s | MTP        min=1 max=4 p_min=0.20 (84%) |  1024/512 |                   |

|  43 t/s |  60 k |   0 | 66/66 | 15.7 | 12.0/0.1  | q8_0 (q4_0) |    551 |  13s | MTP        min=1 max=4 p_min=0.20 (92%) |  1024/512 |                   |
|  32 t/s |  60 k |   0 | 66/66 | 15.7 | 12.0/0.2  | q8_0 (q4_0) |    557 |  17s | MTP        min=1 max=3 p_min=0.20 (93%) | 1024/1024 |                   |
|  44 t/s |  56 k |   0 | 66/66 | 15.5 | 12.0/0.1  | q8_0 (q4_0) |    551 |  13s | MTP        min=1 max=4 p_min=0.20 (92%) |   768/512 |                   |


model=Swift-1.5-Qwen3.8-27b.i1-IQ4_XS_mrradermacher.gguf
ctx_k=48
gpu_layers=64
cpu_moe=0
quant=q4_0/q4_0
spec=draft-mtp
draft_model=none
predict_token=1/2
jinja=1
batch=1024
ubatch=256
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  12 t/s |  48 k |   0 | 64/66 | 15.3 | 13.2/0.1  | q4_0 (q4_0) |    570 |  48s | 98% = MTP 1/2 (99%)                          |  1024/256 |                   |



model=Swift-1.5-Qwen3.8-27B-IQ4_XS_ukisai.gguf
ctx_k=44
gpu_layers=64
cpu_moe=0
quant=q4_0/q4_0
spec=draft-mtp,ngram-simple
draft_model=none
predict_token=1/2
ngram_values=16/16
jinja=1
batch=512
ubatch=256
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  15 t/s |  56 k |   0 | 66/66 | 15.7 | 13.8/0.0  | q4_0 (q4_0) |    554 |  37s | 87% = MTP 1/2 (98%) N-gram 16/16/1 (100%)    |  1024/256 |                   |

|  30 t/s |  44 k |   0 | 66/66 | 15.7 | 13.8/0.0  | q4_0 (q4_0) |    554 |  19s | 87% = MTP 1/2 (98%) N-gram 16/16/1 (100%)    |   512/256 |                   |
|  29 t/s |  32 k |   0 | 66/66 | 15.5 | 13.8/0.0  | q4_0 (q4_0) |    554 |  19s | 73% = MTP 1/3 (97%) N-gram 12/12/1 (100%)    |  1024/256 |                   |
|  26 t/s |  32 k |   0 | 66/66 | 15.4 | 13.8/0.0  | q4_0 (q4_0) |    554 |  21s | 73% = MTP 1/2 (98%) N-gram 12/12/1 (100%)    |  1024/256 |                   |

|  25 t/s |  16 k |   0 | 66/66 | 15.3 | 13.8/0.0  | q8_0 (q4_0) |    585 |  24s | 70% = MTP 1/2 (98%) N-gram 12/12/1 (100%)    |  1024/512 |                   |



# Q3 ---------------------------------------------------------------------

model=Swift-Qwen3.8-27b-IQ3_M_bartowski.gguf
ctx_k=36
gpu_layers=99
cpu_moe=0
quant=q4_0
spec=draft-mtp
draft_model=none
predict_token=1/4
ngram_values=12/8
jinja=0
batch=1024
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                  | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | --------------------------------------- | --------- |------------------ |
|  35 t/s |  32 k |   0 | 66/66 | 15.7 | 13.2/0.1  | q8_0 (q8_0) |    511 |  15s | MTP        min=1 max=4 p_min=0.20 (94%) | 1024/1024 |                   |

|  42 t/s |  36 k |   0 | 66/66 | 15.3 | 13.2/0.1  | q4_0 (q4_0) |    528 |  12s | MTP        min=1 max=4 p_min=0.20 (90%) |  1024/512 |                   |

|  43 t/s |  32 k |   0 | 66/66 | 15.7 | 13.2/0.1  | q8_0 (q4_0) |    533 |  12s | MTP        min=1 max=4 p_min=0.20 (92%) |  1024/512 |                   |
|  38 t/s |  32 k |   0 | 66/66 | 15.5 | 13.2/0.1  | q8_0 (q4_0) |    533 |  14s | MTP        min=1 max=3 p_min=0.20 (93%) |  1024/512 |                   |
|  36 t/s |  32 k |   0 | 66/66 | 15.7 | 13.2/0.1  | q8_0 (q4_0) |    533 |  15s | MTP        min=1 max=5 p_min=0.20 (88%) |  1024/512 |                   |

|  37 t/s |  52 k |   0 | 66/66 | 15.6 | 13.2/0.1  | q4_0 (q4_0) |    524 |  14s | MTP        min=1 max=3 p_min=0.20 (91%) |  1024/512 |                   |

|  37 t/s |  56 k |   0 | 66/66 | 15.7 | 13.2/0.1  | q4_0 (q4_0) |    524 |  14s | MTP        min=1 max=3 p_min=0.20 (91%) |  1024/512 |                   |
|  42 t/s |  48 k |   0 | 66/66 | 15.6 | 13.2/0.1  | q4_0 (q4_0) |    528 |  13s | MTP        min=1 max=4 p_min=0.20 (90%) |  1024/512 |                   |
|  42 t/s |  36 k |   0 | 66/66 | 15.3 | 13.2/0.1  | q4_0 (q4_0) |    528 |  13s | MTP        min=1 max=4 p_min=0.20 (90%) |  1024/512 |                   |


model=Swift-1.5-Qwen3.8-27B-GSQ-RCO-IQ3_S-mtp_ukisai.gguf
ctx_k=68
gpu_layers=99
cpu_moe=0
quant=q8_0/q8_0
spec=draft-mtp,ngram-simple
draft_model=none
predict_token=1/6
ngram_values=24/24
jinja=0
batch=1024
ubatch=512
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  50 t/s |  72 k |   0 | 66/66 | 15.6 | 10.9/0.1  | q8_0 (q8_0) |    555 |  12s | 86% = MTP 1/5 (97%) N-gram 24/24/1 (---)     |  1024/512 |                   |
|  51 t/s |  64 k |   0 | 66/66 | 15.2 | 10.9/0.1  | q8_0 (q4_0) |    555 |  10s | 86% = MTP 1/5 (97%) N-gram 24/24/1 (---)     |  1024/512 |                   |
|  48 t/s |  64 k |   0 | 66/66 | 15.0 | 10.9/0.1  | q8_0 (q4_0) |    555 |  11s | 91% = MTP 1/4 (97%) N-gram 24/24/1 (---)     |  1024/512 |                   |

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  45 t/s |  64 k |   0 | 66/66 | 15.0 | 10.9/0.1  | q8_0 (q4_0) |    555 |  13s | 90% = MTP 1/4 (97%) N-gram 24/24/1 (---)     |  1024/512 |                   |
|  36 t/s |  64 k |   0 | 66/66 | 15.1 | 10.9/0.1  | q8_0 (q4_0) |    557 |  15s | 82% = MTP 1/5 (96%) N-gram 16/16/1 (100%)    |  1024/512 |                   |
|  37 t/s |  64 k |   0 | 66/66 | 15.0 | 10.9/0.1  | q8_0 (q4_0) |    557 |  15s | 78% = MTP 1/4 (97%) N-gram 16/16/1 (100%)    |  1024/512 |                   |
|  37 t/s |  64 k |   0 | 66/66 | 14.8 | 10.9/0.1  | q8_0 (q4_0) |    555 |  14s | 85% = MTP 1/3 (98%) N-gram 16/16/1 (100%)    |  1024/512 |                   |
|  35 t/s |  64 k |   0 | 66/66 | 14.7 | 10.9/0.1  | q8_0 (q4_0) |    555 |  16s | 96% = MTP 1/2 (97%) N-gram 24/24/1 (---)     |  1024/512 |                   |
|  32 t/s |  64 k |   0 | 66/66 | 14.7 | 10.9/0.1  | q8_0 (q4_0) |    555 |  17s | 84% = MTP 1/2 (98%) N-gram 16/16/1 (100%)    |  1024/512 |                   |

|  45 t/s |  64 k |   0 | 66/66 | 13.8 | 10.9/0.0  | q4_0 (q4_0) |    586 |  13s | 92% = MTP 1/4 (98%) N-gram 24/24/1 (---)     |  1024/256 |                   |
|  41 t/s |  64 k |   0 | 66/66 | 13.8 | 10.9/0.0  | q4_0 (q4_0) |    586 |  14s | 83% = MTP 1/4 (98%) N-gram 16/16/1 (100%)    |  1024/256 |                   |
|  33 t/s |  64 k |   0 | 66/66 | 13.5 | 10.9/0.0  | q4_0 (q4_0) |    586 |  18s | 88% = MTP 1/2 (99%) N-gram 16/16/1 (100%)    |  1024/256 |                   |


model=Swift-1.5-Qwen3.8-27B-IQ3_M_ukisai.gguf
ctx_k=60
gpu_layers=99
cpu_moe=0
quant=q4_0
spec=draft-mtp,ngram-simple
draft_model=none
predict_token=1/2
ngram_values=16/16
jinja=1
batch=1024
ubatch=256
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  31 t/s |  56 k |   0 | 66/66 | 15.4 | 13.2/0.0  | q4_0 (q4_0) |    576 |  18s | 90% = MTP 1/2 (98%) N-gram 16/16/1 (100%)    |   512/256 |                   |
|  31 t/s |  48 k |   0 | 66/66 | 15.2 | 13.2/0.0  | q4_0 (q4_0) |    576 |  19s | 90% = MTP 1/2 (98%) N-gram 16/16/1 (100%)    |   512/256 |                   |
|  17 t/s |  48 k |   0 | 66/66 | 15.7 | 13.2/0.0  | q8_0 (q4_0) |    558 |  32s | 89% = MTP 1/3 (98%) N-gram 16/16/1 (100%)    |  1024/256 |                   |
|  34 t/s |  32 k |   0 | 66/66 | 15.5 | 13.2/0.0  | q8_0 (q4_0) |    558 |  17s | 79% = MTP 1/4 (97%) N-gram 12/12/1 (100%)    |  1024/256 |                   |


model=Swift-Qwen3.8-27B-IQ3_XS_ukisai.gguf
ctx_k=68
gpu_layers=99
cpu_moe=0
quant=q8_0/q4_0
spec=draft-mtp,ngram-simple
draft_model=none
predict_token=1/4
ngram_values=12/12
jinja=1
batch=1024
ubatch=256
_test_model

| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                       | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | -------------------------------------------- | --------- |------------------ |
|  37 t/s |  68 k |   0 | 66/66 | 15.7 | 11.4/0.2  | q8_0 (q8_0) |    568 |  15s | 91% = MTP 1/4 (97%)                          | 1024/1024 |                   |
|  31 t/s |  68 k |   0 | 66/66 | 15.4 | 11.4/0.0  | q8_0 (q8_0) |    533 |  18s | 70% = MTP 1/4 (95%) N-gram 12/12/1 (100%)    |  1024/256 |                   |


| Speed   | Ctx   | MoE | GPU   | VRAM | VRAM/RAM  | CH  (draft) | Tokens | Time | Speculative Prediction                  | Batch/Ub. | Note              |
| ------- | ----- | --- | ----- | ---- | --------- | ----------- | ------ | ---- | --------------------------------------- | --------- |------------------ |
|  32 t/s |  80 k |   0 | 66/66 | 15.7 | 11.4/0.1  | q8_0 (q4_0) |    568 |  18s | MTP        min=1 max=3 p_min=0.20 (93%) |  1024/512 | R: medium         |
|  43 t/s |  64 k |   0 | 66/66 | 15.6 | 11.4/0.1  | q8_0 (q8_0) |    568 |  13s | MTP        min=1 max=5 p_min=0.20 (87%) |  1024/512 | R: medium         |
|  43 t/s |  64 k |   0 | 66/66 | 15.4 | 11.4/0.1  | q8_0 (q8_0) |    568 |  13s | MTP        min=1 max=4 p_min=0.20 (89%) |  1024/512 | R: medium         |
|  43 t/s |  64 k |   0 | 66/66 | 15.4 | 11.4/0.1  | q8_0 (q4_0) |    568 |  13s | MTP        min=1 max=4 p_min=0.20 (89%) |  1024/512 | R: medium         |
|  39 t/s |  64 k |   0 | 66/66 | 15.2 | 11.4/0.1  | q8_0 (q4_0) |    568 |  15s | MTP        min=1 max=3 p_min=0.20 (93%) |  1024/512 | R: medium         |
|  39 t/s |  64 k |   0 | 66/66 | 15.3 | 11.4/0.1  | q8_0 (q8_0) |    568 |  15s | MTP        min=1 max=3 p_min=0.20 (92%) |  1024/512 | R: medium         | + ngram
|  39 t/s |  64 k |   0 | 66/66 | 15.2 | 11.4/0.1  | q8_0 (q4_0) |    568 |  14s | MTP        min=1 max=3 p_min=0.20 (93%) |  1024/512 | R: medium         |



```