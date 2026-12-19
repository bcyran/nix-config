{
  my,
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.services.kiwix;

  kiwixServeBin = "${pkgs.kiwix-tools}/bin/kiwix-serve";
  kiwixServeArgs = [
    "--address=${cfg.address}"
    "--port=${toString cfg.port}"
    "--library"
    "--monitorLibrary"
    "${cfg.libraryPath}/${cfg.libraryFileName}"
  ];
  kiwixServeArgsStr = lib.concatStringsSep " " kiwixServeArgs;

  updaterServiceName = "kiwix-zim-updater";
  updaterCfg = cfg.updater;

  # Regenerates the library XML from the ZIM files found on disk, so the
  # directory contents remain the single source of truth.
  rebuildLibraryScript = pkgs.writeShellApplication {
    name = "kiwix-rebuild-library";
    runtimeInputs = [
      pkgs.kiwix-tools
      pkgs.coreutils
    ];
    text = ''
      libraryDir="${cfg.libraryPath}"
      libraryFile="$libraryDir/${cfg.libraryFileName}"

      shopt -s nullglob
      zims=("$libraryDir"/*.zim)
      if [ ''${#zims[@]} -eq 0 ]; then
        echo "No ZIM files found in $libraryDir; leaving $libraryFile untouched." >&2
        exit 0
      fi

      # kiwix-manage refuses to read an existing empty library file, so only
      # generate a name here and let the first `add` create the file.
      tmp="$(mktemp -u "$libraryDir/.${cfg.libraryFileName}.XXXXXX")"
      trap 'rm -f "$tmp"' EXIT

      # Add ZIMs one by one: a single unparsable file (e.g. a partially
      # downloaded one left behind by a failed update) must not abort the
      # whole regeneration. Such files get picked up once the download
      # completes on a later run.
      added=0
      for zim in "''${zims[@]}"; do
        if kiwix-manage "$tmp" add "$zim"; then
          added=$((added + 1))
        else
          echo "Skipping $zim: kiwix-manage cannot parse it." >&2
        fi
      done

      if [ "$added" -eq 0 ]; then
        echo "No parsable ZIM files in $libraryDir; leaving $libraryFile untouched." >&2
        exit 1
      fi

      chmod 0664 "$tmp"
      mv -f "$tmp" "$libraryFile"
      echo "Rebuilt $libraryFile with $added book(s)."
    '';
  };
in {
  options.my.services.kiwix = let
    serviceName = "kiwix";
  in {
    enable = lib.mkEnableOption serviceName;
    address = my.lib.options.mkAddressOption serviceName;
    port = my.lib.options.mkPortOption serviceName 8090;
    openFirewall = my.lib.options.mkOpenFirewallOption serviceName;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;

    libraryPath = lib.mkOption {
      type = lib.types.path;
      example = "/var/lib/kiwix/library";
      description = "Path to the Kiwix library directory.";
    };
    libraryFileName = lib.mkOption {
      type = lib.types.str;
      default = "library.xml";
      description = "Name of the Kiwix library file.";
    };

    updater = {
      enable = lib.mkEnableOption "automatic ZIM updates from download.kiwix.org";
      user = my.lib.options.mkUserOption updaterServiceName;
      group = my.lib.options.mkGroupOption updaterServiceName;
      onCalendar = lib.mkOption {
        type = lib.types.str;
        default = "weekly";
        example = "03:00";
        description = "Systemd calendar expression for when to check for ZIM updates.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    systemd = {
      services.kiwix = {
        description = "Kiwix server";
        wantedBy = ["multi-user.target"];

        serviceConfig = {
          Type = "simple";
          DynamicUser = true;
          ExecStart = "${kiwixServeBin} ${kiwixServeArgsStr}";
        };
      };

      services.${updaterServiceName} = lib.mkIf updaterCfg.enable {
        description = "Kiwix ZIM updater";
        after = ["network-online.target"];
        wants = ["network-online.target"];

        serviceConfig = {
          Type = "oneshot";
          User = updaterCfg.user;
          Group = updaterCfg.group;
          StateDirectory = updaterServiceName;
          WorkingDirectory = "%S/${updaterServiceName}";
          ExecStart = "${lib.getExe my.pkgs.kiwix-zim-updater} --disable-dry-run --skip-update --calculate-checksum ${cfg.libraryPath}";
          ExecStartPost = lib.getExe rebuildLibraryScript;
        };
      };

      timers.${updaterServiceName} = lib.mkIf updaterCfg.enable {
        wantedBy = ["timers.target"];
        timerConfig = {
          OnCalendar = updaterCfg.onCalendar;
          Persistent = true;
        };
      };

      tmpfiles.rules = lib.mkIf updaterCfg.enable [
        "d '${cfg.libraryPath}' 0775 ${updaterCfg.user} ${updaterCfg.group} - -"
      ];
    };

    users.groups.${updaterCfg.group} = lib.mkIf updaterCfg.enable {};
    users.users.${updaterCfg.user} = lib.mkIf updaterCfg.enable {
      isSystemUser = true;
      inherit (updaterCfg) group;
    };

    my.services.caddy.reverseProxyHosts = my.lib.caddy.mkReverseProxy cfg;
  };
}
