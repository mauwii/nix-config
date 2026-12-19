{
  lib,
  pkgs,
  self,
  osConfig,
  ...
}:
let
  # only atlas has the RAM for Qwen4 (33 GB)
  qwen = osConfig.networking.hostName == "atlas";
  # kronos (32 GB) tries SmolSwarm-9B, a Qwen3.5-9B tuned for agent teams
  smolSwarm = osConfig.networking.hostName == "kronos";
  # LM Studio loads the model with this context, opencode compacts below it; 3 agents of this size ran on UD-Q4_K_M without swap
  contextLength = 262144;
  # SmolSwarm's training runs went up to this length; LM Studio shares it between its 4 parallel sessions
  smolSwarmContext = 131072;
  # the vendor's Homebrew tap fails Homebrew 6 tap trust in the sudo activation; both Macs are aarch64
  mobilebuildmcp = pkgs.stdenvNoCC.mkDerivation {
    pname = "mobilebuildmcp";
    version = "2.7.1";
    src = pkgs.fetchurl {
      url = "https://github.com/getsentry/MobileBuildMCP/releases/download/v2.7.1/mobilebuildmcp-2.7.1-darwin-arm64.tar.gz";
      # the digest GitHub lists for the release asset
      hash = "sha256-dbsI+7JzBsyrbFK0NdFqOf7wGSG0nQIRQqS9qpPb6Cs=";
    };
    dontBuild = true;
    # the bin wrapper finds libexec next to it, so keep the release layout
    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -R bin libexec $out/
      runHook postInstall
    '';
  };
in
{
  # opencode also reads ~/.claude/skills, where claude.ai syncs skills for tools opencode does not have
  home.sessionVariables.OPENCODE_DISABLE_CLAUDE_CODE_SKILLS = "1";

  programs.opencode = {
    enable = true;
    package = null; # Homebrew delivers it

    settings = {
      # Unsloth's calibrated build: closer to BF16 than LM Studio's static Q4_K_M, and needed fewer tokens
      # on kronos the Q8_0 of HuggingFaceSwarms/SmolSwarm-9B-GGUF, the quant its authors run
      model =
        if qwen then "lmstudio/unsloth/qwen4-35b-a3b" else lib.mkIf smolSwarm "lmstudio/smolswarm-9b";
      # OpenCode discovers LM Studio models on its own; only the overrides discovery cannot provide
      providers.lmstudio.models."unsloth/qwen4-35b-a3b" = lib.mkIf qwen {
        limit = {
          context = contextLength;
          # Qwen's recommended answer length: its thinking outgrows the default 32000; opencode clamps it to the free context
          output = 131072;
        };
      };
      providers.lmstudio.models."smolswarm-9b" = lib.mkIf smolSwarm {
        limit = {
          context = smolSwarmContext;
          # opencode's default, but limit requires it next to context
          output = 32000;
        };
      };
      # pinned in flake.nix; plugins run with the user's rights
      plugins = [
        "${self.inputs.ponytail}"
        "${self.inputs.superpowers}"
      ];
      # sessions never go to opencode.ai
      share = "disabled";
      # local models only, so no prompt reaches a cloud provider
      policies = [
        {
          action = "provider.use";
          resource = "*";
          effect = "deny";
        }
        {
          action = "provider.use";
          resource = "lmstudio";
          effect = "allow";
        }
      ];
      # agent-rules.md as hard rules, a local model does not always follow them; opencode run --auto approves "ask"
      permissions = [
        # the resource is the whole command, so wildcards around git catch `GIT_X=1 git`, `git -C <dir>`; extra matches only prompt
        {
          action = "shell";
          resource = "*git *commit*";
          effect = "ask";
        }
        {
          action = "shell";
          resource = "*git *push*";
          effect = "ask";
        }
        {
          action = "shell";
          resource = "sudo *";
          effect = "deny";
        }
      ];
      # from nixpkgs: it bundles Chromium, the Homebrew formula has no browser
      mcp.servers.playwright = {
        type = "local";
        # vision adds clicks by coordinates, needed for WebGL canvases
        command = [
          "${pkgs.playwright-mcp}/bin/playwright-mcp"
          "--caps"
          "vision"
          "--headless"
        ];
      };
      # SonarQube Cloud; no token, sign in with /mcps, see README
      mcp.servers.sonarqube = {
        type = "remote";
        url = "https://api.sonarcloud.io/mcp";
      };
      # OpenCode has no GitHub App for OAuth, so the hosted server takes a PAT, see README
      mcp.servers.github = {
        type = "remote";
        url = "https://api.githubcopilot.com/mcp/";
        oauth = false;
        headers = {
          # the default toolsets plus actions, for debugging CI failures
          "X-MCP-Toolsets" = "default,actions";
          # a file instead of an environment variable, so no shell exports the token
          Authorization = "Bearer {file:~/.local/github-mcp-token}";
        };
      };
      # iOS builds, simulators and UI tests; binary pinned above
      mcp.servers.mobilebuildmcp = {
        type = "local";
        command = [
          "${mobilebuildmcp}/bin/mobilebuildmcp"
          "mcp"
        ];
        environment = {
          # the server reports usage to Sentry otherwise
          MOBILEBUILDMCP_SENTRY_DISABLED = "true";
        };
      };
    };

    context = ./agent-rules.md;
  };

  # LM Studio's API has no field for these load settings and its UI rewrites the file, so a copy instead of a read-only link
  home.activation.lmstudioQwen = lib.mkIf qwen (
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      # LM Studio downloads the model files, not Nix; say which are missing before opencode fails without a model
      for f in models/unsloth/Qwen4-35B-A3B-GGUF/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf models/incoai/Qwen4-35B-A3B-DFlash2; do
        [[ -e "$HOME/.lmstudio/$f" ]] || warnEcho "LM Studio lacks ~/.lmstudio/$f: download it in LM Studio"
      done
      run install -D -m 644 ${
        pkgs.writeText "qwen4-35b-a3b.json" (
          builtins.toJSON {
            preset = "";
            # Qwen's sampling as in LM Studio's own Qwen4 model.yaml; the GGUF has none, so min_p 0.05 and repeat penalty 1.1 applied
            operation.fields = [
              {
                key = "llm.prediction.temperature";
                value = 1.0;
              }
              {
                key = "llm.prediction.topKSampling";
                value = 20;
              }
              # checked, unlike the model.yaml: an unchecked min_p is not sent and the engine may fall back to 0.05
              {
                key = "llm.prediction.minPSampling";
                value = {
                  checked = true;
                  value = 0.0;
                };
              }
              {
                key = "llm.prediction.repeatPenalty";
                value = {
                  checked = false;
                  value = 1.0;
                };
              }
            ];
            load.fields = [
              {
                key = "llm.load.contextLength";
                value = contextLength;
              }
              # main session plus two subagents, so all contexts stay in RAM; a fourth request waits
              {
                key = "llm.load.numParallelSessions";
                value = 3;
              }
              # Splash refuses to load without a DFlash2 draft; this one is Splash's own and faster on long context than RadixArk's
              {
                key = "llm.load.llama.speculativeDecoding.draftDflashSidecar";
                value = true;
              }
              {
                key = "llm.load.llama.speculativeDecoding.draftModel";
                value = "incoai/Qwen4-35B-A3B-DFlash2";
              }
            ];
          }
        )
      } "$HOME/.lmstudio/.internal/user-concrete-model-default-config/unsloth/Qwen4-35B-A3B-GGUF/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf.json"
    ''
  );

  # same as for Qwen: a copy, since LM Studio's UI rewrites the file
  home.activation.lmstudioSmolSwarm = lib.mkIf smolSwarm (
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      [[ -e "$HOME/.lmstudio/models/HuggingFaceSwarms/SmolSwarm-9B-GGUF/SmolSwarm-9B-Q8_0.gguf" ]] \
        || warnEcho "LM Studio lacks SmolSwarm-9B-Q8_0.gguf: lms get https://huggingface.co/HuggingFaceSwarms/SmolSwarm-9B-GGUF/blob/main/SmolSwarm-9B-Q8_0.gguf"
      run install -D -m 644 ${
        pkgs.writeText "smolswarm-9b.json" (
          builtins.toJSON {
            preset = "";
            operation.fields = [
              # trained and evaluated without thinking, but the template thinks unless told otherwise; opencode sends no reasoning_effort
              {
                key = "llm.prediction.reasoning.enableThinking";
                value = false;
              }
              # the model's generation_config.json (temperature 1.0, top_p 1.0, top_k 40 as in LM Studio); LM Studio ignores the GGUF's copy
              {
                key = "llm.prediction.temperature";
                value = 1.0;
              }
              {
                key = "llm.prediction.topPSampling";
                value = {
                  checked = false;
                  value = 1.0;
                };
              }
              # unchecked, LM Studio sends no min_p and llama-server falls back to 0.05
              {
                key = "llm.prediction.minPSampling";
                value = {
                  checked = true;
                  value = 0.0;
                };
              }
              {
                key = "llm.prediction.repeatPenalty";
                value = {
                  checked = false;
                  value = 1.0;
                };
              }
            ];
            load.fields = [
              {
                key = "llm.load.contextLength";
                value = smolSwarmContext;
              }
            ];
          }
        )
      } "$HOME/.lmstudio/.internal/user-concrete-model-default-config/HuggingFaceSwarms/SmolSwarm-9B-GGUF/SmolSwarm-9B-Q8_0.gguf.json"
    ''
  );
}
