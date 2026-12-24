using System.Text.Json.Serialization;

namespace LlamaServerCore;

// One entry of the .models map in models_config.yaml.
// Non-nullable properties are mandatory keys (the launch script uses them
// unconditionally); nullable ones are optional (defaulted or applied only
// to some spec types).
public sealed class ModelConfig
{
    public string File { get; set; } = "";
    public int CtxK { get; set; }
    public int GpuLayers { get; set; }
    public int CpuMoe { get; set; }
    public int Batch { get; set; }
    // The YAML key is "ubatch"; SnakeCaseLower would turn UBatch into "u_batch".
    [JsonPropertyName("ubatch")] public int UBatch { get; set; }
    public string Quant { get; set; } = "";
    public string SpecType { get; set; } = "";
    public string? Alias { get; set; }
    public int? SpecDraftNMin { get; set; }
    public int? SpecDraftNMax { get; set; }
    public int? SpecNgramSimpleSizeN { get; set; }
    public int? SpecNgramSimpleSizeM { get; set; }
    public int? SpecNgramSimpleMinHits { get; set; }
    public string? DraftModel { get; set; }
    public string? Ple { get; set; }
    // "jinja" is a string: "0"/"1" switch the template engine, a file name is a chat template file.
    public string? Jinja { get; set; }
    public int? QwenReasoningEffortMedium { get; set; }
}
