{
  my,
  config,
  lib,
  ...
}: let
  cfg = config.my.services.profilarr;

  # renovate: datasource=docker packageName=ghcr.io/dictionarry-hub/profilarr
  imageVersion = "2.3.1";
  dataDir = "/var/lib/profilarr";
  uid = 2011;
in {
  options.my.services.profilarr = let
    serviceName = "Profilarr";
  in {
    enable = lib.mkEnableOption serviceName;
    user = my.lib.options.mkUserOption serviceName;
    group = my.lib.options.mkGroupOption serviceName;
    address = my.lib.options.mkAddressOption serviceName;
    port = my.lib.options.mkPortOption serviceName 6868;
    openFirewall = my.lib.options.mkOpenFirewallOption serviceName;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;
    allowedLoopbackPorts = my.lib.options.mkAllowedLoopbackPortsOption serviceName;
    environmentFiles = my.lib.options.mkEnvironmentFilesOption serviceName;

    parser = {
      enable = lib.mkEnableOption "Profilarr parser (required for custom format and quality profile testing)";
      port = my.lib.options.mkPortOption "Profilarr parser" 6869;
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [cfg.port];

      virtualisation.oci-containers.containers =
        {
          profilarr = {
            image = "ghcr.io/dictionarry-hub/profilarr:${imageVersion}";
            autoStart = true;
            ports = ["${cfg.address}:${toString cfg.port}:6868"];
            volumes = [
              "${dataDir}/config:/config"
            ];
            environment =
              {
                PUID = toString config.users.users.${cfg.user}.uid;
                PGID = toString config.users.groups.${cfg.group}.gid;
                ORIGIN = "https://${cfg.reverseProxy.domain}";
              }
              // lib.optionalAttrs cfg.parser.enable {
                PARSER_HOST = "127.0.0.1";
                PARSER_PORT = toString cfg.parser.port;
              };
            inherit (cfg) environmentFiles;
            extraOptions =
              my.lib.ociContainers.mkLoopbackNetworkOptions
              (cfg.allowedLoopbackPorts ++ lib.optional cfg.parser.enable cfg.parser.port)
              ++ [
                "--userns=keep-id"
                "--cap-drop=ALL"
                "--security-opt=no-new-privileges"
              ];
            podman.user = cfg.user;
          };
        }
        // lib.optionalAttrs cfg.parser.enable {
          profilarr-parser = {
            image = "ghcr.io/dictionarry-hub/profilarr-parser:${imageVersion}";
            autoStart = true;
            ports = ["127.0.0.1:${toString cfg.parser.port}:5000"];
            extraOptions = [
              "--userns=keep-id"
              "--cap-drop=ALL"
              "--security-opt=no-new-privileges"
            ];
            podman.user = cfg.user;
          };
        };

      systemd.tmpfiles.rules = [
        "d '${dataDir}' 0750 ${cfg.user} ${cfg.group} - -"
        "d '${dataDir}/config' 0750 ${cfg.user} ${cfg.group} - -"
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
