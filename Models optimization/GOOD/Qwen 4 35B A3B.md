# Qwen 4 35B A3B

| File                                                    | GB   | Result                                  |
| ------------------------------------------------------- | ---- | --------------------------------------- |
| Qwen4-35B-A3B-UD-IQ2_XXS_jfish123.gguf                  | 11.0 | ✔️ Really Good but only 64k             |
| + pre: Qwen4-35B-A3B-engram-IQ4_NL_jfish123.gguf        | 10.7 |                                         |



```bash

model=Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf
ple=Qwen4-35B-A3B-engram-IQ4_NL.gguf
ctx_k=64
gpu_layers=99
cpu_moe=0
quant=q4_0
spec=none
draft_model=none
predict_token=1/2
ngam_values=16/16
jinja=chat_template.jinja
batch=1024
ubatch=512
_test_model


```

