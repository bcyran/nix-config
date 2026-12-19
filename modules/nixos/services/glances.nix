{
  my,
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.services.glances;

  allowedHosts =
    ["localhost" "127.0.0.1" "[::1]"]
    ++ lib.optional (cfg.reverseProxy.domain != null) cfg.reverseProxy.domain;

  glancesConfig = (pkgs.formats.ini {}).generate "glances.conf" {
    outputs = {
      webui_allowed_hosts = lib.concatStringsSep "," allowedHosts;
      mcp_allowed_hosts = lib.concatStringsSep "," allowedHosts;
      enable_mcp = cfg.mcp.enable;
    };
  };
in {
  options.my.services.glances = let
    serviceName = "Glances";
  in {
    enable = lib.mkEnableOption serviceName;
    address = my.lib.options.mkAddressOption serviceName;
    port = my.lib.options.mkPortOption serviceName 61208;
    openFirewall = my.lib.options.mkOpenFirewallOption serviceName;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;
    environmentFile = lib.mkOption {
      type = lib.types.path;
      description = ''
        Path to an environment file containing
        `GLANCES_OUTPUTS__PASSWORD=<pbkdf2 hash>` from `glances --set-password`.
      '';
    };
    mcp = {
      enable = lib.mkEnableOption "Glances MCP server";
    };
  };

  config = lib.mkIf cfg.enable {
    services.glances = {
      enable = true;
      inherit (cfg) port openFirewall;
      # nixpkgs does not include Glances' optional mcp dependency.
      package = lib.mkIf cfg.mcp.enable (
        pkgs.glances.overridePythonAttrs (old: {
          dependencies = old.dependencies ++ [pkgs.python3Packages.mcp];
        })
      );
      extraArgs = ["-B=${cfg.address}" "--webserver" "--config" "${glancesConfig}"];
    };

    systemd.services.glances.serviceConfig.EnvironmentFile = cfg.environmentFile;

    my.services.caddy.reverseProxyHosts = my.lib.caddy.mkReverseProxy cfg;
  };
}
