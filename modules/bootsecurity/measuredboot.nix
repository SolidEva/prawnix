{ ... }:

{
  boot.lanzaboote = {
    configurationLimit = 4;
    measuredBoot = {
      enable = true;
      pcrs = [
        0
        4
        7
      ];
    };
  };
}
