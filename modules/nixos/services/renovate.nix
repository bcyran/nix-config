{
  pkgs,
  config,
  lib,
  ...
}: let
  cfg = config.my.services.renovate;
in {
  options.my.services.renovate = let
    serviceName = "Renovate dependency updater";
  in {
    enable = lib.mkEnableOption serviceName;

    endpoint = lib.mkOption {
      type = lib.types.str;
      example = "https://forgejo.example.com/api/v1/";
      description = "The URL of the Forgejo API endpoint to which Renovate connects.";
    };

    credentials = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = {};
      example = {
        RENOVATE_TOKEN = "/run/secrets/renovate-token";
      };
      description = "Credential files to pass to the Renovate service. Each attribute name is the environment variable and the value is the file path.";
    };

    schedule = lib.mkOption {
      type = with lib.types; nullOr str;
      default = "*:0/10";
      example = "*:0/15";
      description = "How often to run Renovate. See systemd.time(7) for the format.";
    };

    settings = lib.mkOption {
      type = lib.types.attrs;
      default = {};
      description = "Extra Renovate configuration merged into the global settings.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.renovate = {
      enable = true;
      inherit (cfg) schedule credentials;
      runtimePackages = with pkgs; [nix nix-update];
      settings =
        {
          platform = "forgejo";
          inherit (cfg) endpoint;
          autodiscover = true;
          # required for the postUpgradeTasks in renovate.json
          allowedCommands = [
            "^nix-update "
            "^nix run \\.#update-caddy-hash$"
          ];
        }
        // cfg.settings;
    };
  };
}
