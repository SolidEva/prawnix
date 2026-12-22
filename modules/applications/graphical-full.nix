# general applications
{ pkgs, user, sources, ... }:
let
  minnixsoda = pkgs.callPackage "${sources.minnixsoda}/nix/package.nix" {};
in
{
  imports =
  [
    # smaller configs
    ./minimal-dev.nix
    ./graphical.nix

    # application specific configs
    # these might be desirable in a smaller config
    # and require more than just a one line change to include
    ./configs/syncthing.nix
  ];


# Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    # extra apps
    android-tools
    anki
    arp-scan
    borgbackup
    chromium
    cinny-desktop
    deezer-desktop
    devcontainer # used for zmk build
    drawio
    element-desktop
    easyeffects # improve sound
    ffmpeg
    ghidra
    mediainfo
    mumble
    nvme-cli
    pdftk
    pdfchain
    sabnzbd
    signal-desktop
    smartmontools
    telegram-desktop
    thunderbird
    tlp # power monitoring
    transmission_4-gtk
    vorta
    wireshark
    yt-dlp
    minnixsoda
  ];

  users.users.${user}.extraGroups = ["adbusers" "kvm"]; # for android dev

  # required for element desktop
  services.gnome.gnome-keyring.enable = true;
}
