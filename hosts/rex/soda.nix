{
  pkgs,
  sources,
  self,
  user,
  ...
}:
let
  secrets = import "${sources.prawnix-secrets-rex}/default.nix";
in
{
  imports = [
    "${sources.minnixsoda}/nix/nixos-module.nix"
  ];

  users.users.${user}.extraGroups = [ "kvm" ];

  environment.systemPackages = [
    (pkgs.callPackage "${sources.minnixsoda}/nix/package.nix" { })
  ];

  minnixsoda = {
    providers = {
      eternalseptember = {
        api = "openai";
        baseUrl = "http://ray:8080/v1";
        # auth = TODO
      };
      bigprovider = {
        api = "openai";
        baseUrl = secrets.llm.bigprovider.url;
        auth = {
          command = [
            "cat"
            "/home/eva/.config/llm/bigprovider"
          ];
        };
      };
    };

    vms = {
      localvm = {
        cpus = 12;
        mem = "12G";
        disk = "100G";
        homeDisk = "10G";
        persist = "full";

        nixpkgs = sources.nixpkgs-unstable;
        packages = [
          pkgs.git
          pkgs.helix
          pkgs.coreutils
          pkgs.bashInteractive
          pkgs.ripgrep
          pkgs.python3
        ];

        extraConfig = {
          imports = [ (self + /modules/pi/soda-pi-qwen.nix) ];
          programs.git.enable = true;

          # make running random things in development shells a bit easier
          # programs.nix-ld.enable = true;
          virtualisation.docker = {
            enable = true;
            # hack around tiny rootfs in sodabox
            daemon.settings = {
              data-root = "/var/work/docker";
            };
          };
        };

        policy = {
          rules = [
            {
              kind = "domain";
              name = "channels.nixos.org";
              ports = "443";
            }
            {
              kind = "domain";
              name = "github.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "cache.nixos.org";
              ports = "443";
            }
            {
              kind = "domain";
              name = "duckduckgo.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "google.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "duckduckgo.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "reddit.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "searx.be";
              ports = "443";
            }
            {
              kind = "domain";
              name = "releases.nixos.org";
              ports = "443";
            }
          ];
        };

        gateway = {
          enable = true;
          quota = "unlimited";
          models = [
            {
              alias = "default";
              provider = "eternalseptember";
              model = "esept-big";
            }
          ];
        };
      };

      bigvm = {
        cpus = 12;
        mem = "12G";
        disk = "100G";
        homeDisk = "10G";
        persist = "full";

        nixpkgs = sources.nixpkgs-unstable;
        packages = [
          pkgs.git
          pkgs.helix
          pkgs.coreutils
          pkgs.bashInteractive
          pkgs.ripgrep
          pkgs.python3
        ];

        extraConfig = {
          imports = [ (self + /modules/pi/soda-pi-glm.nix) ];
          programs.git.enable = true;

          # make running random things in development shells a bit easier
          # programs.nix-ld.enable = true;
          virtualisation.docker = {
            enable = true;
            # hack around tiny rootfs in sodabox
            daemon.settings = {
              data-root = "/var/work/docker";
            };
          };
        };

        policy = {
          rules = [
            {
              kind = "domain";
              name = "channels.nixos.org";
              ports = "443";
            }
            {
              kind = "domain";
              name = "github.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "cache.nixos.org";
              ports = "443";
            }
            {
              kind = "domain";
              name = "duckduckgo.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "google.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "duckduckgo.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "reddit.com";
              ports = "443";
            }
            {
              kind = "domain";
              name = "searx.be";
              ports = "443";
            }
            {
              kind = "domain";
              name = "releases.nixos.org";
              ports = "443";
            }
          ];
        };

        gateway = {
          enable = true;
          quota = "unlimited";
          models = [
            {
              alias = "default";
              provider = "bigprovider";
              model = "glm-latest";
            }
          ];
        };
      };
    };
  };
}
