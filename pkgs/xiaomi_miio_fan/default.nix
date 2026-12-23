{
  buildHomeAssistantComponent,
  fetchFromGitHub,
  construct,
  python-miio,
}:
buildHomeAssistantComponent rec {
  owner = "syssi";
  domain = "xiaomi_miio_fan";
  # renovate: datasource=github-releases depName=xiaomi_miio_fan packageName=syssi/xiaomi_fan versioning=pep440
  version = "2026.8.0.0";

  src = fetchFromGitHub {
    owner = "syssi";
    repo = "xiaomi_fan";
    rev = version;
    hash = "sha256-ad70/bcLis+ZEGqAyQY0P7YX09A/pyQ/nlRdBGt2IOQ=";
  };

  postPatch = ''
    substituteInPlace custom_components/xiaomi_miio_fan/manifest.json \
      --replace-fail "==" ">="
  '';

  dependencies = [
    construct
    python-miio
  ];

  dontBuild = true;

  meta = {
    description = "Xiaomi Mi Smart Fan integration for Home Assistant";
    homepage = "https://github.com/syssi/xiaomi_fan";
  };
}
