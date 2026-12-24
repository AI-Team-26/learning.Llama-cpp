module LlamaServerCore.Tests.ArgBuilderTests

open NUnit.Framework
open Swensen.Unquote
open LlamaServerCore

let generalSampling =
    [ "--temperature"; "0.3"
      "--top-k"; "20"
      "--top-p"; "0.85"
      "--min-p"; "0.02"
      "--spec-draft-p-min"; "0.4"
      "--repeat-penalty"; "1.10" ]

// Qwen3.8-27B (Unsloth) recommended values, thinking mode
let qwen38Sampling =
    [ "--temperature"; "1.0"
      "--top-k"; "20"
      "--top-p"; "0.95"
      "--min-p"; "0.0"
      "--spec-draft-p-min"; "0.4"
      "--repeat-penalty"; "1.0"
      "--presence-penalty"; "0.0" ]

let fixedArgs port sampling =
    [ "--host"; "127.0.0.1"
      "--port"; string port
      "--cors-origins"; "http://host.docker.internal:8001"
      "--seed"; "1"
      "--parallel"; "1"
      "--prio"; "3"
      "--n-cpu-ffn"; "0"
      "--flash-attn"; "on"
      "--kv-unified"
      "--load-mode"; "mmap"
      "--fit"; "off"
      "--no-mmproj"
      "--agent"
      "--cache-reuse"; "64"
      "--ctx-checkpoints"; "4"
      "--checkpoint-min-step"; "4096" ]
    @ sampling
    @ [ "--log-verbosity"; "4"
        "--samplers"; "penalties;dry;top_k;top_p;min_p;temperature"
        "--repeat-last-n"; "512"
        "--reasoning-preserve"
        "--reasoning"; "on"
        "--reasoning-effort"; "medium"
        "--reasoning-budget"; "4096"
        "--reasoning-budget-message"; "... Considering the limited time by the user, I have to give the solution based on the thinking directly now."
        "--chat-template-kwargs"; "{\"reasoning_effort\": \"medium\"}" ]

let expectArgError (f: unit -> unit) =
    Assert.Throws<ArgBuildException>(System.Action f)

[<Test>]
let ``draft-mtp model produces exact expected args`` () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "Qwen3.8-27B-abliterated-UD-IQ4_XS_huihui.gguf"
    modelConfig.CtxK <- 64
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 0
    modelConfig.Quant <- "q4_0"
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    modelConfig.SpecType <- "draft-mtp"
    modelConfig.SpecDraftNMin <- 1
    modelConfig.SpecDraftNMax <- 4
    modelConfig.Jinja <- "0"
    let expected =
        fixedArgs 8001 qwen38Sampling
        @ [ "--cache-type-k"; "q4_0"
            "--cache-type-v"; "q4_0"
            "--cache-type-k-draft"; "q4_0"
            "--cache-type-v-draft"; "q4_0"
            "--model"; System.IO.Path.Combine(@"L:\GGUF", "Qwen3.8-27B-abliterated-UD-IQ4_XS_huihui.gguf")
            // no alias in yaml -> falls back to model id
            "--alias"; "Qwen3.8-27B-abliterated-UD-IQ4_XS_huihui_64k"
            "--ctx-size"; "65536"
            "--n-gpu-layers"; "99"
            "--n-cpu-moe"; "0"
            "--batch-size"; "1024"
            "--ubatch-size"; "512"
            "--spec-type"; "draft-mtp"
            // cpu_moe == 0 and gpu_layers == 99 -> smaller cache ram
            "--cache-ram"; "2048"
            "--spec-draft-n-min"; "1"
            "--spec-draft-n-max"; "4" ]
    let actual = ServerArgs.Build("Qwen3.8-27B-abliterated-UD-IQ4_XS_huihui_64k", 8001, modelConfig, @"L:\GGUF") |> List.ofSeq
    test <@ actual = expected @>

[<Test>]
let ``ngram-simple model with all options produces exact expected args`` () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "some-model.gguf"
    modelConfig.Alias <- "my-alias"
    modelConfig.CtxK <- 128
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 7
    modelConfig.Quant <- "q8_0/q4_0"
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    modelConfig.SpecType <- "ngram-simple"
    modelConfig.SpecNgramSimpleSizeN <- 8
    modelConfig.SpecNgramSimpleSizeM <- 8
    modelConfig.SpecNgramSimpleMinHits <- 1
    modelConfig.DraftModel <- "mtp-draft.gguf"
    modelConfig.Jinja <- "1"
    let expected =
        fixedArgs 8001 generalSampling
        @ [ "--cache-type-k"; "q8_0"
            "--cache-type-v"; "q8_0"
            "--cache-type-k-draft"; "q4_0"
            "--cache-type-v-draft"; "q4_0"
            "--model"; System.IO.Path.Combine(@"L:\GGUF", "some-model.gguf")
            "--alias"; "my-alias"
            "--ctx-size"; "131072"
            "--n-gpu-layers"; "99"
            "--n-cpu-moe"; "7"
            "--batch-size"; "1024"
            "--ubatch-size"; "512"
            "--spec-type"; "ngram-simple"
            // cpu_moe != 0 -> cache ram enabled
            "--cache-ram"; "4096"
            "--spec-ngram-simple-size-n"; "8"
            "--spec-ngram-simple-size-m"; "8"
            "--spec-ngram-simple-min-hits"; "1"
            "--spec-draft-model"; System.IO.Path.Combine(@"L:\GGUF", "mtp-draft.gguf")
            "--jinja" ]
    let actual = ServerArgs.Build("model-id", 8001, modelConfig, @"L:\GGUF") |> List.ofSeq
    test <@ actual = expected @>

[<Test>]
let ``missing quant throws ArgBuildException`` () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "x.gguf"
    modelConfig.CtxK <- 64
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 0
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    modelConfig.SpecType <- "none"
    let ex = expectArgError (fun () -> ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> ignore)
    test <@ ex.Message.Contains "quant" @>

[<Test>]
let ``missing spec_type throws ArgBuildException`` () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "x.gguf"
    modelConfig.CtxK <- 64
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 0
    modelConfig.Quant <- "q4_0"
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    let ex = expectArgError (fun () -> ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> ignore)
    test <@ ex.Message.Contains "spec_type" @>

[<Test>]
let ``draft-dflash without draft model throws`` () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "x.gguf"
    modelConfig.CtxK <- 64
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 0
    modelConfig.Quant <- "q4_0"
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    modelConfig.SpecType <- "draft-dflash"
    modelConfig.SpecDraftNMin <- 1
    modelConfig.SpecDraftNMax <- 4
    let ex = expectArgError (fun () -> ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> ignore)
    test <@ ex.Message.Contains "draft_model" @>

[<Test>]
let ``draft-mtp without draft n min/max throws`` () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "x.gguf"
    modelConfig.CtxK <- 64
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 0
    modelConfig.Quant <- "q4_0"
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    modelConfig.SpecType <- "draft-mtp"
    let ex = expectArgError (fun () -> ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> ignore)
    test <@ ex.Message.Contains "spec_draft_n_min" @>

[<Test>]
let ``ngram-simple without min hits throws`` () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "x.gguf"
    modelConfig.CtxK <- 64
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 0
    modelConfig.Quant <- "q4_0"
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    modelConfig.SpecType <- "ngram-simple"
    modelConfig.SpecNgramSimpleSizeN <- 8
    modelConfig.SpecNgramSimpleSizeM <- 8
    let ex = expectArgError (fun () -> ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> ignore)
    test <@ ex.Message.Contains "spec_ngram_simple_min_hits" @>

let baseModelConfig () =
    let modelConfig = ModelConfig()
    modelConfig.File <- "x.gguf"
    modelConfig.CtxK <- 64
    modelConfig.GpuLayers <- 99
    modelConfig.CpuMoe <- 0
    modelConfig.Quant <- "q4_0"
    modelConfig.Batch <- 1024
    modelConfig.UBatch <- 512
    modelConfig.SpecType <- "none"
    modelConfig

[<Test>]
let ``jinja template file enables the engine and passes --chat-template-file`` () =
    let ggufFolder = System.IO.Path.Combine(System.IO.Path.GetTempPath(), System.Guid.NewGuid().ToString("N"))
    System.IO.Directory.CreateDirectory(ggufFolder) |> ignore
    let templatePath = System.IO.Path.Combine(ggufFolder, "qwen3.8.jinja")
    System.IO.File.WriteAllText(templatePath, "") |> ignore
    let modelConfig = baseModelConfig ()
    modelConfig.Jinja <- "qwen3.8.jinja"
    let actual = ServerArgs.Build("id", 8001, modelConfig, ggufFolder) |> List.ofSeq
    System.IO.Directory.Delete(ggufFolder, true)
    let jinjaIndex = actual |> List.findIndex ((=) "--jinja")
    test <@ List.skip jinjaIndex actual = [ "--jinja"; "--chat-template-file"; templatePath ] @>

[<Test>]
let ``missing jinja template file throws`` () =
    let modelConfig = baseModelConfig ()
    modelConfig.Jinja <- "does-not-exist.jinja"
    let ex = expectArgError (fun () -> ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> ignore)
    test <@ ex.Message.Contains "does-not-exist.jinja" @>

[<Test>]
let ``ple shard is passed with --ple`` () =
    let ggufFolder = System.IO.Path.Combine(System.IO.Path.GetTempPath(), System.Guid.NewGuid().ToString("N"))
    System.IO.Directory.CreateDirectory(ggufFolder) |> ignore
    let plePath = System.IO.Path.Combine(ggufFolder, "model-PLE.gguf")
    System.IO.File.WriteAllText(plePath, "") |> ignore
    let modelConfig = baseModelConfig ()
    modelConfig.Ple <- "model-PLE.gguf"
    let actual = ServerArgs.Build("id", 8001, modelConfig, ggufFolder) |> List.ofSeq
    System.IO.Directory.Delete(ggufFolder, true)
    let pleIndex = actual |> List.findIndex ((=) "--ple")
    test <@ actual.[pleIndex + 1] = plePath @>

[<Test>]
let ``missing ple file throws`` () =
    let modelConfig = baseModelConfig ()
    modelConfig.Ple <- "does-not-exist.gguf"
    let ex = expectArgError (fun () -> ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> ignore)
    test <@ ex.Message.Contains "does-not-exist.gguf" @>

[<Test>]
let ``ple set to none adds no --ple argument`` () =
    let modelConfig = baseModelConfig ()
    modelConfig.Ple <- "none"
    let actual = ServerArgs.Build("id", 8001, modelConfig, @"L:\GGUF") |> List.ofSeq
    test <@ not (List.contains "--ple" actual) @>

[<Test>]
let ``missing ple adds no --ple argument`` () =
    let actual = ServerArgs.Build("id", 8001, baseModelConfig (), @"L:\GGUF") |> List.ofSeq
    test <@ not (List.contains "--ple" actual) @>
