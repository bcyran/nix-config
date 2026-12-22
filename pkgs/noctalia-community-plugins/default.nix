{
  lib,
  fetchFromGitHub,
  stdenv,
}: let
  # renovate: datasource=git-refs depName=noctalia-community-plugins packageName=https://github.com/noctalia-dev/community-plugins currentValue=main
  rev = "e9d05419fda0bcc6a83a7f41a3b4b05f8d997e71";
in
  stdenv.mkDerivation {
    pname = "noctalia-community-plugins";
    version = "unstable-2026-11-27-e9d0541";

    src = fetchFromGitHub {
      owner = "noctalia-dev";
      repo = "community-plugins";
      inherit rev;
      hash = "sha256-qGRmzupMBve0sqgLQBdaZD0rnLjwHyCIT36UvPHEJHM=";
    };

    installPhase = ''
      runHook preInstall

      mkdir -p $out/share/noctalia/plugins
      cp -r . $out/share/noctalia/plugins/community-plugins

      runHook postInstall
    '';

    meta = {
      description = "Community plugins for the Noctalia desktop shell";
      homepage = "https://github.com/noctalia-dev/community-plugins";
    };
  }
