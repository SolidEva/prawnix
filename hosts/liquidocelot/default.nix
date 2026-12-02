# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, self, sources, lib, pkgs, user, ... }:

let

  hostname = "liquidocelot";
  # must be one of the .nix files in modules/platform
  platform = "server";

in
{
  imports =
    [ 
      # include NixOS-WSL modules
      "${sources.nixos-wsl}/modules/default.nix"
      # <nixos-wsl/modules>
      # platform specific configuration
      (self + /modules/platform/${platform}.nix)
      # # application suite
      (self + /modules/applications/minimal-dev.nix)
    ];

  networking.hostName = "${hostname}"; # Define your hostname.

  services.openssh = {
    settings.PermitRootLogin = "no";
  };

  # wsl insists on logging into the nixos user first, despite setting a different default user  
  users.users.nixos = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "sudo"
    ];
  };

  # allow nix-copy to live system
  nix.settings.trusted-users = [ "nixos" ];

  networking.networkmanager.enable = true;

  # https://github.com/nix-community/NixOS-WSL
  wsl.enable = true;
  wsl.defaultUser = "eva";
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  # enable running nvidia-smi
  programs.nix-ld.enable = true;
  environment.systemPackages = [
    (pkgs.writeShellApplication {
          name = "nvidia-smi";
          text = ''
            NIX_LD_LIBRARY_PATH=/usr/lib/wsl/lib/ /usr/lib/wsl/lib/nvidia-smi "$@"
          '';
    })
    # pkgs.vllm
    (pkgs.callPackage ./llama-cpp-wsl.nix {})
    pkgs.huggingface-cli
  ];

  services.llama-cpp = {
    enable = true;
    package = (pkgs.callPackage ./llama-cpp-wsl.nix {});
    openFirewall = true;
    settings = {
      host = "::";
      port = 8080;
      alias = "default";
      jinja = true;
      model = "/models/Ternary-Bonsai-2.5-27B-Q2_0.gguf";
      gpu-layers = 99;
      ctx-size = 65536;
      parallel =  1;
      temp = 1.0;
      top-p = 0.95;
      top-k = 20;
      min-p = 0.05; # consider disabling with 0.0?

      # reasoning-budget = 16384;
      # reasoning-budget-message = "Considering the limited time by the user, I have to give the solution based on the thinking directly now.";

      # image processing settings
      # no-mmproj-offload = true; # keep image processing on the cpu
    };
  };

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

}
