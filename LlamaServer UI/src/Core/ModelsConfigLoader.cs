using System.Text.Json;
using SharpYaml;

namespace LlamaServerCore;

public static class ModelsConfigLoader
{
    private static readonly YamlSerializerOptions Options = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower,
    };

    /// <summary>
    /// Parses the .models map of a models_config.yaml file.
    /// Unknown keys (note, pi_agent_model, ...) are ignored.
    /// </summary>
    public static IReadOnlyDictionary<string, ModelConfig> Load(string path)
    {
        if (!File.Exists(path))
            throw new FileNotFoundException($"Model config not found: '{path}'", path);

        try
        {
            var root = YamlSerializer.Deserialize<ModelsRoot>(File.ReadAllText(path), Options);
            return root?.Models ?? new Dictionary<string, ModelConfig>();
        }
        catch (YamlException ex)
        {
            throw new InvalidOperationException(
                $"Failed to parse '{path}': {ex.Message}", ex);
        }
    }

    private sealed class ModelsRoot
    {
        public Dictionary<string, ModelConfig>? Models { get; set; }
    }
}
