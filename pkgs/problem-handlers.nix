{
  # Python's Ollama client pulls in sphinx through its test/runtime dependency
  # graph. Keep nixpkgs' unsupported-Python warning visible without blocking
  # bagalamukhi's system evaluation.
  nixpkgs.config.problems.handlers.sphinx.unsupportedPython = "warn";
}
