{
  # Sparkle reads these when Ghostty's own auto-update option is unset; without them it asks
  targets.darwin.defaults."com.mitchellh.ghostty" = {
    SUAutomaticallyUpdate = true;
    SUEnableAutomaticChecks = true;
  };

  programs.ghostty = {
    enable = true;
    package = null; # the Homebrew cask ghostty delivers it

    settings = {
      theme = "code-2026-dark";
      font-family = "FiraCode Nerd Font Mono";
      font-style = "Medium";
      font-size = 12;
      window-width = 120;
      window-height = 40;
      # remote hosts lack the xterm-ghostty terminfo; ssh-env sends xterm-256color instead
      shell-integration-features = "ssh-env";
      # zsh binds no forward delete; send what iTerm2 sent: delete char, delete word
      keybind = [
        "delete=text:\\x04"
        "alt+delete=esc:d"
      ];
    };

    # Code 2026 Dark from github.com/mbadolato/iTerm2-Color-Schemes, not bundled with Ghostty 1.4;
    # dark in every macOS appearance
    themes.code-2026-dark = {
      # 0-15: black, red, green, yellow, blue, magenta, cyan, white, then the bright ones
      palette = [
        "0=#202122"
        "1=#ff7b72"
        "2=#7ee787"
        "3=#cd9731"
        "4=#79c0ff"
        "5=#d2a8ff"
        "6=#4ec9b0"
        "7=#bbbebf"
        "8=#555555"
        "9=#ffa198"
        "10=#91eb99"
        "11=#ffa657"
        "12=#a5d6ff"
        "13=#b267e6"
        "14=#71d4c0"
        "15=#ffffff"
      ];
      background = "#121314";
      foreground = "#bbbebf";
      cursor-color = "#bbbebf";
      cursor-text = "#121314";
      selection-background = "#276782";
      selection-foreground = "#ffffff";
    };
  };
}
