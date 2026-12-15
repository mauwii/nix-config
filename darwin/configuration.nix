{
  self,
  username,
  ...
}:
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;

  # Determinate Nix manages the Nix daemon and /etc/nix/nix.conf itself,
  # so nix-darwin must not touch them. Custom Nix settings belong in
  # /etc/nix/nix.custom.conf.
  nix.enable = false;

  users.users.${username}.home = "/Users/${username}";

  # User that system.defaults.* apply to
  system.primaryUser = username;

  # Writes /etc/zshrc & /etc/zshenv so Nix paths are available in every zsh
  programs.zsh.enable = true;
  # home-manager runs compinit (with a cached dump), don't run it twice
  programs.zsh.enableCompletion = false;

  # system-wide, so they cannot live in home-manager
  networking.applicationFirewall.enable = true;
  system.defaults.SoftwareUpdate.AutomaticallyInstallMacOSUpdates = true;

  system.configurationRevision = self.rev or self.dirtyRev or null;

  # Do not change without reading the nix-darwin release notes
  system.stateVersion = 6;
}
