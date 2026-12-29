{
  self,
  username,
  ...
}:
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [
    (_: prev: {
      # for colima, clang 23 rejects the pointer type; the build fails once nixpkgs has the fix, then remove: https://github.com/NixOS/nixpkgs/pull/607718
      gfxstream = prev.gfxstream.overrideAttrs (old: {
        postPatch = old.postPatch + ''
          substituteInPlace host/gl/glestranslator/EGL/MacNative.m \
            --replace-fail 'IOSurfaceRef* surface = (IOSurfaceRef*)iosurface;' 'IOSurfaceRef surface = (IOSurfaceRef)iosurface;'
        '';
      });
      # for the debugpy and vscode-lldb extensions, lldb 23 does not build; remove once nixpkgs-unstable has https://github.com/NixOS/nixpkgs/pull/567008
      lldb = prev.lldb_22;
    })
  ];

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
