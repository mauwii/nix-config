{ self, ... }:
let
  caveman = self.inputs.caveman;
in
{
  programs.opencode = {
    enable = true;
    package = null; # Homebrew delivers it

    settings = {
      model = "lmstudio/qwen/qwen4-35b-a3b";
      provider.lmstudio = {
        npm = "@ai-sdk/openai-compatible";
        name = "LM Studio";
        options.baseURL = "http://127.0.0.1:1234/v1";
        models."qwen/qwen4-35b-a3b" = {
          name = "Qwen4 35B A3B";
          # Qwen's fix for endless repetition in thinking loops; higher values risk language mixing
          options.presence_penalty = 0.7;
        };
      };
      plugin = [
        "${caveman}/src/plugins/opencode"
        # unpinned on purpose: opencode fetches the newest on every start
        "@dietrichgebert/ponytail@latest"
        "superpowers@git+https://github.com/obra/superpowers.git"
      ];
    };

    # caveman's always-on rules; its installer would write them to AGENTS.md
    context =
      builtins.readFile "${caveman}/src/rules/caveman-activate.md"
      + "\n"
      + builtins.readFile ./agent-rules.md;
  };

  # `programs.opencode.commands` links only Nix paths, not a store path string
  xdg.configFile."opencode/commands".source = "${caveman}/src/plugins/opencode/commands";
}
