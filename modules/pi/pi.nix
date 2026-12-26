# pi settings and plugins come from the nix store and all mutable state
# (sessions auth project trust) — lives in the user's home)
#
# pi writes some runtime state into PI_CODING_AGENT_DIR, so we cant
# put the whole dir in the nix store
# instead symlink settings.json mcp.json SYSTEM.md APPEND_SYSTEM.md models.json
# at runtime
#
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.pi-coding-agent;

  json = pkgs.formats.json { };

  configDir = pkgs.linkFarm "pi-agent-config" (
    [
      {
        name = "settings.json";
        path = json.generate "pi-settings.json" (
          cfg.settings
          // {
            # local pi packages are loaded in place from the store
            packages = (cfg.settings.packages or [ ]) ++ (map (p: "${p}") cfg.plugins);
          }
        );
      }
    ]
    ++ (lib.mapAttrsToList (name: path: { inherit name path; }) (
      lib.optionalAttrs (cfg.mcpServers != { }) {
        "mcp.json" = json.generate "pi-mcp.json" { mcpServers = cfg.mcpServers; };
      }
      // lib.optionalAttrs (cfg.models != { }) {
        "models.json" = json.generate "pi-models.json" cfg.models;
      }
      // lib.optionalAttrs (cfg.systemPrompt != null) {
        "SYSTEM.md" = pkgs.writeText "pi-SYSTEM.md" cfg.systemPrompt;
      }
      // lib.optionalAttrs (cfg.appendSystemPrompt != null) {
        "APPEND_SYSTEM.md" = pkgs.writeText "pi-APPEND_SYSTEM.md" cfg.appendSystemPrompt;
      }
    ))
  );

  seeder = pkgs.writeShellScriptBin "pi-seed-agent-dir" (''
    set -eu
    shopt -s nullglob
    agent_dir="''${PI_CODING_AGENT_DIR:-''${HOME:?}/.pi/agent}"
    mkdir -p "$agent_dir"
    # all managed files are symlinks: config is immutable, zero drift
    for name in settings.json mcp.json SYSTEM.md APPEND_SYSTEM.md models.json; do
      [ -e "${configDir}/$name" ] || continue
      ln -sfn "${configDir}/$name" "$agent_dir/$name"
    done
  '' + lib.optionalString (cfg.sessionDir != null) ''
    export PI_CODING_AGENT_SESSION_DIR="''${PI_CODING_AGENT_SESSION_DIR:-${cfg.sessionDir}}"
  '');

  wrapped = pkgs.symlinkJoin {
    name = "pi-coding-agent-split";
    paths = [ cfg.package ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/pi" \
        ${lib.escapeShellArgs (lib.concatLists (lib.mapAttrsToList (name: value: [ "--set"
 name value ]) cfg.extraEnv))} \
        --run "${seeder}/bin/pi-seed-agent-dir"
    '';
  };
in
{
  options.programs.pi-coding-agent = {
    enable = lib.mkEnableOption "pi coding agent with store-seeded configuration";

    package = lib.mkPackageOption pkgs "pi-coding-agent" { };

    sessionDir = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      # escaped so $HOME survives the build and expands at runtime
      example = "\$HOME/.local/state/pi/sessions";
      description = "Move sessions out of the agent dir; null keeps pi's default.";
    };

    settings = lib.mkOption {
      type = json.type;
      default = { };
      description = "Attrs for the agent dir's settings.json (symlinked; pi features that write it, such as /settings and pi install, fail with EROFS).";
    };

    plugins = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Local pi packages (derivations) appended to settings.packages.";
    };

    mcpServers = lib.mkOption {
      type = json.type;
      default = { };
      description = "Attrs for the agent dir's mcp.json under mcpServers (symlinked; `pi auth login radius` fails with EROFS).";
    };

    models = lib.mkOption {
      type = json.type;
      default = { };
      description = "Attrs for the agent dir's models.json (symlinked when set; otherwise untouched).";
    };

    systemPrompt = lib.mkOption {
      type = lib.types.nullOr lib.types.lines;
      default = null;
      description = "Replaces pi's default system prompt (SYSTEM.md, symlinked).";
    };

    appendSystemPrompt = lib.mkOption {
      type = lib.types.nullOr lib.types.lines;
      default = null;
      description = "Appended to pi's system prompt (APPEND_SYSTEM.md, symlinked).";
    };

    extraEnv = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        PONYTAIL_HIDE_STATUS = "1";
      };
      description = "Extra environment variables set in the wrapped `pi`.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ wrapped ];
  };
}
