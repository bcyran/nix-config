{
  config,
  my,
  ...
}: let
  intraDomain = my.lib.const.domains.intra;
  servicesCfg = config.my.services;
  makeServiceDomainUrl = serviceName: "https://${servicesCfg.${serviceName}.reverseProxy.domain}";
  makeLoopbackUrl = port: "http://127.0.0.1:${toString port}";
  makeStaticHostDomainUrl = serviceName: "https://${serviceName}.${intraDomain}";
  makeServiceLoopbackUrl = serviceName: makeLoopbackUrl servicesCfg.${serviceName}.port;
in {
  services.homepage-dashboard = {
    settings = {
      hideVersion = true;
      statusStyle = "dot";
      theme = "dark";

      layout = [
        {
          "Hardware status" = {
            style = "row";
            columns = 3;
          };
        }
        {
          Applications = {
            style = "row";
            columns = 3;
          };
        }
        {
          Media = {
            style = "row";
            columns = 3;
          };
        }
        {
          AI = {
            style = "row";
            columns = 3;
          };
        }
        {
          Monitoring = {
            style = "row";
            columns = 3;
          };
        }
        {
          Backend = {
            style = "row";
            columns = 3;
          };
        }
      ];
    };

    services = [
      {
        "Hardware status" = let
          makeGlancesWidget = title: metricName: chart: {
            "${title}" = {
              widget = {
                type = "glances";
                url = makeServiceLoopbackUrl "glances";
                username = "{{HOMEPAGE_VAR_GLANCES_USERNAME}}";
                password = "{{HOMEPAGE_VAR_GLANCES_PASSWORD}}";
                version = "5";
                metric = metricName;
                refreshInterval = 3000;
                inherit chart;
              };
            };
          };
        in [
          (makeGlancesWidget "CPU" "cpu" true)
          (makeGlancesWidget "Memory" "memory" true)
          (makeGlancesWidget "Network" "network:enp6s0" true)
          (makeGlancesWidget "Root" "fs:/" false)
          (makeGlancesWidget "Fast Store" "fs:/mnt/fast_store" false)
          (makeGlancesWidget "Slow Store" "fs:/mnt/slow_store" false)
        ];
      }
      {
        "Applications" = [
          {
            Nextcloud = rec {
              description = "Personal cloud storage and productivity suite.";
              icon = "nextcloud";
              href = "https://${config.my.services.nextcloud.domain}";
              siteMonitor = href;
              widget = {
                type = "nextcloud";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_NEXTCLOUD_SERVERINFO_TOKEN}}";
                fields = ["freespace" "numfiles"];
              };
            };
          }
          {
            Immich = rec {
              description = "Photos and videos management.";
              icon = "immich";
              href = makeServiceDomainUrl "immich";
              siteMonitor = makeServiceLoopbackUrl "immich";
              widget = {
                type = "immich";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_IMMICH_API_KEY}}";
                version = 2;
                fields = ["photos" "videos" "storage"];
              };
            };
          }
          {
            Dawarich = rec {
              description = "Location and travel history tracking.";
              icon = "dawarich";
              href = makeServiceDomainUrl "dawarich";
              siteMonitor = makeServiceLoopbackUrl "dawarich";
              widget = {
                type = "customapi";
                url = "${siteMonitor}/api/v1/stats?api_key={{HOMEPAGE_VAR_DAWARICH_API_KEY}}";
                refreshInterval = 30000;
                mappings = [
                  {
                    field = "totalDistanceKm";
                    label = "Total distance";
                    format = {
                      type = "number";
                      options.maximumFractionDigits = 1;
                    };
                    suffix = " km";
                  }
                  {
                    field = "totalPointsTracked";
                    label = "Points tracked";
                    format.type = "number";
                  }
                  {
                    field = "totalCitiesVisited";
                    label = "Cities";
                    format.type = "number";
                  }
                ];
              };
            };
          }
          {
            Linkwarden = rec {
              description = "Bookmark manager.";
              icon = "linkwarden";
              href = makeServiceDomainUrl "linkwarden";
              siteMonitor = makeServiceLoopbackUrl "linkwarden";
              widget = {
                type = "linkwarden";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_LINKWARDEN_API_KEY}}";
                fields = ["links" "collections" "tags"];
              };
            };
          }
          {
            "Home Assistant" = rec {
              description = "Home automation service.";
              icon = "home-assistant";
              href = makeServiceDomainUrl "home-assistant";
              siteMonitor = makeServiceLoopbackUrl "home-assistant";
              widget = {
                type = "homeassistant";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_HASS_API_TOKEN}}";
                fields = ["people_home" "lights_on"];
              };
            };
          }
          {
            "Tandoor" = rec {
              description = "Recipe manager.";
              icon = "tandoor-recipes";
              href = makeServiceDomainUrl "tandoor";
              siteMonitor = makeServiceLoopbackUrl "tandoor";
              widget = {
                type = "tandoor";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_TANDOOR_API_KEY}}";
                fields = ["users" "recipes"];
              };
            };
          }
          {
            Forgejo = rec {
              description = "Git server.";
              icon = "forgejo";
              href = makeServiceDomainUrl "forgejo";
              siteMonitor = makeServiceLoopbackUrl "forgejo";
              widget = {
                type = "gitea";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_FORGEJO_API_TOKEN}}";
              };
            };
          }
          {
            Paperless = rec {
              description = "Document management system.";
              icon = "paperless";
              href = makeServiceDomainUrl "paperless";
              siteMonitor = makeServiceLoopbackUrl "paperless";
              widget = {
                type = "paperlessngx";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_PAPERLESS_API_KEY}}";
              };
            };
          }
          {
            Syncthing = rec {
              description = "File synchronization service.";
              icon = "syncthing";
              href = makeServiceDomainUrl "syncthing";
              siteMonitor = makeLoopbackUrl servicesCfg.syncthing.guiPort;
              widget = {
                type = "syncthing";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_SYNCTHING_API_KEY}}";
              };
            };
          }
          {
            "Uptime Kuma" = rec {
              description = "Service uptime monitoring.";
              icon = "uptime-kuma";
              href = makeServiceDomainUrl "uptime-kuma";
              siteMonitor = makeServiceLoopbackUrl "uptime-kuma";
              widget = {
                type = "uptimekuma";
                url = siteMonitor;
                slug = "intra";
              };
            };
          }
          {
            "Speedtest Tracker" = rec {
              description = "Continuous internet speed monitoring.";
              icon = "myspeed";
              href = makeServiceDomainUrl "speedtest-tracker";
              siteMonitor = makeServiceLoopbackUrl "speedtest-tracker";
              widget = {
                type = "speedtest";
                url = siteMonitor;
              };
            };
          }
          {
            "Changedetection" = rec {
              description = "Web page change monitoring.";
              icon = "https://cdn.jsdelivr.net/gh/selfhst/icons/svg/changedetection.svg";
              href = makeServiceDomainUrl "changedetection";
              siteMonitor = makeServiceLoopbackUrl "changedetection";
              widget = {
                type = "changedetectionio";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_CHANGEDETECTION_API_KEY}}";
                fields = ["diffsDetected" "totalObserved"];
              };
            };
          }
          {
            Kiwix = {
              description = "Offline ZIM archives reader.";
              icon = "kiwix";
              href = makeServiceDomainUrl "kiwix";
              siteMonitor = makeServiceLoopbackUrl "kiwix";
            };
          }
          {
            BentoPDF = {
              description = "PDF toolkit.";
              icon = "bentopdf";
              href = makeStaticHostDomainUrl "bentopdf";
              siteMonitor = makeStaticHostDomainUrl "bentopdf";
            };
          }
        ];
      }
      {
        "Media" = [
          {
            Jellyfin = rec {
              description = "Video streaming server.";
              icon = "jellyfin";
              href = makeServiceDomainUrl "jellyfin";
              siteMonitor = makeServiceDomainUrl "jellyfin";
              widget = {
                type = "jellyfin";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_JELLYFIN_API_KEY}}";
                version = 2;
                enableBlocks = false;
                enableNowPlaying = true;
                enableUser = true;
                showEpisodeNumber = true;
                expandOneStreamToTwoRows = false;
              };
            };
          }
          {
            Jellyseerr = rec {
              description = "Video requests manager.";
              icon = "jellyseerr";
              href = makeServiceDomainUrl "jellyseerr";
              siteMonitor = makeServiceDomainUrl "jellyseerr";
              widget = {
                type = "jellyseerr";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_JELLYSEERR_API_KEY}}";
                fields = ["pending" "approved" "available"];
              };
            };
          }
          {
            Jellystat = rec {
              description = "Jellyfin statistics and analytics.";
              icon = "jellystat";
              href = makeServiceDomainUrl "jellystat";
              siteMonitor = makeServiceLoopbackUrl "jellystat";
              widget = {
                type = "jellystat";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_JELLYSTAT_API_KEY}}";
                fields = ["episodes" "movies" "songs"];
              };
            };
          }
          {
            Transmission = rec {
              description = "BitTorrent client.";
              icon = "transmission";
              href = makeServiceDomainUrl "transmission";
              siteMonitor = makeServiceDomainUrl "transmission";
              widget = {
                type = "transmission";
                url = siteMonitor;
                username = "{{HOMEPAGE_VAR_TRANSMISSION_USERNAME}}";
                password = "{{HOMEPAGE_VAR_TRANSMISSION_PASSWORD}}";
              };
            };
          }
          {
            SABnzbd = rec {
              description = "Usenet downloader.";
              icon = "sabnzbd";
              href = makeServiceDomainUrl "sabnzbd";
              siteMonitor = makeServiceDomainUrl "sabnzbd";
              widget = {
                type = "sabnzbd";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_SABNZBD_API_KEY}}";
              };
            };
          }
          {
            Sonarr = rec {
              description = "TV shows manager.";
              icon = "sonarr";
              href = makeServiceDomainUrl "sonarr";
              siteMonitor = makeServiceDomainUrl "sonarr";
              widget = {
                type = "sonarr";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_SONARR_API_KEY}}";
              };
            };
          }
          {
            Radarr = rec {
              description = "Movies manager.";
              icon = "radarr";
              href = makeServiceDomainUrl "radarr";
              siteMonitor = makeServiceDomainUrl "radarr";
              widget = {
                type = "radarr";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_RADARR_API_KEY}}";
              };
            };
          }
          {
            Lidarr = rec {
              description = "Music manager.";
              icon = "lidarr";
              href = makeServiceDomainUrl "lidarr";
              siteMonitor = makeServiceDomainUrl "lidarr";
              widget = {
                type = "lidarr";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_LIDARR_API_KEY}}";
              };
            };
          }
          {
            Prowlarr = rec {
              description = "Indexer manager.";
              icon = "prowlarr";
              href = makeServiceDomainUrl "prowlarr";
              siteMonitor = makeServiceDomainUrl "prowlarr";
              widget = {
                type = "prowlarr";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_PROWLARR_API_KEY}}";
              };
            };
          }
          {
            Bazarr = rec {
              description = "Subtitles manager.";
              icon = "bazarr";
              href = makeServiceDomainUrl "bazarr";
              siteMonitor = makeServiceDomainUrl "bazarr";
              widget = {
                type = "bazarr";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_BAZARR_API_KEY}}";
              };
            };
          }
          {
            BookOrbit = rec {
              description = "E-books management.";
              icon = "https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/bookorbit.png";
              href = makeServiceDomainUrl "bookorbit";
              siteMonitor = makeServiceLoopbackUrl "bookorbit";
              widget = {
                type = "bookorbit";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_BOOKORBIT_API_KEY}}";
                fields = ["books" "authors" "reading" "finished"];
              };
            };
          }
          {
            Audiobookshelf = rec {
              description = "Podcasts and audiobooks management.";
              icon = "audiobookshelf";
              href = makeServiceDomainUrl "audiobookshelf";
              siteMonitor = makeServiceLoopbackUrl "audiobookshelf";
              widget = {
                type = "audiobookshelf";
                url = siteMonitor;
                key = "{{HOMEPAGE_VAR_AUDIOBOOKSHELF_API_KEY}}";
                fields = ["podcasts" "books"];
              };
            };
          }
          {
            Maintainerr = rec {
              description = "Rules-based media library maintenance tool.";
              icon = "maintainerr";
              href = makeServiceDomainUrl "maintainerr";
              siteMonitor = makeServiceLoopbackUrl "maintainerr";
              widget = {
                type = "maintainerr";
                url = siteMonitor;
                fields = ["itemsHandled" "episodesHandled" "moviesHandled" "reclaimable"];
              };
            };
          }
          {
            Profilarr = {
              description = "Quality profile and custom format manager for the Servarr ecosystem.";
              icon = "profilarr";
              href = makeServiceDomainUrl "profilarr";
              siteMonitor = makeServiceLoopbackUrl "profilarr";
            };
          }
          {
            Cleanuparr = {
              description = "Download manager for the Servarr ecosystem";
              icon = "cleanuparr";
              href = makeServiceDomainUrl "cleanuparr";
              siteMonitor = makeServiceLoopbackUrl "cleanuparr";
            };
          }
          {
            Downtify = {
              description = "Music downloader.";
              icon = "downtify";
              href = makeServiceDomainUrl "downtify";
              siteMonitor = makeServiceLoopbackUrl "downtify";
            };
          }
          {
            Pinchflat = {
              description = "YouTube video downloader.";
              icon = "pinchflat";
              href = makeServiceDomainUrl "pinchflat";
              siteMonitor = makeServiceDomainUrl "pinchflat";
            };
          }
        ];
      }
      {
        "AI" = [
          {
            OpenCode = {
              description = "AI coding agent server.";
              icon = "opencode";
              href = makeServiceDomainUrl "opencode";
              siteMonitor = makeServiceLoopbackUrl "opencode";
            };
          }
          {
            "Open WebUI" = {
              description = "Chat interface for LLMs.";
              icon = "open-webui";
              href = makeServiceDomainUrl "open-webui";
              siteMonitor = makeServiceLoopbackUrl "open-webui";
            };
          }
          {
            "llama-swap" = {
              description = "Local LLM models server.";
              icon = "https://cdn.jsdelivr.net/gh/selfhst/icons/svg/llama-cpp.svg";
              href = makeServiceDomainUrl "llama-swap";
              siteMonitor = "${makeServiceLoopbackUrl "llama-swap"}/health";
            };
          }
          {
            ComfyUI = {
              description = "AI image generation.";
              icon = "comfyui";
              href = makeServiceDomainUrl "comfyui";
            };
          }
        ];
      }
      {
        "Monitoring" = [
          {
            Grafana = rec {
              description = "Server metrics visualization.";
              icon = "grafana";
              href = makeServiceDomainUrl "grafana";
              siteMonitor = makeServiceLoopbackUrl "grafana";
              widget = {
                type = "grafana";
                url = siteMonitor;
                username = "{{HOMEPAGE_VAR_GRAFANA_USERNAME}}";
                fields = ["alertstriggered" "datasources"];
                password = "{{HOMEPAGE_VAR_GRAFANA_PASSWORD}}";
              };
            };
          }
          {
            Prometheus = rec {
              description = "Server metrics collection.";
              icon = "prometheus";
              href = makeServiceDomainUrl "prometheus";
              siteMonitor = makeServiceLoopbackUrl "prometheus";
              widget = {
                type = "prometheus";
                url = siteMonitor;
                fields = ["targets_up" "targets_down"];
              };
            };
          }
          {
            NetAlertX = {
              description = "Network devices monitoring.";
              icon = "netalertx";
              href = makeServiceDomainUrl "netalertx";
              siteMonitor = makeServiceLoopbackUrl "netalertx";
              widget = {
                type = "netalertx";
                url = makeLoopbackUrl servicesCfg.netalertx.graphqlPort;
                key = "{{HOMEPAGE_VAR_NETALERTX_API_TOKEN}}";
                version = 2;
              };
            };
          }
          {
            Glances = {
              description = "Live resources usage monitoring.";
              icon = "glances";
              href = makeServiceDomainUrl "glances";
              siteMonitor = makeServiceLoopbackUrl "glances";
            };
          }
          {
            Loki = {
              description = "Log aggregation service.";
              icon = "loki";
              siteMonitor = "${makeLoopbackUrl servicesCfg.loki.lokiPort}/ready";
            };
          }
          {
            Alloy = {
              description = "Log collector.";
              icon = "alloy";
              siteMonitor = "${makeLoopbackUrl servicesCfg.loki.alloyPort}/ready";
            };
          }
        ];
      }
      {
        "Backend" = [
          {
            Caddy = {
              description = "Reverse proxy and TLS termination.";
              icon = "caddy";
              siteMonitor = "${makeLoopbackUrl servicesCfg.caddy.adminPort}/reverse_proxy/upstreams";
              widget = {
                type = "caddy";
                url = "${makeLoopbackUrl servicesCfg.caddy.adminPort}";
              };
            };
          }
          {
            Blocky = {
              description = "DNS server with ad blocking.";
              icon = "blocky";
              siteMonitor = makeLoopbackUrl servicesCfg.blocky.httpPort;
              widget = {
                type = "prometheusmetric";
                url = makeServiceLoopbackUrl "prometheus";
                metrics = let
                  range = "1h";
                in [
                  {
                    label = "Queries count [${range}]";
                    query = "ceil(sum(increase(blocky_query_total[${range}])))";
                    format = {
                      type = "number";
                      options.maximumFractionDigits = 0;
                    };
                  }
                  {
                    label = "Queries blocked [${range}]";
                    query = "sum(increase(blocky_response_total{response_type='BLOCKED'}[${range}])) / sum(increase(blocky_query_total[${range}]))";
                    format = {
                      type = "number";
                      scale = 100;
                      options.maximumFractionDigits = 2;
                      suffix = "%";
                    };
                  }
                  {
                    label = "Avg. response time [${range}]";
                    query = "sum(increase(blocky_request_duration_seconds_sum[${range}])) / sum(increase(blocky_request_duration_seconds_count[${range}])) * 1000";
                    format = {
                      type = "number";
                      options.maximumFractionDigits = 2;
                      suffix = " ms";
                    };
                  }
                ];
              };
            };
          }
          {
            PostgreSQL = {
              description = "SQL database service.";
              icon = "postgresql";
              widget = {
                type = "prometheusmetric";
                url = makeServiceLoopbackUrl "prometheus";
                metrics = [
                  {
                    label = "Databases";
                    query = "count(pg_database_size_bytes)";
                    format.type = "number";
                  }
                  {
                    label = "Total size";
                    query = "sum(pg_database_size_bytes)";
                    format.type = "bytes";
                  }
                  {
                    label = "Scrape error";
                    query = "pg_exporter_last_scrape_error";
                    format.type = "text";
                  }
                ];
              };
            };
          }
          {
            CoolerControl = {
              description = "Fan and cooling control.";
              icon = "cooler-control";
              href = makeServiceDomainUrl "coolercontrol";
              siteMonitor = makeServiceLoopbackUrl "coolercontrol";
            };
          }
          {
            Cockpit = {
              description = "Web-based server administration console.";
              icon = "cockpit";
              href = makeServiceDomainUrl "cockpit";
              siteMonitor = "${makeServiceLoopbackUrl "cockpit"}/ping";
            };
          }
          {
            Joplin = {
              description = "Notes synchronization.";
              icon = "joplin";
              href = makeServiceDomainUrl "joplin";
              siteMonitor = makeServiceLoopbackUrl "joplin";
            };
          }
          {
            "ntfy.sh" = {
              description = "Push notifications service.";
              icon = "ntfy";
              href = makeServiceDomainUrl "ntfy";
              siteMonitor = makeServiceLoopbackUrl "ntfy";
            };
          }
          {
            Apprise = {
              description = "Notification services aggregator.";
              icon = "apprise";
              href = makeServiceDomainUrl "apprise";
              siteMonitor = makeServiceLoopbackUrl "apprise";
            };
          }
          {
            "nix-serve" = {
              description = "Nix binary cache server.";
              icon = "nixos";
              siteMonitor = "${makeServiceLoopbackUrl "nix-serve"}/nix-cache-info";
            };
          }
        ];
      }
    ];
    widgets = [
      {
        greeting = {
          text = "intra.cyran.dev status";
        };
      }
      {
        datetime = {
          text_size = "xl";
          format = {
            timeStyle = "short";
            hourCycle = "h23";
          };
        };
      }
    ];
  };
}
