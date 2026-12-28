{ lib, username, ... }:
{
  nix-homebrew = {
    enable = true;
    user = username;
    # brew shellenv would put Homebrew in front of Nix in the PATH
    enableBashIntegration = false;
    enableFishIntegration = false;
    enableZshIntegration = false;
    extraEnv = {
      HOMEBREW_NO_ANALYTICS = "1";
      # homebrew.caskArgs.require_sha would only apply to installs, not to upgrades
      HOMEBREW_CASK_OPTS = "--require-sha";
    };
  };

  # after the Nix profiles, but before the older tools of macOS
  environment.systemPath = lib.mkOrder 1100 [
    "/opt/homebrew/bin"
    # `python` and `pip` without version, the formula only links `python3`
    "/opt/homebrew/opt/python@3.15/libexec/bin"
  ];

  homebrew = {
    enable = true;
    # never "uninstall" or "zap", they can delete App Store apps
    onActivation.cleanup = "check";

    brews = [
      # build tools
      "cmake"
      "glslang"
      "ninja"
      "xcodegen"

      # linters & git hooks
      "gitleaks"
      "hadolint"
      "nixfmt"
      "prek" # pre-commit replacement, uses uv instead of virtualenv
      "shellcheck"
      "shfmt"

      # kubernetes & infrastructure
      "helm"
      "kubernetes-cli"
      "minikube"
      # downloads OpenTofu/Terraform per project version file, signature-checked (tfenv was not)
      "tenv"

      # docker client, the engine runs in colima (home/docker.nix)
      "docker"
      "docker-buildx"
      "docker-compose"
      "docker-credential-helper"

      "eza"
      "git"
      "jq"
      "libusb"
      # mas CLI for the shell; nix-darwin brings its own only for the activation
      "mas"

      "node"
      # runs the language server of SonarLint, see home/editors.nix
      "openjdk@21"
      # global interpreter for ad-hoc scripts; projects use uv
      "python@3.15" # only the newest formula provides `python3`
      "uv"
    ];

    casks = [
      # Godot imports .blend files through it and finds it in /Applications
      "blender"
      "brave-browser"
      "calibre"
      "claude-code@latest"
      # used by Ghostty, VSCodium and the starship symbols
      "font-fira-code-nerd-font"
      "ghostty"
      "godot"
      "keka"
      "lm-studio"
      # coding agent app; brings the CLI that home/opencode.nix links as `opencode`
      "opencode-desktop"
      "signal"
      "sonarqube-cli"
      "steam"
      "utm"
      "vlc"
      "vscodium"
    ];

    # with one entry, cleanup checks App Store apps too: list every installed one
    masApps = {
      "Amphetamine" = 937984704;
      "Dark Reader for Safari" = 1438243180;
      "field-kit" = 1612653346;
      "iStat Menus" = 6499559693;
      # iWork with the iOS IDs: Apple took the old Mac apps (409…) off sale in 2026
      "Keynote" = 361285480;
      "Logic Pro" = 634148309;
      "Numbers" = 361304891;
      "Pages" = 361309726;
      "Strongbox" = 897283731;
      "Telegram" = 747648890;
      "Wipr" = 1662217862;
      "WireGuard" = 1451685025;
      "Xcode" = 497799835;
    };

    # Chrome has no checksum: force lifts --require-sha for its install, pin leaves upgrades to its own updater
    extraConfig = ''
      cask "google-chrome", args: { force: true }, pin: true
    '';
  };
}
