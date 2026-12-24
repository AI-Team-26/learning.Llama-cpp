# TODO

## Backlog

### Scripts robustness

- Bug 19 (remainder) | old 10-arg `_test_model` snippets in some `Models optimization/*.md` notes
  The unified `start_server` keeps the 13-arg order (quant at $5). A few historical md snippets still use the old 10-arg order (spec at $5). Decide whether to update those snippets or leave them as historical notes. Needs alex-piccione's call.


- Feature 25 | Different temperature
  This is the suggested values for Qwen3.8 Unsloth models
  Thinking Mode: temperature=1.0, top_p=0.95, top_k=20, min_p=0.0, presence_penalty=0.0, repetition_penalty=1.0
  Instruct (or non-thinking) mode: temperature=0.7, top_p=0.80, top_k=20, min_p=0.0, presence_penalty=1.5, repetition_penalty=1.0

- Bug 29 - An unmanaged error calling llama-server is still leaving the UI hanging up for the max time:
  Log: error: invalid argument: --chat-template-kwargs{"reasoning-effort":"$"$QWEN-REASONING-EFFORT""}
  UI: 
    Waiting for llama-server to load model.............................................................. not ready after 180 seconds
    ❌ ERROR: Failed to start model
    error=Failed to start model

  Is not possible to catch any generic error?

### CI

- Feature 16 | CI job for the shell scripts (extends Feature 13)
  Linux job running shellcheck + `bash -n` + scripts/tests/\*.sh, with `paths:` filters so the C# build only runs for `LlamaServer UI/**` and this job only for `scripts/**`.

- Feature 17 | Contract test C# ArgBuilder vs start_server_prod.sh (extends Feature 8)
  Add a `--dry-run` that echoes the built args, then assert it matches ArgBuilder output, so the two implementations cannot drift.

### llama.cpp server API (untapped endpoints)

- Feature 18 | Use /props instead of parsing the server log
  GET /props returns n_ctx, model path, chat template and default sampling exactly; replace the regex scraping in extract_info_from_server_log() (scripts/server_common.sh).

- Feature 19 | Read speculative stats from /slots
  /slots is enabled by default; per-slot draft acceptance and ctx usage beat scraping `tg_3s`-style log lines (see Feature 7.2).

- Feature 20 | Enable --metrics and collect per-model VRAM/KV numbers
  Prometheus endpoint exposes predicted tokens/seconds and kv_cache_usage_ratio; removes the `created`-timestamp TPS arithmetic in scripts/test_models_common.sh.

- Feature 21 | Pre-flight context check with /tokenize
  20+ ctx_k variants in scripts/models_config.yaml and nothing verifies that a prompt (system + tools) fits; tokenize before the run and fail early.

- Feature 22 | Validate `jinja: 1` models with /apply-template
  Pre-flight render of the chat template per model, before launching a full run.

- Feature 23 | Test FIM / /infill (coding assistant use case)
  Only chat-completions is benchmarked today; /infill (+ --spm-infill) is the IDE completion mode this project exists for.

- Feature 24 | Test structured output (GBNF grammar / json_schema)
  Tool support is detected but constrained decoding is untested; needed for reliable tool calls and JSON answers.

### Qwen4 35B models

- Feature 29 | Qwen4 35B models need `-ot per_layer_token_embd=CPU` and `--lazy-mode auto`
  Models:
  - [Jfish123/Qwen4-35B-A3B-Smart-16GB-GGUF](https://huggingface.co/Jfish123/Qwen4-35B-A3B-Smart-16GB-GGUF) — 11.9 GB weights + 11.5 GB IQ4_NL engram
  - [tmiland/Qwen4-35B-A3B-REAP-GGUF](https://huggingface.co/tmiland/Qwen4-35B-A3B-REAP-GGUF) — REAP, 128 of 256 experts kept
  - [HauhauCS/Qwen4-35B-A3B-Uncensored-HauhauCS-Balanced](https://huggingface.co/HauhauCS/Qwen4-35B-A3B-Uncensored-HauhauCS-Balanced) — uncensored, engram at Q8_0 (21.76 GB)

  Every model ships the Qwen4 engram table (`per_layer_token_embd`) as a second GGUF shard, loaded with `--ple`.
  Without `-ot per_layer_token_embd=CPU` llama.cpp tries to keep that table on the GPU, so the model does not fit in 16 GB VRAM.
  `--lazy-mode auto` reads the rows of the table from disk on demand (it needs `--load-mode mmap`, which we already pass).
  It is the llama.cpp default: only tensors larger than 4 GiB are read lazily, so it costs little RAM. We pass it explicitly.
  The engram shard can be swapped: any Qwen4 engram table works, so a small IQ4_NL shard (11.5 GB) can replace the 21.76 GB Q8_0 one.
  Today none of these flags exist in `scripts/server_common.sh` (`start_server_unified`), `scripts/start_server_prod.sh` + `models_config.yaml`,
  or the UI (`LlamaServer UI/src/Core/ModelConfig.cs`, `ArgBuilder.cs`).
  Add two optional YAML keys, for example `override_tensor: per_layer_token_embd=CPU` and `lazy_mode: auto`.
  Then re-measure `Models optimization/GOOD/Qwen 4 35B A3B.md`.

## Done

- [feat/15_fail_fast_on_process_death] Feature 15 — fail fast when the llama-server PID dies, for any exit reason; log patterns kept only as fallback when no PID is known

- [feat/44_feature8_unify_server_call] Feature 8 — prod server start delegates to the unified start_server(); Bug 19 global-model validation fixed (model param checked instead of `$model`)
- [fix/42_bug30_shell_crash] Bug 30 — a failed server start no longer closes the user's shell (no errexit leak, no `exit` in sourced functions)
- [fix/41_bug26_unknown_architecture] Bug 26 — detect "unknown model architecture" errors and fail fast instead of waiting for timeout
- [feat/40_feature28_jinja_template_file] Feature 28 — `jinja` also accepts a chat template file inside `$GGUF_FOLDER` (`--chat-template-file`)
- [feat/39_feature27_ple_arg] Feature 27 — `--ple` (extra GGUF shard) supported in the prod and test server calls
- [fix/35_bug17_startup_timeout] Bug 17 — single `wait_for_server_ready()` with `SERVER_START_TIMEOUT_S`, log inspected on every tick
- [fix/36_bug15_printf_format] Bug 15 — printf format-string bugs: missing `\n`, dropped value in test_models_common.sh, %-unsafe debug.sh print
- [feat/25_1_update_llamacpp_extraction] Feature 25.1 — extract the downloaded llama.cpp and cudart zips into their own folders
- [feat/25_2_update_llamacpp_copy_dll] Feature 25.2 — copy cudart DLLs into the llama.cpp folder, then remove the cudart folder and archives
- [feat/25_3_update_llamacpp_copy_destination] Feature 25.3 — copy the prepared versioned llama.cpp build folder into the destination folder passed as an argument
- [feat/25_4_update_llamacpp_env_var] Feature 25.4 — set/replace the LLAMACPP env var with the new installed build folder
- [fix/34_bug14_upd_llamacpp_scrape_fallback] Bug 14 — UpdateLlamaCpp.py: drop GITHUB_TOKEN, CUDA_VERSION="12" const, no-API fallback scrapes real asset names
- [feat/06_sharpyaml] Feature 6 — Llama Server UI: replace YamlDotNet with SharpYaml (SnakeCaseLower naming)
