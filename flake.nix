{
  description = "nix-darwin + home-manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # installs Homebrew itself, the homebrew module of nix-darwin only uses it
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # caveman's opencode plugin has no package, opencode loads it from the source tree
    caveman = {
      url = "github:JuliusBrussee/caveman";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nix-darwin,
      home-manager,
      nix-homebrew,
      ...
    }:
    let
      username = "mauwii";

      mac =
        host:
        nix-darwin.lib.darwinSystem {
          specialArgs = { inherit self username; };
          modules = [
            ./darwin/configuration.nix
            ./darwin/homebrew.nix
            nix-homebrew.darwinModules.nix-homebrew
            host

            home-manager.darwinModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                # Rename existing files (e.g. ~/.zshrc) instead of aborting activation
                backupFileExtension = "before-home-manager";
                extraSpecialArgs = { inherit self; };
                users.${username} = import ./home;
              };
            }
          ];
        };
    in
    {
      # named like the host name that each file in hosts/ sets
      darwinConfigurations = {
        atlas = mac ./hosts/atlas.nix;
        kronos = mac ./hosts/kronos.nix;
      };
    };
}
