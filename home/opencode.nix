{
  config,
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
  # upstream ships Splash releases weeks before LM Studio bundles them; pinned like mobilebuildmcp in mcp.nix, its tap breaks the same way
  splash = pkgs.stdenvNoCC.mkDerivation {
    pname = "splash";
    version = "1.9.1";
    src = pkgs.fetchurl {
      url = "https://github.com/incoai/splash/releases/download/1.9.1/splash-1.9.1-arm64-macos26.tar.gz";
      # the digest GitHub lists for the release asset
      hash = "sha256-ZxZoGatFO/L/oiLXf/UL++Hgjnt8VKEAo2Bv4cFY35Q=";
    };
    dontBuild = true;
    # the release is ad-hoc signed and bundles its own Python; fixup would rewrite both
    dontFixup = true;
    # the launcher the vendor's Homebrew formula writes
    installPhase = ''
      runHook preInstall
      mkdir -p $out/bin $out/share/zsh/site-functions
      cp -R . $out/libexec
      cat > $out/bin/splash <<EOF
      #!/bin/sh
      export PYTHONDONTWRITEBYTECODE=1
      exec "$out/libexec/python/bin/python3" -s -u "$out/libexec/install/launcher.py" "\$@"
      EOF
      chmod +x $out/bin/splash
      ln -s $out/libexec/install/completions/_splash $out/share/zsh/site-functions/_splash
      runHook postInstall
    '';
  };
  # serves LM Studio's GGUF, draft and vision projector on Splash's default port 8000; LM Studio must hold no model then, 48 GB fit one
  splashQwen = pkgs.writeShellScriptBin "splash-qwen" ''
    exec ${splash}/bin/splash serve --model unsloth/qwen4-35b-a3b \
      --model-dir "$HOME/.lmstudio/models/unsloth/Qwen4-35B-A3B-GGUF/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf" \
      --draft-model "$HOME/.lmstudio/models/incoai/Qwen4-35B-A3B-DFlash2" \
      --mmproj "$HOME/.lmstudio/models/unsloth/Qwen4-35B-A3B-GGUF/mmproj-F32.gguf" \
      --max-context ${toString contextLength} --max-concurrent-requests 3 "$@"
  '';
  # Splash downloads Meta's INT4 and its DFlash2 draft into ~/.cache/huggingface; the served name avoids the ':' opencode splits model IDs on
  splashGlimmer = pkgs.writeShellScriptBin "splash-glimmer" ''
    exec ${splash}/bin/splash serve --model meta-models/Muse-Glimmer-1.5-30B-GGUF:INT4-Q4_K \
      --served-model-name muse-glimmer-1.5 \
      --max-context ${toString contextLength} --max-concurrent-requests 3 "$@"
  '';
  # LM Studio's API has no field for these load settings and its UI rewrites the file, so a copy instead of a read-only link
  lmstudioDefaults =
    {
      model,
      required ? [ ],
      operation,
      load,
    }:
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      # LM Studio downloads the model files, not Nix; say which are missing before opencode fails without a model
      for f in ${toString ([ model ] ++ required)}; do
        [[ -e "$HOME/.lmstudio/models/$f" ]] || warnEcho "LM Studio lacks ~/.lmstudio/models/$f: download it in LM Studio"
      done
      run install -D -m 644 ${
        pkgs.writeText "${baseNameOf model}.json" (
          builtins.toJSON {
            preset = "";
            operation.fields = operation;
            load.fields = load;
          }
        )
      } "$HOME/.lmstudio/.internal/user-concrete-model-default-config/${model}.json"
    '';
in
{
  # opencode also reads ~/.claude/skills, where claude.ai syncs skills for tools opencode does not have
  home.sessionVariables.OPENCODE_DISABLE_CLAUDE_CODE_SKILLS = "1";

  # the app runs its service on this CLI version, so terminal and app never differ
  home.file.".local/bin/opencode".source =
    config.lib.file.mkOutOfStoreSymlink "/Applications/OpenCode.app/Contents/Resources/opencode-cli";

  programs.opencode = {
    enable = true;
    package = null; # the Homebrew cask opencode-desktop delivers it

    settings = {
      # Glimmer on atlas: a third of Qwen's time and a tenth of its tokens on the long agent task, and it debugged by cause (bench runs 13-15)
      # on kronos the Q8_0 of HuggingFaceSwarms/SmolSwarm-9B-GGUF, the quant its authors run
      model = if qwen then "splash/muse-glimmer-1.5" else lib.mkIf smolSwarm "lmstudio/smolswarm-9b";
      # OpenCode discovers LM Studio models on its own; only the overrides discovery cannot provide
      providers.lmstudio.models."unsloth/qwen4-35b-a3b" = lib.mkIf qwen {
        limit = {
          context = contextLength;
          # Qwen's recommended answer length: its thinking outgrows the default 32000; opencode clamps it to the free context
          output = 131072;
        };
      };
      # splash-glimmer, or splash-qwen when started by hand; opencode's LM Studio provider discovers models through LM Studio's own API, which Splash lacks
      providers.splash =
        let
          # a custom provider knows nothing about its models
          model = {
            limit = {
              context = contextLength;
              output = 131072;
            };
            capabilities = {
              tools = true;
              reasoning.supported = true;
              input = [
                "text"
                "image"
              ];
            };
          };
        in
        lib.mkIf qwen {
          name = "Splash";
          package = "@opencode/ai/providers/openai-compatible";
          settings.baseURL = "http://127.0.0.1:8000/v1";
          models."muse-glimmer-1.5" = model;
          models."unsloth/qwen4-35b-a3b" = model;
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
        {
          action = "provider.use";
          resource = "splash";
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
    };

    context = ./agent-rules.md;
  };

  # Splash needs an M3 or newer, kronos is an M2
  home.packages = lib.mkIf qwen [
    splash
    splashGlimmer
    splashQwen
  ];

  # always reachable like LM Studio; after 10 idle minutes Splash frees the weights (--idle-release) and the next request reloads them
  launchd.agents.splash-glimmer = lib.mkIf qwen {
    enable = true;
    config = {
      ProgramArguments = [ "${splashGlimmer}/bin/splash-glimmer" ];
      RunAtLoad = true;
      # restart after a crash, not after a stop; Splash exits 69 once its engine failed six times
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 60;
      # launchd throttles CPU and I/O of jobs without a type
      ProcessType = "Interactive";
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/splash-glimmer.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/splash-glimmer.log";
    };
  };

  home.activation.lmstudioQwen = lib.mkIf qwen (lmstudioDefaults {
    model = "unsloth/Qwen4-35B-A3B-GGUF/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf";
    required = [ "incoai/Qwen4-35B-A3B-DFlash2" ];
    # Qwen's sampling as in LM Studio's own Qwen4 model.yaml; the GGUF has none, so min_p 0.05 and repeat penalty 1.1 applied
    operation = [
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
    load = [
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
  });

  home.activation.lmstudioSmolSwarm = lib.mkIf smolSwarm (lmstudioDefaults {
    model = "HuggingFaceSwarms/SmolSwarm-9B-GGUF/SmolSwarm-9B-Q8_0.gguf";
    operation = [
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
    load = [
      {
        key = "llm.load.contextLength";
        value = smolSwarmContext;
      }
    ];
  });
}
