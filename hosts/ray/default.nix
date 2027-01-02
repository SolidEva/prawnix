{ self, sources, pkgs, ... }:

{
  environment.systemPackages = [
    pkgs.vim
    pkgs.helix
    pkgs.git
    pkgs.uv
    pkgs.huggingface-cli
    pkgs.macmon
    pkgs.mactop # can do memory bandwidth?
    pkgs.tmux
    pkgs.llama-cpp
    pkgs.utm
  ];

  # Necessary for using flakes on this system.
  nix.settings.experimental-features = "nix-command flakes";
  nix.package = pkgs.lix;

  services.openssh = {
    enable = true;
    extraConfig = ''
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      ChallengeResponseAuthentication no
      PermitRootLogin no
    '';
  };

  system.checks.verifyNixPath = false;

  # Enable alternative shell support in nix-darwin.
  programs.fish.enable = true;

  # Set Git commit hash for darwin-version.
  system.configurationRevision = self.rev or self.dirtyRev or null;

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;

  # The platform the configuration will be used on.
  nixpkgs.hostPlatform = "aarch64-darwin";
}

