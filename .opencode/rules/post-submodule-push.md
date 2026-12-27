# Post-Submodule-Push Flake Sync

After a successful push to a submodule that is also declared as a root flake
input, sync the superproject in the same task:

1. Confirm the pushed commit is present at the submodule's remote and record
   the exact commit SHA.
2. Update only that flake input:
   `nix flake lock --update-input <input-name>`
3. Verify `flake.lock` points to the pushed SHA. If `external/<name>` is a
   git submodule, verify its checked-out `HEAD` is the same SHA as well.
4. Stage the changed `flake.lock` and submodule gitlink in the superproject.
   Do not stage unrelated or pre-existing changes.
5. Do not run a NixOS rebuild unless the user explicitly asks for one.

This applies after every successful push of a flake-input submodule, not just
when the user separately asks to refresh pins. If no matching flake input
exists, update the submodule gitlink only and report that no lock entry applies.
