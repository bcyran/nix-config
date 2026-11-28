{
  my,
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.services.protonmail-bridge;

  stateDir = "/var/lib/protonmail-bridge";
  prefsFile = "${stateDir}/config/protonmail/bridge/prefs.json";

  # The bridge reads ports from prefs.json only while migrating a fresh vault.
  # last_used_version must be a valid semver: a missing value crashes migration.
  prefs = pkgs.writeText "protonmail-bridge-prefs.json" (builtins.toJSON {
    user_port_imap = toString cfg.imapPort;
    user_port_smtp = toString cfg.smtpPort;
    user_ssl_smtp = "true";
    last_used_version = "0.0.0";
  });

  setupScript = pkgs.writeShellScript "protonmail-bridge-setup" ''
    set -eu
    mkdir -p "${stateDir}/config/protonmail/bridge" "${stateDir}/cache" "${stateDir}/data"
    if [ ! -f "${prefsFile}" ]; then
      install -m 600 "${prefs}" "${prefsFile}"
    fi
  '';
in {
  options.my.services.protonmail-bridge = let
    serviceName = "Proton Mail Bridge";
  in {
    enable = lib.mkEnableOption serviceName;
    imapPort = my.lib.options.mkPortOption "${serviceName} IMAP server" 1143;
    smtpPort = my.lib.options.mkPortOption "${serviceName} SMTP server" 1025;
  };

  config = lib.mkIf cfg.enable {
    users.users.protonmail-bridge = {
      isSystemUser = true;
      group = "protonmail-bridge";
      home = stateDir;
      description = "Proton Mail Bridge service user";
    };
    users.groups.protonmail-bridge = {};

    systemd.tmpfiles.rules = [
      "d ${stateDir} 0700 protonmail-bridge protonmail-bridge -"
    ];

    systemd.services.protonmail-bridge = {
      description = "Proton Mail Bridge";
      after = ["network-online.target"];
      wants = ["network-online.target"];
      wantedBy = ["multi-user.target"];

      # The bridge needs a GPG key for the protonmail-bridge user and a store
      # initialised at /var/lib/protonmail-bridge/.password-store before first
      # start, otherwise the vault cannot be encrypted.
      path = [pkgs.pass pkgs.gnupg];
      environment = {
        XDG_CONFIG_HOME = "${stateDir}/config";
        XDG_CACHE_HOME = "${stateDir}/cache";
        XDG_DATA_HOME = "${stateDir}/data";
      };

      serviceConfig = {
        Type = "simple";
        User = "protonmail-bridge";
        Group = "protonmail-bridge";
        ExecStartPre = setupScript;
        ExecStart = "${lib.getExe pkgs.protonmail-bridge} --noninteractive";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  };
}
