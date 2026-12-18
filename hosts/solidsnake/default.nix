# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ self, config, sources, lib, pkgs, user, ... }:

let

  hostname = "solidsnake";
  # must be one of the .nix files in modules/platform
  platform = "server";

  primary-eth="enP4p65s0";

  secrets = import "${sources.prawnix-secrets-solidsnake}/default.nix";
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      # /mnt/data configuration
      ./data-disks.nix
      # secrets
      ./sops.nix
      # wireguard host-tunnel config
      ./host-tunnel.nix
      # ups configuration
      ./ups.nix
      # disko
      "${sources.disko}/module.nix"
      # platform specific configuration
      (self + /modules/platform/${platform}.nix)
      # application suite
      (self + /modules/applications/minimal-dev.nix)
    ];

  # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
  boot.loader.grub.enable = false;
  # Enables the generation of /boot/extlinux/extlinux.conf
  boot.loader.generic-extlinux-compatible.enable = true;

  # need to explicitly tell extlinuix to use the correct dtb
  hardware.deviceTree.name = "rockchip/rk3588-friendlyelec-cm3588-nas.dtb";

  networking.hostName = "${hostname}"; # Define your hostname.

  # install disko-mount
  # use this to mount the data disks created by data-disks.nix
  environment.systemPackages = [
    config.system.build.mount # disko-mount
    pkgs.borgbackup
    pkgs.btrfs-progs
    pkgs.cryptsetup
    pkgs.lshw
    pkgs.msmtp # for sending emails on borg backup success/failure
    pkgs.usbutils
    pkgs.yt-dlp
  ];

  # user for docker to run as for files
  # it needs r/w access to, like configs
  users ={
    groups = {
        dockerdata = {
            gid = 1002;
          };
    };
    users.dockerdata = {
      isSystemUser = true;
      group = "dockerdata";
      uid = 1002;
      description = "${user}";
    };
  };

  # add main user to dockerdata group
  users.users.${user} = {
    extraGroups = [ "dockerdata" ];
  };

  networking.firewall.allowedTCPPorts = [
    # open web ports for ssl reverse proxy host mode docker
    80
    443

    # open web ports for syncthing host mode docker
    # https://github.com/syncthing/syncthing/blob/main/README-Docker.md#discovery
    8384
    22000

    # open ports for mumble docker
    64738

    # open ports for borg server docker
    2221
  ];

  networking.firewall.allowedUDPPorts = [
    # open web ports for syncthing host mode docker
    # https://github.com/syncthing/syncthing/blob/main/README-Docker.md#discovery
    22000
    21027

    # open ports for mumble docker
    64738

    # open ports for borg server docker
    2221

  ];

  # btrfs configuration
  # services.btrfs.autoScrub.enable = true;

# local borg backup filesystem mount
 fileSystems."/mnt/local_backup" = {
   device = "/dev/disk/by-id/usb-WD_Elements_25A3_56594A53424A504D-0:0-part1";
   fsType = "ext4";
   options = [
      "defaults"
      "nofail" # ensure that systemd failing to mount this doesn't send us to emergency mode
   ];
 };

  # really handy when something misbehaves
  # systemd.services."systemd-networkd".environment.SYSTEMD_LOG_LEVEL = "debug";

  systemd.network = {
    wait-online.enable = false;
    networks."30-${primary-eth}" = {
      matchConfig.Name = "${primary-eth}";
      # acquire a DHCP lease on link up
      networkConfig.DHCP = "yes";
      networkConfig.IPv6AcceptRA = "yes";
      ipv6AcceptRAConfig= {
        Token="static:::cafe"; # stick the "::cafe" suffix on our assigned IPV6 prefix
        DHCPv6Client = "always";
        UseDNS = true;
      };
      linkConfig = {
        MACAddress =  "9A:B7:87:E9:27:AB"; # explicitly set the hardware address to override the hardware address we set in the initrd
      };

      # this port is not always connected and not required to be online
      linkConfig.RequiredForOnline = "no";
    };
  };
  networking.useNetworkd = true; #without this, dhcpd is also ran which causes conflicts
  # dont use networkmanager on server
  networking.networkmanager.enable = lib.mkForce false;


  #TODO REMOVE. this duplicates what we do in the systemd.network config

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
# Networking configuration
  networking = {
    useDHCP = lib.mkDefault false;
    interfaces.${primary-eth} = {
        macAddress = "9a:b7:87:e9:27:ab";
        useDHCP = lib.mkDefault true;
      };
  };

# borg backup services and timers
  systemd.services.local-borg-backup = {
     wantedBy = [ "multi-user.target" ];
     after = [ "data.mount" "mnt-local_backup.mount" ];
      description = "Run borg to backup /data/* to /mnt/local_backup/borg-backups";
      serviceConfig = {
        Environment = "PATH=/run/current-system/sw/bin";
        ExecStart = ''${./create_local_backups.sh} ${secrets.borgbackup.notify-emailaddress} ${config.sops.secrets."borg/email_msmtp_conf".path}'';
      };
   };

  # run local backups daily ~10 minutes after 10
  systemd.timers.local-borg-backup = {
    description = "Timer to run local-borg-backup.service nightly";
    wantedBy = [ "timers.target" ];
    timerConfig = {
        Unit = "local-borg-backup.service";
        OnCalendar = "*-*-* 10:10:00";
        Persistent = true;
        RandomizedDelaySec = 300;
      };
  };

# remote unlock
  boot.initrd = {
    systemd = {
      # Configure networking using systemd's network manager

      # if you don't need to override any of the
      # normal running systems network interface configuration
      # you can remove this section
      network = {
        enable = true;
        # mkForce is required to override the normal systems
        # MAC and hostname
        networks =  lib.mkForce {
          "${primary-eth}" =  {
            matchConfig = {
              Name = "${primary-eth}";  # Matches the network interface by name
            };
            networkConfig = {
              DHCP = "yes";  # Enable DHCP
            };
            # set a different mac address for the initrd so the router
            # can assign a different static ip for the initrd
            # this ensures that any open ports on the router, which
            # route to the server during normal operation, are not
            # routed to the servers initrd
            linkConfig = {
              MACAddress =  "d2:c5:07:41:ad:80";
            };
            # set a different hostname for the initrd to differentiate
            # it from the normal-running system
            dhcpV4Config = {
              Hostname =  "${hostname}-decrypt";
            };
            dhcpV6Config = {
              Hostname = "${hostname}-decrypt";
            };
          };
        };
      };
    };

    # Configure SSH access during early boot
    network = {
      enable = true;
      ssh = {
        enable = true;
        port = 2222;  # Use a non-standard port for security
        # Only allow running the unlock service when connecting via SSH
        authorizedKeys = [
          ''command="systemctl default" ${secrets.initrd.authorized_key.primary}''
          ''command="systemctl default" ${secrets.initrd.authorized_key.secondary}''
        ];
        # Location of the SSH host key
        # TODO document creating a key here as part of setup
        # sudo ssh-keygen -t ed25519 -f /etc/ssh/initrd_ssh_host_ed25519_key -C "eva@host"
        hostKeys = [ secrets.initrd.host_key ];
      };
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
  system.stateVersion = "25.05"; # Did you read the comment?

}
