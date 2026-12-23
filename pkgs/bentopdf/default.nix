{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
}:
buildNpmPackage rec {
  pname = "bentopdf";
  # renovate: datasource=github-releases depName=bentopdf packageName=alam00000/bentopdf extractVersion=^v(?<version>.*)$
  version = "2.8.12";

  src = fetchFromGitHub {
    owner = "alam00000";
    repo = "bentopdf";
    rev = "v${version}";
    hash = "sha256-jHn0m7UByu1OUCJfAhD8oFPEviR/Cfl8ZX/uX1AwIs4=";
  };

  npmDepsHash = "sha256-Wn7llE8yDJVqyIc5xMFcJJuuZmDCMF/V8IuNphsFJ1s=";

  env.HUSKY = "0";
  env.NODE_OPTIONS = "--max-old-space-size=3072";
  env.SIMPLE_MODE = "true";

  makeCacheWritable = true;

  postPatch = ''
    patchShebangs scripts/
  '';

  npmBuildScript = "build";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/bentopdf
    cp -r dist/* $out/share/bentopdf/
    runHook postInstall
  '';

  meta = {
    description = "A privacy-first, client-side PDF toolkit that runs entirely in the browser";
    homepage = "https://github.com/alam00000/bentopdf";
    changelog = "https://github.com/alam00000/bentopdf/releases/tag/v${version}";
    license = lib.licenses.agpl3Only;
  };
}
