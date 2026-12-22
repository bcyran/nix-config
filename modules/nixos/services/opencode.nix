{
  my,
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.services.opencode;

  serviceName = "OpenCode server";

  # Sourced by every non-interactive bash the server spawns (BASH_ENV), so
  # sessions get the workspace's direnv environment (flake devShells) like
  # an interactive direnv shell would. No-op without direnv or an allowed
  # .envrc.
  direnvEnv = pkgs.writeShellScript "opencode-direnv-env" ''
    # `unset BASH_ENV` is load-bearing: direnv evaluates .envrc in a new
    # non-interactive bash, which would source BASH_ENV (this script) again
    # and run direnv export recursively. This shell keeps the exported environment
    # either way, and child processes inherit it.
    unset BASH_ENV
    if command -v direnv >/dev/null 2>&1; then
      eval "$(direnv export bash 2>/dev/null)" || true
    fi
  '';
in {
  options.my.services.opencode = {
    enable = lib.mkEnableOption serviceName;
    address = my.lib.options.mkAddressOption serviceName;
    port = my.lib.options.mkPortOption serviceName 49374;
    reverseProxy = my.lib.options.mkReverseProxyOptions serviceName;

    environmentFile = lib.mkOption {
      type = lib.types.path;
      description = ''
        Path to an environment file containing `OPENCODE_PASSWORD=<secret>`,
        and other provider / MCP related secret envs.
      '';
    };

    firewallInterface = lib.mkOption {
      type = with lib.types; nullOr str;
      default = null;
      example = "wg0";
      description = ''
        Interface on which to open the firewall for the port. The port is
        then reachable only on that interface, e.g. a WireGuard one. Leave
        unset when the service is exposed through the reverse proxy instead.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall = lib.mkIf (cfg.firewallInterface != null) {
      interfaces.${cfg.firewallInterface}.allowedTCPPorts = [cfg.port];
    };

    systemd.services.opencode-server = {
      description = "OpenCode server (web UI for remote clients)";
      after = ["network-online.target"];
      wants = ["network-online.target"];
      wantedBy = ["multi-user.target"];

      serviceConfig = {
        Type = "simple";
        User = config.my.user.name;
        WorkingDirectory = config.my.user.home;
        Environment = [
          "HOME=${config.my.user.home}"
          "USER=${config.my.user.name}"
          "PATH=${config.my.user.home}/.nix-profile/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/usr/bin:/bin"
          "BASH_ENV=${direnvEnv}"
        ];
        EnvironmentFile = cfg.environmentFile;
        ExecStart = "${lib.getExe pkgs.opencode} serve --hostname ${cfg.address} --port ${toString cfg.port}";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    my.services.caddy.reverseProxyHosts = my.lib.caddy.mkReverseProxy cfg;
  };
}
