{ config, ... }:
{
  imports = [
    ./apps.nix
    ./claude-code.nix
    ./cli.nix
    ./dev.nix
    ./docker.nix
    ./editors.nix
    ./ghostty.nix
    ./git.nix
    ./invokeai.nix
    ./keyboard.nix
    ./macos.nix
    ./mcp.nix
    ./opencode.nix
    ./starship.nix
    ./zsh.nix
  ];

  # home.username and home.homeDirectory come from users.users in the darwin config

  # Use ~/.config, ~/.cache, ~/.local/state, ... and tell tools about them
  xdg.enable = true;

  home.sessionPath = [ "$HOME/.local/bin" ];

  # a terminal may set no LANG, and without UTF-8 zsh counts the prompt glyphs in bytes and misdraws the line
  home.language.base = "en_US.UTF-8";

  home.sessionVariables = {
    CLICOLOR = "1";
    # git only sets its own LESS=FRX when LESS is unset, so keep the quit-if-one-screen
    LESS = "--quit-if-one-screen --RAW-CONTROL-CHARS";
    LESSHISTFILE = "${config.xdg.stateHome}/lesshst";
  };

  programs.home-manager.enable = true;

  # Do not change without reading the home-manager release notes
  home.stateVersion = "26.05";
}
