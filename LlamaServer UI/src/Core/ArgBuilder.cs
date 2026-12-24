namespace LlamaServerCore;

public sealed class ArgBuildException : Exception
{
    public ArgBuildException(string message) : base(message) { }
}

// Builds the llama-server.exe argument list matching the production launch script.
// The contract test (ArgBuilderContractTests.fs) runs scripts/start_server_prod.sh
// with --dry-run and compares the result, so a flag changed on one side fails the tests.
public static class ServerArgs
{
    // Values from scripts/common.sh and scripts/server_common.sh.
    // The model file name picks the sampling preset, so FixedArgs takes it.
    public static IReadOnlyList<string> FixedArgs(int port, string modelFile) => new[]
    {
        "--host", "127.0.0.1",
        "--port", port.ToString(),
        "--cors-origins", "http://host.docker.internal:8001",
        "--seed", "1",
        "--parallel", "1",
        "--prio", "3",
        "--n-cpu-ffn", "0",
        "--flash-attn", "on",
        "--kv-unified",
        "--load-mode", "mmap",
        "--fit", "off",
        "--no-mmproj",
        "--agent",
        "--cache-reuse", "64",
        "--ctx-checkpoints", "4",
        "--checkpoint-min-step", "4096",
    }
    .Concat(SamplingArgs(modelFile))
    .Concat(new[]
    {
        "--log-verbosity", "4",
        "--samplers", "penalties;dry;top_k;top_p;min_p;temperature",
        "--repeat-last-n", "512",
        "--reasoning-preserve",
        "--reasoning", "on",
        "--reasoning-effort", "medium",
        "--reasoning-budget", "4096",
        "--reasoning-budget-message", ReasoningBudgetMessage,
        "--chat-template-kwargs", "{\"reasoning_effort\": \"medium\"}",
    })
    .ToList();

    // Sampling values by model family, same preset list as apply_model_sampling() in scripts/server_common.sh.
    // The GGUF file name picks the preset.
    private static IReadOnlyList<string> SamplingArgs(string modelFile)
    {
        if (modelFile.Contains("Swift"))
            return new[] { "--temperature", "1", "--top-k", "20", "--top-p", "0.95", "--min-p", "0", "--spec-draft-p-min", "0.0", "--repeat-penalty", "1.0" };
        if (modelFile.Contains("LFM"))
            return new[] { "--temperature", "0.1", "--top-k", "50", "--top-p", "0.85", "--min-p", "0.02", "--spec-draft-p-min", "0.2", "--repeat-penalty", "1.05" };
        // Qwen3.8-27B (Unsloth) recommended values, thinking mode
        if (modelFile.Contains("Qwen3.8-27B"))
            return new[] { "--temperature", "1.0", "--top-k", "20", "--top-p", "0.95", "--min-p", "0.0", "--spec-draft-p-min", "0.4", "--repeat-penalty", "1.0", "--presence-penalty", "0.0" };
        // not used yet: no Qwen4-35B-A3B model in models_config.yaml and no sampling values measured
        return new[] { "--temperature", "0.3", "--top-k", "20", "--top-p", "0.85", "--min-p", "0.02", "--spec-draft-p-min", "0.4", "--repeat-penalty", "1.10" };
    }

    private const string ReasoningBudgetMessage =
        "... Considering the limited time by the user, I have to give the solution based on the thinking directly now.";

    public static IReadOnlyList<string> Build(string modelId, int port, ModelConfig modelConfig, string ggufFolder)
    {
        var args = new List<string>(FixedArgs(port, modelConfig.File));

        if (string.IsNullOrEmpty(modelConfig.Quant))
            throw new ArgBuildException("Variable \"quant\" is missing!");

        // quant: before '/' = k/v cache type, after '/' = draft k/v cache type (same if absent)
        var slash = modelConfig.Quant.IndexOf('/');
        var cacheTypeKv = slash >= 0 ? modelConfig.Quant[..slash] : modelConfig.Quant;
        var cacheTypeDraftKv = slash >= 0 ? modelConfig.Quant[(slash + 1)..] : modelConfig.Quant;

        args.AddRange(new[]
        {
            "--cache-type-k", cacheTypeKv,
            "--cache-type-v", cacheTypeKv,
            "--cache-type-k-draft", cacheTypeDraftKv,
            "--cache-type-v-draft", cacheTypeDraftKv,
        });

        if (string.IsNullOrEmpty(modelConfig.SpecType))
            throw new ArgBuildException("Variable \"spec_type\" is missing!");

        var specType = modelConfig.SpecType;

        var modelFile = Path.Combine(ggufFolder, modelConfig.File);
        args.Add("--model");
        args.Add(modelFile);
        args.Add("--alias");
        args.Add(!string.IsNullOrEmpty(modelConfig.Alias) ? modelConfig.Alias! : modelId);
        args.Add("--ctx-size");
        args.Add((modelConfig.CtxK * 1024).ToString());
        args.Add("--n-gpu-layers");
        args.Add(modelConfig.GpuLayers.ToString());
        args.Add("--n-cpu-moe");
        args.Add(modelConfig.CpuMoe.ToString());
        args.Add("--batch-size");
        args.Add(modelConfig.Batch.ToString());
        args.Add("--ubatch-size");
        args.Add(modelConfig.UBatch.ToString());

        if (specType != "none")
        {
            args.Add("--spec-type");
            args.Add(specType);
        }

        // Disable RAM "cache" if no MoE or GPU offloading
        if (modelConfig.CpuMoe != 0 || modelConfig.GpuLayers != 99)
            args.AddRange(new[] { "--cache-ram", "4096" });
        else
            args.AddRange(new[] { "--cache-ram", "2048" });

        if (specType.Contains("draft-simple") || specType.Contains("draft-mtp") || specType.Contains("draft-dflash"))
        {
            RequireArg(args, modelConfig.SpecDraftNMin, "spec_draft_n_min", "--spec-draft-n-min");
            RequireArg(args, modelConfig.SpecDraftNMax, "spec_draft_n_max", "--spec-draft-n-max");
        }

        // TODO: the script accepts ubatch "auto"/0/-1 as batch/2 and falls back
        // to spec_draft_n_min/max when the ngram sizes are missing. ArgBuilder does not handle that yet.
        if (specType.Contains("ngram-simple"))
        {
            RequireArg(args, modelConfig.SpecNgramSimpleSizeN, "spec_ngram_simple_size_n", "--spec-ngram-simple-size-n");
            RequireArg(args, modelConfig.SpecNgramSimpleSizeM, "spec_ngram_simple_size_m", "--spec-ngram-simple-size-m");
            RequireArg(args, modelConfig.SpecNgramSimpleMinHits, "spec_ngram_simple_min_hits", "--spec-ngram-simple-min-hits");
        }

        // EXPERIMENTAL: ngram-mod (hardcoded defaults)
        if (specType.Contains("ngram-mod"))
        {
            args.AddRange(new[]
            {
                "--spec-ngram-mod-n-match", "24",
                "--spec-ngram-mod-n-min", "8",
                "--spec-ngram-mod-n-max", "32",
            });
        }

        var draftModel = modelConfig.DraftModel;
        var hasDraftModel = !string.IsNullOrEmpty(draftModel) && draftModel != "none";
        if (specType.Contains("draft-dflash") && !hasDraftModel)
            throw new ArgBuildException("Variable \"draft_model\" is missing!");

        if (hasDraftModel)
        {
            args.Add("--spec-draft-model");
            args.Add(Path.Combine(ggufFolder, draftModel!));
        }

        // ple: extra GGUF shard with the per-layer embeddings, loaded with --ple
        var ple = modelConfig.Ple;
        if (!string.IsNullOrEmpty(ple) && ple != "none")
        {
            var plePath = File.Exists(ple) ? ple : Path.Combine(ggufFolder, ple);
            if (!File.Exists(plePath))
                throw new ArgBuildException($"PLE (extra GGUF shard) file \"{ple}\" not found");
            args.Add("--ple");
            args.Add(plePath);
        }

        // override_tensor: tensor name pattern and device, for example "per_layer_token_embd=CPU".
        // It keeps the Qwen4 engram table out of the VRAM.
        var overrideTensor = modelConfig.OverrideTensor;
        if (!string.IsNullOrEmpty(overrideTensor) && overrideTensor != "none")
        {
            args.Add("--override-tensor");
            args.Add(overrideTensor);
        }

        // lazy_mode: "on", "auto" or "off". It reads big tensors from disk on demand.
        if (!string.IsNullOrEmpty(modelConfig.LazyMode))
        {
            args.Add("--lazy-mode");
            args.Add(modelConfig.LazyMode!);
        }

        // jinja: empty or "0" leaves the engine off, "1" enables it, any other value is a
        // chat template file inside the GGUF folder used by the engine.
        var jinja = modelConfig.Jinja;
        if (!string.IsNullOrEmpty(jinja) && jinja != "0")
        {
            args.Add("--jinja");
            if (jinja != "1")
            {
                var templatePath = File.Exists(jinja) ? jinja : Path.Combine(ggufFolder, jinja);
                if (!File.Exists(templatePath))
                    throw new ArgBuildException($"Chat template file \"{jinja}\" not found");
                args.Add("--chat-template-file");
                args.Add(templatePath);
            }
        }

        return args;
    }

    private static void RequireArg(List<string> args, int? value, string varName, string argName)
    {
        if (value is null)
            throw new ArgBuildException($"Argument \"{varName}\" is missing!");
        args.Add(argName);
        args.Add(value.ToString());
    }
}
