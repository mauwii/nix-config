{ lib, pkgs, ... }:
let
  # LM Studio loads the model with this context, opencode compacts below it
  contextLength = 256000;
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
