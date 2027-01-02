# server platform specific configuration
{ pkgs, lib, ... }:

{

  imports = [
      ./default.nix
  ];

  services.openssh.enable = true;
  services.openssh.passwordAuthentication = false;
  
  networking.wireless.enable = lib.mkForce false;

  systemd.targets = {
    poweroff.enable = false;
    halt.enable = false;
  };
}
