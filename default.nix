# default.nix
{
  self ? (builtins.fetchGit ./.),
  system ? (builtins.currentSystem or null),

  sources ? (import ./lon.nix),
  nixpkgs ? sources.nixpkgs,
  #TODO figure out how to pass in config.unfree ? might just have to do it by default in hosts files
  pkgs ? (import nixpkgs { inherit system; }),
  lib ? pkgs.lib,
  ...
}@args:
let
  user = "eva";

  # a lil function to create nixos configurations
  nixos =
    nixpkgs: configuration:
    import "${nixpkgs}/nixos" {
      inherit configuration;

      # Ensure that `system` is not determined impurely.
      system = null;

      specialArgs = {
        inherit nixpkgs self sources user;
      };
    };

  # a lil function to create darwin configurations
  darwin =
    nixpkgs: configuration:
    let
      # lib must come from the same nixpkgs the system uses, else the
      # nix-darwin release check fails
      lib = (import nixpkgs { system = "aarch64-darwin"; }).lib;
    in
    import "${sources.nix-darwin}/eval-config.nix" {
      inherit lib;
      modules = [
        configuration
        { nixpkgs.source = lib.mkDefault nixpkgs; }
      ];
      specialArgs = {
        inherit self sources user;
      };
    };


in
{
  inherit self sources;

  # Allow for using "${self}" to get the project path.
  outPath = ./.;


  nixosConfigurations = {
    mistral = nixos sources.nixpkgs ./hosts/mistral;
    sunny = nixos sources.nixpkgs ./hosts/sunny;
    solidsnake = nixos sources.nixpkgs ./hosts/solidsnake;
    raiden = nixos sources.nixpkgs ./hosts/raiden;
    decoyoctopus = nixos sources.nixpkgs ./hosts/decoyoctopus;
    liquidocelot = nixos sources.nixpkgs-unstable ./hosts/liquidocelot;
    liquidsnake-build = nixos sources.nixpkgs ./hosts/liquidsnake-build;
    revolverocelot = nixos sources.nixpkgs ./hosts/revolverocelot;
    rex = nixos sources.nixpkgs ./hosts/rex;


    # generic targets
    # can get a bootable sd card by doing
    # nix-build -A nixosConfigurations.rpi-zero2.config.system.build.sdImage
    # can deploy remotely by doing
    # nixos-rebuild switch -f . -A nixosConfigurations.rpi-zero2 --ask-sudo-password --target-host nixos@pi
    rpi-zero2 = nixos sources.nixpkgs ./hosts/rpi-zero2;
  };

  # build darwin system using:
  # $ nix-build -A darwinConfigurations.ray.system
  # $ ./result/sw/bin/darwin-rebuild activate
  darwinConfigurations = {
    ray = darwin sources.nixpkgs-unstable ./hosts/ray;
  };

}
