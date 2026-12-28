{inputs, ...}: {
  modifications = _final: prev: {
    # pipx and anyio fail their own test suites inside the Nix sandbox: pipx
    # wants a writable venv, anyio's TLS and hypothesis plugins need network.
    # Only the checks fail, never the build, so the tests are skipped rather
    # than patched. Overriding changes the derivation, so these two rebuild
    # locally instead of substituting — keep them scoped to just these two.
    python312Packages = prev.python312Packages.overrideScope (
      _python-final: python-prev:
        python-prev
        // {
          pipx = python-prev.pipx.overridePythonAttrs (_: {
            doCheck = false;
            pythonImportsCheck = ["pipx"];
          });
          anyio = python-prev.anyio.overridePythonAttrs (_: {
            doCheck = false;
          });
          # test_performance asserts the SVG path parser finishes in under
          # 0.1 s. That is a wall-clock assertion, and it fails on a loaded
          # build host (measured 0.26 s with four parallel builds) while all
          # 475 behavioural tests pass.
          svgwrite = python-prev.svgwrite.overridePythonAttrs (_: {
            doCheck = false;
          });
          # PyOpenSSL's docs hook invokes Python 3.12 Sphinx 9.2, whose test
          # conftest calls sys._is_gil_enabled() (Python 3.13+ only). Drop
          # only its docs build inputs; OpenSSL remains for packaging.
          pyopenssl = python-prev.pyopenssl.overridePythonAttrs (old: {
            nativeBuildInputs =
              builtins.filter (
                input: input.name != "python3.12-sphinx-hook" && (input.pname or "") != "sphinx-rtd-theme"
              )
              old.nativeBuildInputs;
            outputs = ["out" "dev"];
          });
          typeguard = python-prev.typeguard.overridePythonAttrs (old: {
            build-system =
              builtins.filter (
                input:
                  input.name
                  != "python3.12-sphinx-hook"
                  && !builtins.elem (input.pname or "") ["sphinx-autodoc-typehints" "sphinx-rtd-theme"]
              )
              old.build-system;
            outputs = ["out"];
          });
        }
    );
  };
}
