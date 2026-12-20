{
  my,
  config,
  lib,
  ...
}: let
  cfg = config.my.services.kiwix-mcp;
  kiwixCfg = config.my.services.kiwix;

  # renovate: datasource=docker packageName=ghcr.io/cameronrye/openzim-mcp
  imageVersion = "3.5.2";
  dataDir = "/var/lib/kiwix-mcp";
  uid = 2013;
  # The image's default HTTP port; exposure is decided by the port mapping.
  containerPort = 8000;
in {
  options.my.services.kiwix-mcp = let
    serviceName = "Kiwix MCP";
  in {
    enable = lib.mkEnableOption serviceName;
    user = my.lib.options.mkUserOption serviceName;
    group = my.lib.options.mkGroupOption serviceName;
    address = my.lib.options.mkAddressOption serviceName;
    port = my.lib.options.mkPortOption serviceName 8108;
    openFirewall = my.lib.options.mkOpenFirewallOption serviceName;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;
    allowedLoopbackPorts = my.lib.options.mkAllowedLoopbackPortsOption serviceName;
    environmentFiles = my.lib.options.mkEnvironmentFilesOption serviceName;

    mode = lib.mkOption {
      type = lib.types.enum ["simple" "advanced"];
      default = "simple";
      description = ''
        Tool surface offered to the model. "simple" exposes a single
        natural-language query tool; "advanced" exposes all eight
        specialized tools plus prompts and resources. Small models
        do better with "simple".
      '';
    };

    zimPath = lib.mkOption {
      type = lib.types.path;
      default = kiwixCfg.libraryPath;
      defaultText = lib.literalExpression "config.my.services.kiwix.libraryPath";
      description = ''
        Directory of ZIM files the server reads, mounted read-only
        into the container. The server never writes to it.
      '';
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      assertions = [
        {
          assertion = kiwixCfg.enable;
          message = "my.services.kiwix-mcp requires my.services.kiwix to be enabled.";
        }
      ];

      networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [cfg.port];

      virtualisation.oci-containers.containers.kiwix-mcp = {
        image = "ghcr.io/cameronrye/openzim-mcp:${imageVersion}";
        autoStart = true;
        ports = ["${cfg.address}:${builtins.toString cfg.port}:${builtins.toString containerPort}"];
        volumes = ["${cfg.zimPath}:/data:ro"];
        # OPENZIM_MCP_AUTH_TOKEN comes from here. Inside the container
        # the server must bind 0.0.0.0 — pasta delivers the published
        # port to the container's eth0, not its loopback — and it
        # refuses non-loopback binds without a token, so the container
        # fails to start when this is empty (fail closed).
        inherit (cfg) environmentFiles;
        environment =
          {
            OPENZIM_MCP_TRANSPORT = "http";
            # Only cfg.address:cfg.port is published to the host, so
            # exposure is limited to that address.
            OPENZIM_MCP_HOST = "0.0.0.0";
            OPENZIM_MCP_PORT = builtins.toString containerPort;
            # The image bakes in "advanced"; set it explicitly so the
            # option always wins.
            OPENZIM_MCP_TOOL_MODE = cfg.mode;
          }
          // lib.optionalAttrs (cfg.reverseProxy.domain != null) {
            # The server validates the Host header against an allow-list
            # (DNS-rebinding protection); Caddy forwards the public domain,
            # so it must be added there.
            OPENZIM_MCP_ALLOWED_HOSTS = builtins.toJSON [cfg.reverseProxy.domain];
          };
        # The image hardcodes appuser (uid 10001) and supports no
        # PUID/PGID, so --userns=keep-id is omitted: keep-id maps only
        # the host user, leaving the image's uid unmapped. The default
        # user namespace maps the whole uid range into the podman
        # user's subuid range.
        extraOptions =
          my.lib.ociContainers.mkLoopbackNetworkOptions cfg.allowedLoopbackPorts
          ++ [
            "--cap-drop=ALL"
            "--security-opt=no-new-privileges"
          ];
        podman.user = cfg.user;
      };

      systemd.tmpfiles.rules = [
        "d '${dataDir}' 0750 ${cfg.user} ${cfg.group} - -"
      ];

      my.services.caddy.reverseProxyHosts = my.lib.caddy.mkReverseProxy cfg;
    }

    (my.lib.ociContainers.mkRootlessPodmanUser {
      inherit (cfg) user group;
      home = dataDir;
      inherit uid;
    })
  ]);
}
