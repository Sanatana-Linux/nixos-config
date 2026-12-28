{...}: {
  modifications = _final: prev: {
    nox = prev.nox.overrideAttrs (_: {
      # The PyPI distribution is `nix-nox`, normalized to `nix_nox`.
      pname = "nix_nox";
    });
    rustlings = prev.rustlings.overrideAttrs (old: {
      # These integration tests assume the repository's exercise tree is
      # present, but the release tarball used by nixpkgs omits it.
      checkFlags = (old.checkFlags or []) ++ [
        "--skip=hint"
        "--skip=run_test_failure"
        "--skip=run_compilation_failure"
        "--skip=reset_without_exercise_name"
        "--skip=run_exercise_not_in_info"
      ];
    });
    uefi-firmware-parser = prev.uefi-firmware-parser.overrideAttrs (_: {
      # The CLI wrapper's Python distribution metadata is `uefi_firmware`;
      # nixpkgs' Python metadata check otherwise rejects the parser package.
      pname = "uefi-firmware";
    });
  };
}
