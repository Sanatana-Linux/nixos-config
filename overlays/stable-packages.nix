{inputs, ...}: {
  stable-packages = final: prev: let
    stablePkgs = import inputs.stable {
      system = final.stdenv.hostPlatform.system;
      config = {
        allowUnfree = true;
        permittedInsecurePackages = [
          "electron-39.8.10"
        ];
      };
    };
  in {
    stable =
      prev
      // {
        inherit
          (stablePkgs)
          efitools
          inkscape
          inkscape-with-extensions
          gimp3-with-plugins
          calibre
          ffmpeg-full
          gifski
          peek
          television
          ollama-vulkan
          ;
      };
  };
}
