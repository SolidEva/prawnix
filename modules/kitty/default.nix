
{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    kitty
  ];

  environment.etc = {
    "xdg/kitty/kitty.conf".source = ./kitty.conf;
  };
  environment.etc = {
    "xdg/kitty/themes/rose-pine-dawn.conf".source = ./rose-pine-dawn.conf;
  };

}
