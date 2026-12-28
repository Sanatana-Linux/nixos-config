{inputs, ...}: {
  modifications = _final: prev: {
    # Handle IOError on sysfs reads gracefully — firmware WMI failures return EINVAL
    # for features like rapidcharge, cpu_oc, power limits that the BIOS doesn't fully implement
    lenovo-legion = prev.lenovo-legion.overridePythonAttrs (old: {
      # The upstream wheel identifies its Python distribution as legion_linux;
      # match that name so nixpkgs' Python metadata check finds it after install.
      pname = "legion_linux";
      postPatch = old.postPatch or "";
    });
  };
}
