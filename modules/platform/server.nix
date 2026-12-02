# server platform specific configuration
{ pkgs, lib, ... }:

{

  imports = [
      ./default.nix
  ];

  services.openssh.enable = true;
  networking.wireless.enable = lib.mkForce false;
}
