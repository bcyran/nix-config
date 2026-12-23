{
  writeShellApplication,
  nix,
  gnused,
  gnugrep,
  coreutils,
}:
writeShellApplication {
  name = "update-caddy-hash";
  runtimeInputs = [
    nix
    gnused
    gnugrep
    coreutils
  ];
  text = builtins.readFile ./update-caddy-hash.sh;
}
