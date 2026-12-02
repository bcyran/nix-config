{
  my,
  config,
  lib,
  ...
}: let
  cfg = config.my.services.bookorbit;
in {
  options.my.services.bookorbit = let
    serviceName = "BookOrbit";
  in {
    enable = lib.mkEnableOption serviceName;
    user = my.lib.options.mkUserOption serviceName;
    group = my.lib.options.mkGroupOption serviceName;
    address = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address at which the reverse proxy reaches BookOrbit. BookOrbit itself listens on all interfaces.";
    };
    port = my.lib.options.mkPortOption serviceName 8110;
    openFirewall = my.lib.options.mkOpenFirewallOption serviceName;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;
    environmentFile = my.lib.options.mkEnvironmentFileOption serviceName;
  };

  config = lib.mkIf cfg.enable {
    services.bookorbit = {
      enable = true;
      inherit (cfg) user group openFirewall environmentFile;
      environment = {
        PORT = cfg.port;
        APP_URL =
          if cfg.reverseProxy.domain != null
          then "https://${cfg.reverseProxy.domain}"
          else "http://${cfg.address}:${toString cfg.port}";
      };
    };

    my.services.caddy.reverseProxyHosts = my.lib.caddy.mkReverseProxy cfg;
  };
}
