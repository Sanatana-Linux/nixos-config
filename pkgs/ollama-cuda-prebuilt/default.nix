# Ollama v0.40.22 with CUDA support, from the official prebuilt tarball.
#
# The old 0.40.17 source override compiled llama.cpp's CUDA kernels with
# nvcc on every nixpkgs bump — hours of ptxas for something that ships as a
# binary. No cache (cache.nixos.org, nixpkgs-unfree, nixos-cuda, sanatana)
# carries ollama-cuda, so nixpkgs' package would compile too. The official
# tarball bundles the CUDA runtime and kernels; a switch is a download.
#
# The binary dlopens libcuda.so.1 from the NVIDIA driver at runtime, which on
# NixOS lives in /run/opengl-driver/lib — hence the LD_LIBRARY_PATH wrap.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  zstd,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "ollama-cuda-prebuilt";
  version = "0.40.22";

  src = fetchurl {
    url = "https://github.com/ollama/ollama/releases/download/v${finalAttrs.version}/ollama-linux-amd64.tar.zst";
    hash = "sha256-YUX/Q/9SOK1f9N3sJx9Fq4fm8Gjda+jCiLlUF+eMS8I=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    zstd
  ];

  # libcuda.so.1 comes from the driver at runtime, not the build inputs.
  autoPatchelfIgnoreMissingDeps = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a bin lib $out/
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/ollama \
      --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib
  '';

  meta = {
    description = "Ollama v0.40.22 with CUDA support (official prebuilt binary, no local nvcc)";
    platforms = [ "x86_64-linux" ];
  };
})