{
  lib,
  fetchFromGitHub,
  fetchYarnDeps,
  beamPackages,
  sqlite,
  yarn,
  nodejs,
  esbuild,
  tailwindcss_4,
  fixup-yarn-lock,
  apprise,
  yt-dlp,
}: let
  # renovate: datasource=github-releases depName=pinchflat-ngx packageName=TheBadFella/pinchflat-ngx
  version = "2026.12.1";

  src = fetchFromGitHub {
    owner = "TheBadFella";
    repo = "pinchflat-ngx";
    rev = version;
    hash = "sha256-P4s6MMxANGFOwCMDuYpgBtE4I2dOeTtM98byrJp5MvA=";
  };

  # tailwind_elixir resolves _build/tailwind-<target>-<version> from the app's config
  # and downloads it when missing, so the symlink must use the configured version.
  tailwindVersion = let
    strings = parts: builtins.filter builtins.isString parts;
    config = builtins.readFile "${src}/config/config.exs";
    afterTailwind = builtins.elemAt (strings (builtins.split "config :tailwind," config)) 1;
    afterVersion = builtins.elemAt (strings (builtins.split "version: \"" afterTailwind)) 1;
  in
    builtins.elemAt (strings (builtins.split "\"" afterVersion)) 0;
in
  beamPackages.mixRelease rec {
    pname = "pinchflat-ngx";
    inherit version src;

    env = {
      EXQLITE_USE_SYSTEM = "1";
      EXQLITE_SYSTEM_CFLAGS = "-I${sqlite.dev}/include";
      EXQLITE_SYSTEM_LDFLAGS = "-L${sqlite.out}/lib -lsqlite3";
    };

    mixFodDeps = beamPackages.fetchMixDeps {
      pname = "mix-deps-${pname}";
      inherit src version;
      hash = "sha256-ZeOuHPP2DA73WzbhAgqE803cAuM9y2NcSu7VGGRuEKw=";
    };
    removeCookie = false;

    yarnOfflineCache = fetchYarnDeps {
      yarnLock = "${src}/assets/yarn.lock";
      sha256 = "sha256-BOXmeQxbcPG7FUT9kgakHEnazW6F/vXX6z/OMwnG1zs=";
    };

    nativeBuildInputs = [
      fixup-yarn-lock
      tailwindcss_4
      yarn
    ];
    buildInputs = [nodejs];

    postBuild = ''
      export HOME=$PWD
      fixup-yarn-lock ~/assets/yarn.lock
      yarn --cwd assets config --offline set yarn-offline-mirror $yarnOfflineCache
      yarn --cwd assets install --offline --frozen-lockfile --ignore-engines --ignore-scripts --no-progress
      patchShebangs ~/assets/node_modules

      for target in linux-x64 linux-arm64 macos-x64 macos-arm64; do
        ln -s "${tailwindcss_4}/bin/tailwindcss" "_build/tailwind-$target-${tailwindVersion}"
      done

      for target in linux-x64 linux-arm64 darwin-x64 darwin-arm64; do
        ln -s "${esbuild}/bin/esbuild" "_build/esbuild-$target"
      done

      mix do deps.loadpaths --no-deps-check, tailwind default --minify + esbuild default --minify + phx.digest
    '';

    postInstall = ''
      wrapProgram $out/bin/pinchflat --prefix PATH : ${
        lib.makeBinPath [
          apprise
          yt-dlp
        ]
      }
    '';

    meta = {
      description = "Enhanced fork of Pinchflat with a Material UI, PostgreSQL, OIDC SSO and disk staging";
      homepage = "https://github.com/TheBadFella/pinchflat-ngx";
      changelog = "https://github.com/TheBadFella/pinchflat-ngx/releases/tag/${version}";
      license = lib.licenses.agpl3Only;
      maintainers = with lib.maintainers; [bcyran];
      platforms = lib.platforms.unix;
      mainProgram = "pinchflat";
    };
  }
