{
  my,
  config,
  lib,
  ...
}: let
  cfg = config.my.services.downtify;

  # renovate: datasource=docker packageName=ghcr.io/henriquesebastiao/downtify
  imageVersion = "3.14.0";
  dataDir = "/var/lib/downtify";
  uid = 2012;
in {
  options.my.services.downtify = let
    serviceName = "Downtify";
  in {
    enable = lib.mkEnableOption serviceName;
    user = my.lib.options.mkUserOption serviceName;
    group = my.lib.options.mkGroupOption serviceName;
    address = my.lib.options.mkAddressOption serviceName;
    port = my.lib.options.mkPortOption serviceName 8000;
    openFirewall = my.lib.options.mkOpenFirewallOption serviceName;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;
    environmentFiles = my.lib.options.mkEnvironmentFilesOption serviceName;

    mediaDir = lib.mkOption {
      type = lib.types.path;
      example = "/path/to/media";
      description = "The path to the directory where ${serviceName} should store downloaded music.";
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [cfg.port];

      virtualisation.oci-containers.containers.downtify = {
        image = "ghcr.io/henriquesebastiao/downtify:${imageVersion}";
        autoStart = true;
        ports = ["${cfg.address}:${toString cfg.port}:${toString cfg.port}"];
        volumes = [
          "${dataDir}/data:/data"
          "${cfg.mediaDir}:/downloads"
        ];
        environment = {
          DOWNTIFY_PORT = toString cfg.port;
          HOME = "/data";
          XDG_CACHE_HOME = "/data/cache";
          TZ = config.time.timeZone;
        };
        inherit (cfg) environmentFiles;
        extraOptions = [
          "--userns=keep-id"
          "--cap-drop=ALL"
          "--security-opt=no-new-privileges"
        ];
        podman.user = cfg.user;
      };

      systemd.tmpfiles.rules = [
        "d '${dataDir}' 0750 ${cfg.user} ${cfg.group} - -"
        "d '${dataDir}/data' 0750 ${cfg.user} ${cfg.group} - -"
        "d '${dataDir}/data/cache' 0750 ${cfg.user} ${cfg.group} - -"
        "d '${cfg.mediaDir}' 0775 ${cfg.user} ${cfg.group} - -"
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
