{
  fetchFromGitHub,
  stdenv,
}: let
  # renovate: datasource=git-refs depName=joplin-plugins packageName=https://github.com/joplin/plugins currentValue=master
  rev = "22a69a49d2522a5fc99ef355c8abf11b32708dad";
in
  stdenv.mkDerivation {
    pname = "joplin-plugins";
    version = "unstable-2026-07-28-${rev}";

    src = fetchFromGitHub {
      owner = "joplin";
      repo = "plugins";
      inherit rev;
      hash = "sha256-4b0WOKXXZI9D+DIH2qv7G49Rv13g//BlLIqeGySTgSQ=";
    };

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      for plugin in $(ls -1 plugins); do
        cp "plugins/$plugin/plugin.jpl" "$out/$plugin.jpl"
      done

      runHook postInstall
    '';

    meta = {
      description = "Plugins for joplin-desktop";
      homepage = "https://github.com/joplin/plugins";
    };
  }
