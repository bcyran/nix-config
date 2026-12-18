{
  my,
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.services.glances;

  glancesConfig = (pkgs.formats.ini {}).generate "glances.conf" {
    outputs.webui_allowed_hosts = lib.concatStringsSep "," (
      ["localhost" "127.0.0.1" "[::1]"]
      ++ lib.optional (cfg.reverseProxy.domain != null) cfg.reverseProxy.domain
    );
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
  };

  config = lib.mkIf cfg.enable {
    services.glances = {
      enable = true;
      inherit (cfg) port openFirewall;
      extraArgs = ["-B=${cfg.address}" "--webserver" "--config" "${glancesConfig}"];
    };

    my.services.caddy.reverseProxyHosts = my.lib.caddy.mkReverseProxy cfg;
  };
}
