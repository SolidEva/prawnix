{
  pkgs,
  ...
}:
let

in
{
  imports = [
    ./pi.nix
  ];
  programs.pi-coding-agent = {
    enable = true;
    plugins = [
      (pkgs.callPackage ./pi-plugins/pi-notify.nix {})
      (pkgs.callPackage ./pi-plugins/ponytail.nix {})
      (pkgs.callPackage ./pi-plugins/pi-context-view.nix {})
      (pkgs.callPackage ./pi-plugins/pi-hostname.nix {})
      (pkgs.callPackage ./pi-plugins/pi-elapsed.nix {})
    ];
    extraEnv = {
      PONYTAIL_HIDE_STATUS = "1";
    };
  };
}
