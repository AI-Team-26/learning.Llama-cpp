# TODO

## Backlog

### llama.cpp server API (untapped endpoints)

- Feature 23 | Test FIM / /infill (coding assistant use case)
  Only chat-completions is benchmarked today; /infill (+ --spm-infill) is the IDE completion mode this project exists for.

- Feature 24 | Test structured output (GBNF grammar / json_schema)
  Tool support is detected but constrained decoding is untested; needed for reliable tool calls and JSON answers.

### Qwen4 35B models

- Feature 29.1 | Re-measure Qwen4 35B models with `-ot per_layer_token_embd=CPU` and `--lazy-mode auto`
  The flags now exist in `scripts/server_common.sh`, `models_config.yaml` and `ArgBuilder`.
  Measure speed and VRAM again and update `Models optimization/GOOD/Qwen 4 35B A3B.md`.
  Also check that a small IQ4_NL engram shard can replace the 21.76 GB Q8_0 one.


## Done

- [feat/55_feature29_ot_lazy_mode] Feature 29 — new optional YAML keys `override_tensor` and `lazy_mode` add `--override-tensor` and `--lazy-mode` to the server call; bug 31 — typo in `models_config.yaml` broke the contract test

- [dropped] Feature 18 — /props only exposes n_ctx and n_ctx_train of the 9 values extract_info_from_server_log() reads; the rest must stay on the log

- [feat/49_feature25_qwen38_sampling] Feature 25 — Qwen3.8-27B sampling preset (Unsloth thinking-mode values), `--presence-penalty` flag, and the same preset logic in ArgBuilder

- [feat/48_feature17_arg_contract_test] Feature 17 — `start_server_prod.sh --dry-run` prints the server args; a contract test compares them with ArgBuilder for every model and ArgBuilder was fixed to match the script
- [fix/47_bug29_generic_startup_error] Bug 29 — catch generic llama-server startup errors (invalid/malformed arguments, missing values) and fail fast instead of waiting for timeout
- [feat/15_fail_fast_on_process_death] Feature 15 — fail fast when the llama-server PID dies, for any exit reason; log patterns kept only as fallback when no PID is known

- [feat/44_feature8_unify_server_call] Feature 8 — prod server start delegates to the unified start_server(); Bug 19 global-model validation fixed (model param checked instead of `$model`)
- [feat/43_feature8_unify_server_call] Feature 8 follow-up — server flag building split into helpers; prod config path quoted; duplicated test script removed from slow README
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
- [feat/50_feature16_shell_ci] Feature 16 — CI job for shell scripts: shellcheck (-x), bash -n syntax check, conditional test runner; path filters split C# and shell jobs
- [feat/06_sharpyaml] Feature 6 — Llama Server UI: replace YamlDotNet with SharpYaml (SnakeCaseLower naming)
