{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  bash,
  coreutils,
  gnugrep,
  wget,
  ncurses,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "kiwix-zim-updater";
  # renovate: datasource=github-releases depName=kiwix-zim-updater packageName=jojo2357/kiwix-zim-updater extractVersion=^v(?<version>.*)$
  version = "3.5";

  src = fetchFromGitHub {
    owner = "jojo2357";
    repo = "kiwix-zim-updater";
    rev = "v${finalAttrs.version}";
    hash = "sha256-iC13KDP4ZWxLpKRWnM/yBsFgp0jWT1tHYoYQ8sdz8Zw=";
  };

  nativeBuildInputs = [makeWrapper];

  installPhase = ''
    runHook preInstall
    install -Dm755 kiwix-zim-updater.sh $out/bin/kiwix-zim-updater
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/kiwix-zim-updater \
      --prefix PATH : ${
      lib.makeBinPath [
        bash
        coreutils
        gnugrep
        wget
        ncurses
      ]
    }
  '';

  meta = {
    description = "Check download.kiwix.org for updates to a local ZIM library";
    homepage = "https://github.com/jojo2357/kiwix-zim-updater";
    license = lib.licenses.gpl2Only;
    mainProgram = "kiwix-zim-updater";
  };
})
