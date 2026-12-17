{
  inputs,
  ...
}:
let
  # The secrets submodule is its own repo; the flake declares it as a local
  # git input so pure evaluation can hash secrets.yaml into the store.
  secretsRoot = inputs.secrets.sourceInfo.outPath;
in {
  sops.defaultSopsFile = secretsRoot + "/secrets.yaml";
  sops.age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
  # Point the interactive `sops` CLI at the same key the system uses, instead
  # of relying on the ~/.config/sops/age default path (which the secrets
  # repo's justfile overwrites with an unrelated key set).
  environment.sessionVariables.SOPS_AGE_KEY_FILE = "/var/lib/sops/age-keys.txt";
}
