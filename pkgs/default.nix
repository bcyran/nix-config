# Custom packages, that can be defined similarly to ones from nixpkgs
# You can build them using 'nix build .#example'
{pkgs, ...}: let
  inherit (pkgs) python314Packages;
in rec {
  # example = pkgs.callPackage ./example { };
  joplin-plugins = pkgs.callPackage ./joplin-plugins {};
  xiaomi_miio_fan = pkgs.callPackage ./xiaomi_miio_fan {
    inherit (python314Packages) python-miio;
  };
  noctalia-community-plugins = pkgs.callPackage ./noctalia-community-plugins {};
  fio-bench = pkgs.callPackage ./fio-bench {
    inherit (pkgs) writeShellApplication fio jq;
  };
  bentopdf = pkgs.callPackage ./bentopdf {};
  livecodes = pkgs.callPackage ./livecodes {};
  jellystat = pkgs.callPackage ./jellystat {};
  # 2026.12.1 puts regexes in module attributes, which needs Elixir >= 1.19; upstream builds with 1.20.5.
  pinchflat-ngx = pkgs.callPackage ./pinchflat-ngx {
    beamPackages = pkgs.beamPackages.overrideScope (final: prev: {
      elixir = final.elixir_1_20;
    });
  };
  wyoming-openai-gateway = pkgs.callPackage ./wyoming-openai-gateway {};
  joplin-server-mcp = pkgs.callPackage ./joplin-server-mcp {
    inherit (python314Packages) httpx uvicorn;
    mcp = python314Packages.mcp_1;
  };
  scene_sequencer = pkgs.callPackage ./scene_sequencer {};
  kiwix-zim-updater = pkgs.callPackage ./kiwix-zim-updater {};
  # Maintenance tool run by renovate's postUpgradeTasks; not a user-facing package.
  update-caddy-hash = pkgs.callPackage ./update-caddy-hash {};
}
