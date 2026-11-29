# Compatibility shim for non-flake callers (e.g. nix-instantiate, nix repl).
# The flake is the authoritative entry point; this re-exports its outputs.
(builtins.getFlake (toString ./.))
