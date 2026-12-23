{ lib, pkgs, ... }:
let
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
  # neither in nixpkgs nor in Homebrew; npx would run whatever version npm serves that day
  godotMcpRuntime = pkgs.buildNpmPackage {
    pname = "godot-mcp-runtime";
    version = "4.0.1";
    src = pkgs.fetchFromGitHub {
      owner = "Erodenn";
      repo = "godot-mcp-runtime";
      rev = "v4.0.1";
      hash = "sha256-KmvdLMbeMquLlXOOZWbghUi0BmBfeJxXPrxCkmrSw20=";
    };
    npmDepsHash = "sha256-qInvRWl/bpmH0FHH2DhQBM6fbloIv6OKG3RMcVnfeN4=";
  };

  # no server here needs an account, so Claude Code may have them too
  shared = {
    # from nixpkgs: it bundles Chromium, the Homebrew formula has no browser, and its wrapper keeps the profile in memory
    playwright = {
      command = "${pkgs.playwright-mcp}/bin/playwright-mcp";
      # vision adds clicks by coordinates, needed for WebGL canvases
      args = [
        "--caps"
        "vision"
        "--headless"
      ];
    };
    # iOS builds, simulators and UI tests; binary pinned above
    mobilebuildmcp = {
      command = "${mobilebuildmcp}/bin/mobilebuildmcp";
      args = [ "mcp" ];
      # the server reports usage to Sentry otherwise
      env.MOBILEBUILDMCP_SENTRY_DISABLED = "true";
    };
    # runs a Godot game, sees and operates it; needs no addon in the project
    godot = {
      command = "${godotMcpRuntime}/bin/godot-mcp-runtime";
      args = [ ];
      # apps started from the Dock have no Homebrew in their PATH
      env.GODOT_PATH = "/opt/homebrew/bin/godot";
    };
  };
in
{
  programs.claude-code.mcpServers = shared;

  programs.opencode.settings.mcp.servers =
    lib.mapAttrs (
      _: server:
      {
        type = "local";
        command = [ server.command ] ++ server.args;
      }
      // lib.optionalAttrs (server ? env) { environment = server.env; }
    ) shared
    // {
      # the servers below sign in to an account: OpenCode only, never Claude Code
      # SonarQube Cloud; no token, sign in with /mcps, see README
      sonarqube = {
        type = "remote";
        url = "https://api.sonarcloud.io/mcp";
      };
      # OpenCode has no GitHub App for OAuth, so the hosted server takes a PAT, see README
      github = {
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
    };
}
