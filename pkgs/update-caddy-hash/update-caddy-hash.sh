set -euo pipefail

# Refresh the fixed-output hash of pkgs.caddy.withPlugins in
# modules/nixos/services/caddy.nix after flake.lock updates.
#
# The hash covers the vendored source tree that xcaddy produces, so it changes
# whenever nixpkgs' caddy or xcaddy changes. Building the src derivation is a
# store hit when nothing relevant changed, so this is a cheap no-op otherwise.
#
# Meant to run as a renovate postUpgradeTask on lockFileMaintenance branches,
# where flake.lock is updated on disk but not yet committed. Nix evaluates the
# working tree in that case, so the new lockfile is picked up.

file="modules/nixos/services/caddy.nix"
drv_attr=".#nixosConfigurations.atlas.config.services.caddy.package.src"

echo "update-caddy-hash: evaluating $drv_attr..." >&2
drv=$(nix eval --raw "$drv_attr.drvPath")

log=$(mktemp)
trap 'rm -f "$log"' EXIT

if nix-store --realise "$drv" 2>"$log"; then
  echo "update-caddy-hash: hash is up to date." >&2
  exit 0
fi

if ! grep -q "hash mismatch" "$log"; then
  cat "$log" >&2
  echo "update-caddy-hash: building $drv failed for a reason other than a hash mismatch." >&2
  exit 1
fi

# The mismatch error looks like:
#   error: hash mismatch in fixed-output derivation '...':
#            specified: sha256-...
#               got:    sha256-...
new_hash=$(grep -A3 "hash mismatch" "$log" | sed -n 's/^ *got: *\(sha256-[A-Za-z0-9+/=]*\).*$/\1/p' | tail -n 1)
if [ -z "$new_hash" ]; then
  cat "$log" >&2
  echo "update-caddy-hash: could not parse the actual hash from the mismatch error." >&2
  exit 1
fi

old_hash=$(sed -n '/caddyWithPlugins = pkgs.caddy.withPlugins/,/};/s/.*hash = "\(sha256-[^"]*\)".*/\1/p' "$file")
if [ -z "$old_hash" ]; then
  echo "update-caddy-hash: could not find the current hash in $file." >&2
  exit 1
fi

sed -i "/caddyWithPlugins = pkgs.caddy.withPlugins/,/};/s|hash = \"sha256-[^\"]*\"|hash = \"$new_hash\"|" "$file"
echo "update-caddy-hash: updated $file: $old_hash -> $new_hash" >&2