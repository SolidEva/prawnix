# laptop platform specific configuration
{ ... }:


{

  imports =
    [
      ./default.nix
    ];

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable bluetooth
  hardware.bluetooth.enable = true;
  #hardware.bluetooth.powerOnBoot = true;

  # use power-profiles-daemon on laptops to manage battery usage
  services.power-profiles-daemon.enable = true;

  # dont shut down on a quick power button press
  # hold still works as expected
  services.logind.settings.Login.HandlePowerKey = "ignore";

  # more reliable ssh to rex on flaky connections
  programs.ssh.extraConfig = ''
    Host rex
      ServerAliveInterval 15
      ServerAliveCountMax 3
      TCPKeepAlive yes
      Compression yes
      ControlPath ~/.ssh/cm-%r@%h:%p
      ControlMaster auto
      ControlPersist 10m
  '';
}
