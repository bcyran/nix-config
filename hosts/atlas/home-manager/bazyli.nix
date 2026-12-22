{
  my,
  inputs,
  config,
  ...
}: {
  imports = [
    my.homeManagerModules.default
    ../../common
    ../common/host.nix
  ];

  nixpkgs.config.cudaSupport = true;

  sops = {
    defaultSopsFile = "${inputs.self}/secrets/atlas_bazyli.yaml";
    secrets = {
      opencode_client_env_file = {};
    };
  };

  my = {
    configurations = {
      core.enable = true;
      user.enable = true;
      sops.enable = true;
    };
    presets = {
      cli.enable = true;
    };
    programs = {
      zellij = {
        enable = true;
        enableShellIntegration = true;
      };
      btop.extraDisks = [
        my.lib.const.paths.atlas.fastStore
        my.lib.const.paths.atlas.slowStore
      ];
      opencode.server.passwordFile = config.sops.secrets.opencode_client_env_file.path;
    };
  };
}
