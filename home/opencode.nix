{ lib, pkgs, ... }:
let
  # LM Studio loads the model with this context, opencode compacts below it
  contextLength = 256000;
in
{
  programs.opencode = {
    enable = true;
    package = null; # Homebrew delivers it

    settings = {
      model = "lmstudio/qwen/qwen4-35b-a3b";
      # OpenCode discovers LM Studio models on its own; only the overrides discovery cannot provide
      providers.lmstudio.models."qwen/qwen4-35b-a3b" = {
        limit = {
          context = contextLength;
          # Qwen's recommended answer length: its thinking outgrows the default 32000; opencode clamps it to the free context
          output = 131072;
        };
        # Qwen's thinking-mode sampling; LM Studio would use its own defaults
        settings = {
          temperature = 1.0;
          top_p = 0.92;
          top_k = 40;
          # Qwen's fix for endless repetition in thinking loops; higher values risk language mixing
          presence_penalty = 1.5;
        };
      };
      plugins = [
        # unpinned on purpose: opencode fetches the newest on every start
        "@dietrichgebert/ponytail@latest"
        # a branch, so OpenCode picks up new commits on startup and every 24 hours
        "github:obra/superpowers#main"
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
    };

    context = ./agent-rules.md;
  };

  # LM Studio's API has no field for these and its UI rewrites the file, so a copy instead of a read-only link
  home.activation.lmstudioQwen = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run install -D -m 644 ${
      pkgs.writeText "qwen4-35b-a3b.json" (
        builtins.toJSON {
          preset = "";
          operation.fields = [
            {
              key = "ext.virtualModel.customField.qwen.qwen435bA3b.reasoningEffort";
              value = "xhigh";
            }
            {
              key = "ext.virtualModel.customField.qwen.qwen435bA3b.preserveThinking";
              value = false;
            }
          ];
          load.fields = [
            {
              key = "llm.load.contextLength";
              value = contextLength;
            }
          ];
        }
      )
    } "$HOME/.lmstudio/.internal/user-concrete-model-default-config/qwen/qwen4-35b-a3b.json"
  '';
}
