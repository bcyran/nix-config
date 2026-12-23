{
  lib,
  fetchFromGitHub,
  stdenv,
}: let
  # renovate: datasource=git-refs depName=noctalia-community-plugins packageName=https://github.com/noctalia-dev/community-plugins currentValue=main
  rev = "2aa247e8fcfee57e520048e02eca3e33dfebfe67";
in
  stdenv.mkDerivation {
    pname = "noctalia-community-plugins";
    version = "0-unstable-2026-12-16";

    src = fetchFromGitHub {
      owner = "noctalia-dev";
      repo = "community-plugins";
      inherit rev;
      hash = "sha256-cJDeFpjLFszUTJ5JPPT2T3RWjtG10Vxiuc1Yy/8shgM=";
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
