{inputs, ...}: {
  stable-packages = final: prev: {
    stable = import inputs.nixpkgs-stable {
      inherit (final) system;
      config.allowUnfree = true;
    };
  };
  fixes = final: prev: {
    # FIXME: nixpkgs' cargo-setup-hook now exports LIBGIT2_NO_VENDOR=1 for every
    # Rust package, forcing libgit2-sys to use a system libgit2. git-chain pulls
    # in libgit2-sys 0.17.0, which requires libgit2 >=1.8.1 <1.9.0, while
    # nixpkgs ships 1.9.x, and git-chain does not depend on libgit2 at all, so
    # the probe fails and the build aborts. Reset the variable after the setup
    # hook so libgit2-sys vendors its bundled libgit2. Remove when nixpkgs fixes
    # git-chain (e.g. by updating git2 or adding a compatible libgit2).
    git-chain = prev.git-chain.overrideAttrs (old: {
      preBuild = (old.preBuild or "") + "\nexport LIBGIT2_NO_VENDOR=0\n";
    });

    glances = prev.glances.overrideAttrs (old: {
      # These modules spawn the Glances server with subprocess.Popen, wait a
      # fixed time.sleep(5) instead of polling, then immediately make HTTP
      # requests. Under the load of a parallel nixos-rebuild the server
      # often is not available yet, so the requests fail with ConnectionError.
      disabledTestPaths =
        (old.disabledTestPaths or [])
        ++ [
          "tests/test_restful.py"
          "tests/test_xmlrpc.py"
          "tests/test_browser_restful.py"
        ];
    });

    # FIXME: mini-graph-card < 0.14.0-dev.3 stacks color_thresholds stops
    # outside the Y-axis on the top edge, painting a bogus band of the hottest
    # color above the line. dev.3 fixes the stacking (#1361, #1441) but leaves
    # the first stop at the graph edge, so the line stroke still picks up the
    # out-of-range color; the patch pins the gradient to the graph bounds.
    # Remove the pin and the patch when nixpkgs ships a release with this fix.
    home-assistant-custom-lovelace-modules = prev.lib.recurseIntoAttrs (
      prev.home-assistant-custom-lovelace-modules.extend (_hfinal: hprev: {
        mini-graph-card = hprev.mini-graph-card.overrideAttrs (_old: {
          version = "0.14.0-dev.3-p1";
          src = prev.fetchFromGitHub {
            owner = "kalkih";
            repo = "mini-graph-card";
            tag = "v0.14.0-dev.3";
            hash = "sha256-1ZSnFkVJ7m6c4rLBJG+hNpfRWo5Jr9SP6GuQOBAoVc8=";
          };
          npmDepsHash = "sha256-xzhyYYZLl8pyfK3+MRn35Ffdw/c78v8PjwLlAuQO92g=";
          patches = [./mini-graph-card-gradient.patch];
        });
      })
    );
  };
}
