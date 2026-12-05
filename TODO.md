# TODO

## Backlog

- Feature 8 | Unify the llama-server call of test and prod calls
  ```
   Unify llama-server arg building between server_common.sh:start_server() and start_server_prod.sh:start_server().

   CONTEXT:
   - Two complete duplicate implementations exist. start_server_prod.sh has its own TODO comment confirming this.
   - Duplicated: base flags (~20), model sampling block (Swift/LFM/general), speculative handling, cache-type extraction, cache-reuse logic, launch command.
   - _test_model() in Models optimization/*.md calls start_server with 10 positional args ($model $ctx_k $gpu_layers $cpu_moe $spec $draft_model $predict_token $jinja $batch $ubatch) but current signature
 expects quant at $5 — this is Bug 19, fix together.

   PLAN:
   - [ ] Fix start_server() param alignment so positional args match _test_model callers (partial Bug 19)
   - [ ] Extract helpers: build_base_args(), apply_model_sampling(), apply_speculative_args(), extract_cache_types()
   - [ ] Refactor start_server() to use helpers; keep positional interface for backward compat
   - [ ] Slim start_server_prod.sh: load YAML → set vars → delegate to unified start_server; delete duplicate args block
   - [ ] Verify test_models_common.sh print_test_call still works

   NOTES:
   - Primary files: scripts/server_common.sh, scripts/start_server_prod.sh
   - Other script files may also need updates if shared interfaces change (e.g. common.sh, test_models_common.sh)
   - Keep Small Steps Protocol: max 10 files / 500 lines per commit
   - Net line reduction expected via deduplication
   - No behavior change for prod menu/select flow
   - models_config.yaml keys map directly to variables used by start_server
  ``` 

### Scripts robustness

- Bug 18 | curl health poll has no timeout
  A server that accepts the connection but hangs blocks the wait loop past the 180 s budget.
  Add `--max-time 2 --connect-timeout 1` in `is_server_healthy()` (scripts/server_common.sh).

- Bug 19 | start_server() reads `$1` but validates the global `$model`
  scripts/server_common.sh:81 reads `local model_file="$1"` and line 96 validates the global `$model`; it works only because every caller happens to set that global. Align the parameter handling.

- Feature 15 | Fail fast on any fatal startup exit (generalizes the Bug 1 fix)
  The Bug 1 fix detects one log pattern; port already in use, missing DLL, CUDA init failure or a bad draft model still wait 180 s.
  Detect the process death (PID file / tasklist) instead of pattern-matching the log.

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

## Done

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
