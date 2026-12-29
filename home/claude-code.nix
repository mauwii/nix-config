{ self, ... }:
{
  # pinned plugins; a folder in ~/.claude/skills loads as a personal plugin, linked whole: programs.claude-code links each file, and Claude Code rejects ponytail's hooks behind such links
  home.file = {
    ".claude/skills/caveman".source = self.inputs.caveman;
    ".claude/skills/ponytail".source = self.inputs.ponytail;
    ".claude/skills/superpowers".source = self.inputs.superpowers;
  };

  # MCP servers are in mcp.nix
  programs.claude-code = {
    enable = true;
    package = null; # the Homebrew cask claude-code@latest delivers it
    # Claude Code writes its own settings.json (model, effort, allowed commands)
    mutableSettings = true;
    # stops Claude's file tools and commands like cat, not a script that opens the file itself
    settings.permissions.deny = [ "Read(~/.local/github-mcp-token)" ];
    context = ./agent-rules.md;
  };
}
