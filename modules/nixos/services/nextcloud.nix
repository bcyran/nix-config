{
  my,
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.my.services.nextcloud;

  caddyCfg = config.services.caddy;
in {
  options.my.services.nextcloud = let
    serviceName = "Nextcloud";
  in {
    enable = lib.mkEnableOption serviceName;
    domain = lib.mkOption {
      type = lib.types.str;
      example = "nextcloud.example.com";
      description = "Domain for the Nextcloud instance.";
    };
    whiteboardEnvironmentFiles = my.lib.options.mkEnvironmentFilesOption "Nextcloud Whiteboard";
    email = my.lib.options.mkEmailOptions serviceName config;

    taskProcessingWorkers = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 0;
      example = 4;
      description = ''
        Number of workers that process AI tasks as soon as they are scheduled.
        Without them, AI tasks run only with background jobs (every 5 minutes).
      '';
    };

    caddyExtraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Extra Caddy configuration.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.nextcloud.members = ["nextcloud" caddyCfg.user];

    # https://docs.nextcloud.com/server/stable/admin_manual/ai/overview.html#improve-ai-task-pickup-speed
    systemd.services = lib.listToAttrs (map (i:
      lib.nameValuePair "nextcloud-ai-worker-${toString i}" {
        description = "Nextcloud AI task worker ${toString i}";
        wantedBy = ["multi-user.target"];
        requires = ["nextcloud-setup.service"];
        after = ["nextcloud-setup.service"];
        serviceConfig = {
          User = "nextcloud";
          # The worker exits after the timeout, so that it picks up config changes.
          ExecStart = "${config.services.nextcloud.occ}/bin/nextcloud-occ taskprocessing:worker -t 300";
          Restart = "always";
        };
      }) (lib.range 1 cfg.taskProcessingWorkers));

    services = {
      nextcloud = {
        enable = true;
        package = pkgs.nextcloud35;
        hostName = cfg.domain;
        https = true;
        maxUploadSize = "16G";

        config = {
          dbtype = "pgsql";
        };

        database.createLocally = true;
        configureRedis = true;

        extraApps = with config.services.nextcloud.package.packages.apps; {
          inherit
            mail
            bookmarks
            calendar
            contacts
            deck
            notes
            tasks
            whiteboard
            richdocuments
            tables
            cospend
            integration_openai
            ;
          drawio = pkgs.fetchNextcloudApp {
            sha256 = "sha256-OsNNda1TjQZ8TRGdRkKBtCTBlYosfvEU3h0dUv6omBw=";
            url = "https://github.com/arnowelzel/drawio-nextcloud/releases/download/v4.3.9/drawio-v4.3.9.tar.gz";
            license = "agpl3Only";
          };
          assistant = pkgs.fetchNextcloudApp {
            sha256 = "sha256-apKf1kiMb2WWv1gnI6RO3T2vRDfQ6hND+EV9W3+Rb0E=";
            url = "https://github.com/nextcloud-releases/assistant/releases/download/v4.1.0/assistant-v4.1.0.tar.gz";
            license = "agpl3Only";
          };
        };
        extraAppsEnable = true;

        settings =
          {
            default_phone_region = "PL";
            overwriteprotocol = "https";
            # Nextcloud Mail connects to the local Proton Mail Bridge on loopback.
            allow_local_remote_servers = true;
            # The bridge serves STARTTLS with a self-signed certificate.
            "app.mail.verify-tls-peer" = false;
          }
          // lib.optionalAttrs cfg.email.enable {
            mail_smtpmode = "smtp";
            mail_smtphost = cfg.email.host;
            mail_smtpport = cfg.email.port;
            mail_smtpsecure = "";
            mail_from_address = lib.head (lib.splitString "@" cfg.email.fromAddress);
            mail_domain = lib.last (lib.splitString "@" cfg.email.fromAddress);
          };

        phpOptions = {
          "opcache.jit" = "tracing";
          "opcache.jit_buffer_size" = "100M";
          "opcache.interned_strings_buffer" = "16";
        };

        poolSettings = {
          "pm" = "dynamic";
          "pm.max_children" = "200";
          "pm.start_servers" = "50";
          "pm.min_spare_servers" = "25";
          "pm.max_spare_servers" = "50";
          "pm.max_requests" = "500";
          "listen.owner" = lib.mkForce caddyCfg.user;
          "listen.group" = lib.mkForce caddyCfg.group;
        };
      };

      # Caddy module enables nginx by default but we want to use caddy instead.
      nginx.enable = lib.mkForce false;

      # Sources:
      # - https://github.com/onny/nixos-nextcloud-testumgebung/blob/main/nextcloud-extras.nix#L128
      # - https://caddy.community/t/caddy-v2-configuration-nextcloud-docker-php-fpm-with-rules-from-htaccess/20662
      caddy = {
        enable = true;
        virtualHosts.${cfg.domain} = {
          extraConfig = ''
            log {
              ${my.lib.caddy.mkLogConfig cfg.domain}
            }

            ${cfg.caddyExtraConfig}

            # For nextcloud-whiteboard-server
            handle_path /whiteboard/* {
              reverse_proxy http://127.0.0.1:3002
            }

            encode zstd gzip

            root * ${config.services.nginx.virtualHosts.${cfg.domain}.root}

            redir /.well-known/carddav /remote.php/dav 301
            redir /.well-known/caldav /remote.php/dav 301
            redir /.well-known/* /index.php{uri} 301
            redir /remote/* /remote.php{uri} 301

            header {
              Strict-Transport-Security max-age=31536000
              Permissions-Policy interest-cohort=()
              X-Content-Type-Options nosniff
              X-Frame-Options SAMEORIGIN
              Referrer-Policy no-referrer
              X-XSS-Protection "1; mode=block"
              X-Permitted-Cross-Domain-Policies none
              X-Robots-Tag "noindex, nofollow"
              -X-Powered-By
            }

            php_fastcgi unix/${config.services.phpfpm.pools.nextcloud.socket} {
              root ${config.services.nginx.virtualHosts.${cfg.domain}.root}
              env front_controller_active true
              env modHeadersAvailable true
            }

            @forbidden {
              path /build/* /tests/* /config/* /lib/* /3rdparty/* /templates/* /data/*
              path /.* /autotest* /occ* /issue* /indie* /db_* /console*
              not path /.well-known/*
            }
            error @forbidden 404

            @immutable {
              path *.css *.js *.mjs *.svg *.gif *.png *.jpg *.ico *.wasm *.tflite
              query v=*
            }
            header @immutable Cache-Control "max-age=15778463, immutable"

            @static {
              path *.css *.js *.mjs *.svg *.gif *.png *.jpg *.ico *.wasm *.tflite
              not query v=*
            }
            header @static Cache-Control "max-age=15778463"

            @woff2 path *.woff2
            header @woff2 Cache-Control "max-age=604800"

            file_server
          '';
        };
      };

      nextcloud-whiteboard-server = {
        enable = true;
        settings = {
          NEXTCLOUD_URL = "https://${cfg.domain}";
        };
        secrets = cfg.whiteboardEnvironmentFiles;
      };
    };
  };
}
