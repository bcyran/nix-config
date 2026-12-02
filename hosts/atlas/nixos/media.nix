{
  config,
  my,
  ...
}: let
  inherit (my.lib.const.paths.atlas) downloads media;
  inherit (my.lib.network) mkCidr;
  intraDomain = my.lib.const.domains.intra;
  mediaGroup = "media";
  vpnNs = "airvpn";
in {
  sops.secrets = {
    airvpn_conf_file = {
      restartUnits = ["airvpn.service"];
    };
    transmission_credentials_file = {
      reloadUnits = ["transmission.service"];
    };
    sonarr_api_key = {
      restartUnits = ["recyclarr.service"];
    };
    radarr_api_key = {
      restartUnits = ["recyclarr.service"];
    };
    bookorbit_env_file = {
      owner = "bookorbit";
      restartUnits = [
        "bookorbit.service"
        "bookorbit-migrate.service"
      ];
    };
    jellystat_env_file = {
      restartUnits = ["jellystat.service"];
    };
    pinchflat_env_file = {
      restartUnits = ["pinchflat.service"];
    };
    spotdl_env_file = {
      restartUnits = ["spotdl.service"];
    };
  };

  my.configurations.vpnConfinement = {
    enable = true;
    wireguardConfigFile = config.sops.secrets.airvpn_conf_file.path;
    namespaceName = vpnNs;
    # Allow Sonarr/Radarr (inside the VPN namespace) to reach SABnzbd, which
    # intentionally runs outside the VPN, via Caddy on the LAN/bridge.
    allowedEgress = [(mkCidr my.lib.const.lan.devices.atlas.ip 32)];
  };

  my.services = {
    transmission = {
      enable = true;
      reverseProxy.domain = "transmission.${intraDomain}";
      downloadsDir = "${downloads}/torrents";
      credentialsFile = config.sops.secrets.transmission_credentials_file.path;
      peerPort = 24334;
      group = mediaGroup;
      vpnNamespace = vpnNs;
      extraSettings = {
        speed-limit-down-enabled = true;
        speed-limit-down = 40000;
        speed-limit-up-enabled = true;
        speed-limit-up = 20000;
      };
    };
    sabnzbd = {
      enable = true;
      reverseProxy.domain = "sabnzbd.${intraDomain}";
      group = mediaGroup;
      extraSettings = {
        misc = {
          bandwidth_max = "110MB/s";
          bandwidth_perc = 70;
          cache_limit = "4G";
        };
      };
    };
    prowlarr = {
      enable = true;
      reverseProxy.domain = "prowlarr.${intraDomain}";
      vpnNamespace = vpnNs;
    };
    flaresolverr = {
      enable = true;
      reverseProxy.domain = "flaresolverr.${intraDomain}";
      vpnNamespace = vpnNs;
    };
    sonarr = {
      enable = true;
      reverseProxy.domain = "sonarr.${intraDomain}";
      group = mediaGroup;
      vpnNamespace = vpnNs;
      mediaDir = "${media}/tv";
    };
    radarr = {
      enable = true;
      reverseProxy.domain = "radarr.${intraDomain}";
      group = mediaGroup;
      vpnNamespace = vpnNs;
      mediaDir = "${media}/movies";
    };
    lidarr = {
      enable = true;
      reverseProxy.domain = "lidarr.${intraDomain}";
      group = mediaGroup;
      vpnNamespace = vpnNs;
      mediaDir = "${media}/music/lidarr";
    };
    downtify = {
      enable = true;
      reverseProxy.domain = "downtify.${intraDomain}";
      group = mediaGroup;
      mediaDir = "${media}/music/youtube";
    };
    pinchflat = {
      enable = true;
      reverseProxy.domain = "pinchflat.${intraDomain}";
      environmentFile = config.sops.secrets.pinchflat_env_file.path;
      group = mediaGroup;
      mediaDir = "${media}/youtube";
    };
    bazarr = {
      enable = true;
      reverseProxy.domain = "bazarr.${intraDomain}";
      group = mediaGroup;
      vpnNamespace = vpnNs;
    };
    jellyfin = {
      enable = true;
      reverseProxy.domain = "jellyfin.${intraDomain}";
      group = mediaGroup;
    };
    jellyseerr = {
      enable = true;
      reverseProxy.domain = "jellyseerr.${intraDomain}";
    };
    profilarr = {
      enable = true;
      reverseProxy.domain = "profilarr.${intraDomain}";
      parser.enable = true;
    };
    cleanuparr = {
      enable = true;
      reverseProxy.domain = "cleanuparr.${intraDomain}";
    };
    jellystat = {
      enable = true;
      environmentFiles = [config.sops.secrets.jellystat_env_file.path];
      reverseProxy.domain = "jellystat.${intraDomain}";
    };
    bookorbit = {
      enable = true;
      environmentFile = config.sops.secrets.bookorbit_env_file.path;
      reverseProxy.domain = "bookorbit.${intraDomain}";
    };
    audiobookshelf = {
      enable = true;
      group = mediaGroup;
      reverseProxy.domain = "audiobookshelf.${intraDomain}";
    };
    kiwix = {
      enable = true;
      libraryPath = "${media}/kiwix";
      reverseProxy.domain = "kiwix.${intraDomain}";
    };
  };
}
