module LlamaServerCore.Tests.ArgBuilderContractTests

// Contract test between the production launch script and the C# ArgBuilder.
// Runs scripts/start_server_prod.sh with --dry-run for every model in
// scripts/models_config.yaml and compares the printed arguments with
// ServerArgs.Build. Both sides must also reject the same models.
// The test needs bash and yq; it is skipped when either one is missing.

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open NUnit.Framework
open LlamaServerCore

let private findRepoRoot () =
    let rec walk (dir: DirectoryInfo) =
        if File.Exists(Path.Combine(dir.FullName, "scripts", "models_config.yaml")) then Some dir.FullName
        else
            match Option.ofObj dir.Parent with
            | Some parent -> walk parent
            | None -> None
    walk (DirectoryInfo(AppContext.BaseDirectory))

let private runProcess (fileName: string) (args: string list) (workDir: string) (env: (string * string) list) =
    let psi = ProcessStartInfo(fileName)
    for a in args do psi.ArgumentList.Add(a)
    psi.WorkingDirectory <- workDir
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    psi.UseShellExecute <- false
    for (k, v) in env do psi.Environment[k] <- v
    use p =
        match Process.Start(psi) with
        | null -> failwithf "cannot start %s" fileName
        | p -> p
    let stderr = p.StandardError.ReadToEndAsync()
    let stdout = p.StandardOutput.ReadToEnd()
    p.WaitForExit()
    (p.ExitCode, stdout, stderr.Result)

// Returns None when bash is not installed.
let private tryBash (args: string list) (workDir: string) (env: (string * string) list) =
    try Some (runProcess "bash" args workDir env)
    with :? System.ComponentModel.Win32Exception -> None

// Argument order is not important for llama-server, so compare sorted flag/value pairs.
let private toPairs (args: string list) : (string * string) list =
    let rec loop (acc: (string * string) list) (rest: string list) =
        match rest with
        | [] -> acc
        | flag :: value :: tail when flag.StartsWith "--" && not (value.StartsWith "--") -> loop ((flag, value) :: acc) tail
        | flag :: tail when flag.StartsWith "--" -> loop ((flag, "") :: acc) tail
        | other :: tail -> loop (("", other) :: acc) tail
    loop [] args |> List.sort

[<TestFixture>]
type ArgBuilderContractTests() =
    [<Test>]
    member _.``start_server_prod.sh --dry-run matches ArgBuilder for every model``() =
        let repoRoot =
            match findRepoRoot () with
            | Some root -> root
            | None -> failwith "scripts/models_config.yaml not found above the test assembly"

        let toolCheck =
            match tryBash [ "-c"; "command -v yq >/dev/null" ] repoRoot [] with
            | Some (0, _, _) -> true
            | _ -> false

        if not toolCheck then
            Assert.Ignore "bash or yq not found: contract test skipped"

        let scriptsDir = Path.Combine(repoRoot, "scripts")
        let models = ModelsConfigLoader.Load(Path.Combine(scriptsDir, "models_config.yaml"))
        Assert.That(models.Count, Is.GreaterThan 0, "models_config.yaml has no models")

        let work = Path.Combine(Path.GetTempPath(), "arg-contract-" + Guid.NewGuid().ToString("N"))
        let gguf = Path.Combine(work, "gguf")
        let bins = Path.Combine(work, "bins")
        Directory.CreateDirectory gguf |> ignore
        Directory.CreateDirectory bins |> ignore

        // Both sides check that the files referenced by the config exist.
        let touch fileName =
            if not (String.IsNullOrEmpty fileName) && fileName <> "none" && fileName <> "0" && fileName <> "1" then
                let path = Path.Combine(gguf, fileName)
                Directory.CreateDirectory(Path.GetDirectoryName path) |> ignore
                if not (File.Exists path) then File.WriteAllText(path, "")

        for KeyValue(_, config) in models do
            touch config.File
            if not (String.IsNullOrEmpty config.DraftModel) then touch config.DraftModel
            if not (String.IsNullOrEmpty config.Ple) then touch config.Ple
            if not (String.IsNullOrEmpty config.Jinja) then touch config.Jinja

        let env = [ "LLAMACPP", bins; "GGUF_FOLDER", gguf ]
        let failures = ResizeArray<string>()

        for KeyValue(modelId, config) in models do
            let scriptRun =
                tryBash [ "-c"; "source start_server_prod.sh; start_server --dry-run \"$MODEL_ID\"" ] scriptsDir ([ "MODEL_ID", modelId ] @ env)

            let scriptArgs, scriptFailed, scriptError =
                match scriptRun with
                | Some (0, out, err) ->
                    let args =
                        out.Split('\n', StringSplitOptions.RemoveEmptyEntries)
                        |> Array.map (fun line -> line.TrimEnd('\r'))
                        |> List.ofArray
                    args, false, err
                | Some (_, _, err) -> [], true, err
                | None -> [], true, "bash not found"

            let builderResult =
                try Ok (ServerArgs.Build(modelId, 8001, config, gguf) |> List.ofSeq)
                with :? ArgBuildException as ex -> Error ex.Message

            match builderResult, scriptFailed with
            | Ok expected, false ->
                let expectedPairs = toPairs expected
                let actualPairs = toPairs scriptArgs
                if expectedPairs <> actualPairs then
                    let missing = List.except actualPairs expectedPairs
                    let extra = List.except expectedPairs actualPairs
                    failures.Add(
                        sprintf "MODEL '%s':\n  ArgBuilder only: %A\n  script only:     %A"
                            modelId missing extra)
            | Ok _, true ->
                failures.Add(sprintf "MODEL '%s': ArgBuilder builds args but the script failed:\n%s" modelId (scriptError.Trim()))
            | Error _, true -> ()
            | Error message, false ->
                failures.Add(sprintf "MODEL '%s': the script builds args but ArgBuilder failed: %s" modelId message)

        Directory.Delete(work, true)

        if failures.Count > 0 then
            Assert.Fail(sprintf "%d model(s) differ between start_server_prod.sh and ArgBuilder:\n%s" failures.Count (String.Join("\n", failures)))
