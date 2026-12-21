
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

  # kitty assumes the world has kitty, which is unfortunately not true
  # could use the ssh kitten to copy over the terminfo, but not all hosts
  # can be arbitrarily modified to use it at runtime
  # and wrapping ssh is nasty business
  # downside to this is some kitty features not working over ssh
  # this seems like the least evil solution
  programs.ssh.extraConfig = ''
    Host *
      SetEnv TERM=xterm-256color
  '';

}
