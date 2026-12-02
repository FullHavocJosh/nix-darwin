{
  config,
  lib,
  pkgs,
  username,
  ...
}:
let
  # Dormant fallback tier (RFC 2026-12-02 section 3.5): Qwen3-Coder-30B-A3B on a MacBook.
  # Start on demand:  sudo launchctl kickstart system/org.nixos.llama-fallback-local
  # Stop:             sudo launchctl kill TERM system/org.nixos.llama-fallback-local
  # Loopback only until the gateway plan fixes the LAN shape.
  # Do not raise iogpu.wired_limit_mb for this model.
  # Port 8084: 8080 is the reviewer 9B and 8082 is local_edit.
  # The model file is fetched by hand into ~/.models; this module only checks it exists.
  cfg = config.local.llamaFallback;

  modelFile = "Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf";

  launcher = pkgs.writeShellScript "llama-fallback-local-launcher" ''
    #!/usr/bin/env bash
    set -euo pipefail

    MODEL_FILE="$HOME/.models/${modelFile}"
    if [ ! -f "$MODEL_FILE" ]; then
      echo "[llama-fallback-local-launcher] ERROR: $MODEL_FILE not found; fetch ${modelFile} by hand into ~/.models" >&2
      exit 1
    fi

    # Absolute store path: a launchd job gets launchd's minimal PATH, not a shell's.
    exec ${pkgs.llama-cpp}/bin/llama-server \
      --model "$MODEL_FILE" \
      --alias qwen3-coder-30b-a3b \
      --host 127.0.0.1 \
      --port 8084 \
      --ctx-size ${toString cfg.ctxSize} \
      --parallel 1 \
      --jinja \
      --n-gpu-layers 999 \
      --flash-attn on \
      --cache-type-k q8_0 \
      --cache-type-v q8_0
  '';
in
{
  options.local.llamaFallback = {
    enable = lib.mkEnableOption "the dormant Qwen3-Coder-30B llama-server fallback daemon (loopback port 8084, started on demand)";
    ctxSize = lib.mkOption {
      type = lib.types.ints.positive;
      description = "Context window (tokens) of the fallback llama-server on this host.";
    };
  };

  config = lib.mkIf cfg.enable {
    launchd.daemons.llama-fallback-local = {
      serviceConfig = {
        ProgramArguments = [
          "/bin/bash"
          "${launcher}"
        ];
        EnvironmentVariables = {
          HOME = "/Users/${username}";
        };
        UserName = username;
        RunAtLoad = false;
        KeepAlive = false;
        StandardOutPath = "/tmp/llama-fallback-local.log";
        StandardErrorPath = "/tmp/llama-fallback-local.error.log";
      };
    };
  };
}
