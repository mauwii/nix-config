{ self, ... }:
{
  # pinned plugins; a folder in ~/.claude/skills loads as a personal plugin, linked whole: programs.claude-code links each file, and Claude Code rejects ponytail's hooks behind such links
  home.file = {
    ".claude/skills/caveman".source = self.inputs.caveman;
    ".claude/skills/ponytail".source = self.inputs.ponytail;
    ".claude/skills/superpowers".source = self.inputs.superpowers;
  };
}
