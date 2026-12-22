{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:
buildHomeAssistantComponent rec {
  owner = "0x3333";
  domain = "scene_sequencer";
  # renovate: datasource=github-releases depName=scene_sequencer packageName=0x3333/scene_sequencer extractVersion=^v(?<version>.*)$
  version = "2.0.2";

  src = fetchFromGitHub {
    owner = "0x3333";
    repo = "scene_sequencer";
    rev = "v${version}";
    hash = "sha256-PMqcicNfxIPfodvQVtlHiGvky4i4XzghHjEqxLn1qYg=";
  };

  dontBuild = true;

  meta = {
    description = "Home Assistant integration that cycles through a sequence of scenes";
    homepage = "https://github.com/0x3333/scene_sequencer";
    license = lib.licenses.mit;
  };
}
