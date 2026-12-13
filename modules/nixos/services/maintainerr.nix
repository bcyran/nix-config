{
  my,
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.services.maintainerr;

  dataDir = "/var/lib/maintainerr";
in {
  options.my.services.maintainerr = let
    serviceName = "Maintainerr";
  in {
    enable = lib.mkEnableOption serviceName;
    address = my.lib.options.mkAddressOption serviceName;
    port = my.lib.options.mkPortOption serviceName 6246;
    openFirewall = my.lib.options.mkOpenFirewallOption serviceName;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [cfg.port];

    systemd.services.maintainerr = {
      description = "Maintainerr - Rules-based media library maintenance tool";
      after = ["network-online.target"];
      wants = ["network-online.target"];
      wantedBy = ["multi-user.target"];

      environment = {
        DATA_DIR = dataDir;
        UI_HOSTNAME = cfg.address;
        UI_PORT = toString cfg.port;
      };

      serviceConfig = {
        ExecStart = lib.getExe pkgs.maintainerr;
        Restart = "on-failure";

        DynamicUser = true;
        StateDirectory = "maintainerr";

        # Hardening
        CapabilityBoundingSet = "";
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateDevices = true;
        PrivateMounts = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHome = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectSystem = "strict";
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
          "AF_NETLINK"
        ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
      };
    };

    my.services.caddy.reverseProxyHosts = my.lib.caddy.mkReverseProxy cfg;
  };
}
