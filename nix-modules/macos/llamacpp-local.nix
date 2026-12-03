{
  config,
  lib,
  pkgs,
  username,
  ...
}:
let
  cfg = config.local.llamaServer;

  # The one local model, on every host (personal and work, laptops and desktop).
  # gpc/gpa/gpr (aider), aistack's pi planner and opencode all call this alias.
  # Fixed, not picked by RAM: on a ~30k-token prompt the 27B prefilled at 47 tok/s
  # on the M2 Pro vs 156 tok/s for the 9B (measured 2026-10-05 on LM Studio).
  modelAlias = "qwen/qwen3.5-9b";

  model = {
    # Same publisher as the MLX build LM Studio used; llama.cpp cannot load MLX,
    # so this is the GGUF of the same checkpoint. Size and sha256 are the values
    # Hugging Face reports for the file (2026-10-07).
    hfRepo = "lmstudio-community/Qwen3.5-9B-GGUF";
    file = "Qwen3.5-9B-Q4_K_M.gguf";
    sizeBytes = 5627044256;
    sha256 = "cd76ec205963b3b33350093e6904d9de16c4e666fd104e1f632d25c7f15f2a13";
  };

  # Never changes: the server is bound to loopback only, on every host, and the
  # port is not configurable per host. See the launcher comment.
  bindHost = "127.0.0.1";
  port = 8080;

  # Context window and KV cache types come from the device profile (RAM class), resolved by the launcher at start:
  # one slot (--parallel 1) gets the whole window. Same file the shell helpers source.
  profileFile = pkgs.writeText "llama-profile.sh" (builtins.readFile ../../.config/llama/profile.sh);

  # The on-demand tier-0 builder and local_edit model: Qwen3-Coder-30B-A3B-Instruct Q4_K_M. The ai-dev local_edit
  # loader (mcp/local_edit_mcp.py) starts it with llama-server on 127.0.0.1:8084 when a tool needs it and unloads it
  # after idle. On the MacBooks (local.llamaServer.onDemand30b) it is the only local model; the Mac mini keeps
  # the always-on 9B on port 8080.
  model30b = {
    hfRepo = "lmstudio-community/Qwen3-Coder-30B-A3B-Instruct-GGUF";
    file = "Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf";
    sizeBytes = 18632186176;
    sha256 = "79ad15a5ee3caddc3f4ff0db33a14454a5a3eb503d7fa1c1e35feafc579de486";
  };

  # The on-demand build-role model (plan/build with thinking via pi, and local_edit)
  # that the ai-dev loader serves on 127.0.0.1:8084, while Qwen3-Coder becomes the
  # review model for gpa/gprr.
  modelBuild = {
    hfRepo = "unsloth/Qwen3.6-35B-A3B-GGUF";
    file = "Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf";
    sizeBytes = 22360456160;
    sha256 = "707a55a8a4397ecde44de0c499d3e68c1ad1d240d1da65826b4949d1043f4450";
  };

  mkDownloader =
    name: model:
    pkgs.writeShellScript "llama-model-downloader-${name}" ''
      #!/usr/bin/env bash
      set -uo pipefail

      MODELS_DIR="$HOME/.models"
      LOG="$MODELS_DIR/download.log"
      LOG_PREFIX="[llama-model-downloader-${name}]"
      DEST="$MODELS_DIR/${model.file}"

      mkdir -p "$MODELS_DIR"
      log() {
        local line
        line="$(date '+%Y-%m-%d %H:%M:%S') $LOG_PREFIX $*"
        if [ -t 1 ]; then echo "$line" | tee -a "$LOG"; else echo "$line" >> "$LOG"; fi
      }

      verify() {
        [ -f "$DEST" ] && [ "$(/usr/bin/shasum -a 256 "$DEST" | cut -d' ' -f1)" = "${model.sha256}" ]
      }

      RAM_GB=$(( $(sysctl -n hw.memsize 2>/dev/null || echo 0) / 1073741824 ))
      if [ "$RAM_GB" -lt ${toString (model.minRamGb or 0)} ]; then
        log "${model.file}: skipped, this host has $RAM_GB GB (needs ${toString (model.minRamGb or 0)} GB)"
        exit 0
      fi

      # Hashing several GB takes a few seconds; only do it when the size already matches.
      # activation puts GNU coreutils first on PATH, where -f means filesystem status,
      # so the size check always failed and every rebuild re-requested the file.
      SIZE=$(/usr/bin/stat -f %z "$DEST" 2>/dev/null || echo 0)
      if [ "$SIZE" = "${toString model.sizeBytes}" ] && verify; then
        log "${model.file}: present and verified -- skipping"
        exit 0
      fi

      log "${model.file}: downloading from ${model.hfRepo} (resumes a partial file)"
      if ! ${pkgs.curl}/bin/curl -fL -C - --retry 5 --retry-delay 10 --retry-max-time 3600 \
          --connect-timeout 30 -o "$DEST" \
          "https://huggingface.co/${model.hfRepo}/resolve/main/${model.file}" >> "$LOG" 2>&1; then
        log "ERROR: download failed -- see $LOG"
        exit 1
      fi
      if verify; then
        log "${model.file}: download complete, sha256 verified"
      else
        log "ERROR: ${model.file}: sha256 mismatch -- removing it"
        rm -f "$DEST"
        exit 1
      fi
    '';
  modelDownloader = mkDownloader "local" model;
  downloader30b = mkDownloader "coder30b" model30b;
  downloaderBuild = mkDownloader "build" modelBuild;

  serverLauncher = pkgs.writeShellScript "llama-server-local-launcher" ''
    #!/usr/bin/env bash
    set -euo pipefail

    . ${profileFile}
    llama_profile
    ${lib.optionalString (
      config.local.llamaServer.ctxSize != null
    ) "LLAMA_CTX_SIZE=${toString config.local.llamaServer.ctxSize}"}
    echo "[llama-server-local-launcher] profile: $LLAMA_CLASS ($LLAMA_RAM_GB GB) ctx=$LLAMA_CTX_SIZE kv=$LLAMA_KV_K/$LLAMA_KV_V" >&2

    MODEL_FILE="$HOME/.models/${model.file}"
    if [ ! -f "$MODEL_FILE" ]; then
      echo "[llama-server-local-launcher] ERROR: $MODEL_FILE not found; the downloader runs on darwin-rebuild (tail ~/.models/download.log)" >&2
      exit 1
    fi

    # Loopback only, hard-coded: no flag, variable or per-host option changes it.
    # Nothing off this machine can reach the model, and this machine's tools never
    # call another machine's model (the only remote LLM is Lumo, over HTTP).
    #
    # --parallel 1: llama-server defaults to 4 slots and divides --ctx-size across
    # them; one aider/pi conversation needs the whole window in one slot.
    #
    # --ctx-size / --cache-type-k / --cache-type-v: the device profile (.config/llama/profile.sh) by RAM. q4_0
    # values were removed: prompt processing fell to ~28 tok/s at 12K depth, vs 160-205 with q8_0 or f16.
    #
    # --jinja: the model's own chat template, needed for tool calls (pi, opencode).
    # Thinking stays on by default (pi/aistack want it; the server splits it into
    # reasoning_content). One-shot callers (aider: commit messages, reviews) turn
    # it off per request with chat_template_kwargs.enable_thinking=false -- tested
    # on this model: reasoning_effort "none" is ignored, that kwarg works.
    #
    # Absolute store path: a launchd job gets launchd's minimal PATH, not a shell's.
    exec ${pkgs.llama-cpp}/bin/llama-server \
      --model "$MODEL_FILE" \
      --alias "${modelAlias}" \
      --host "${bindHost}" \
      --port "${toString port}" \
      --ctx-size "$LLAMA_CTX_SIZE" \
      --parallel 1 \
      --jinja \
      --n-gpu-layers 99 \
      --flash-attn on \
      --cache-type-k "$LLAMA_KV_K" \
      --cache-type-v "$LLAMA_KV_V"
  '';
in
{
  options.local.llamaServer.ctxSize = lib.mkOption {
    type = lib.types.nullOr lib.types.ints.positive;
    default = null;
    description = "Overrides the context window from .config/llama/profile.sh for this host.";
  };

  options.local.llamaServer.onDemand30b = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "MacBook mode: no always-on 9B daemon; the ai-dev local_edit loader serves the Qwen3-Coder-30B on demand (127.0.0.1:8084)";
  };

  config = lib.mkMerge [
    {
      # The local_edit loader needs llama-server on every host.
      environment.systemPackages = [ pkgs.llama-cpp ];
    }

    (lib.mkIf (!cfg.onDemand30b) {
      # gpc/gpa/gpr, aistack and opencode read these. The ${VAR:-default} form in
      # .zshrc_envvars_insecure is a fallback for hosts without this module; this
      # value wins because /etc/zshenv is sourced first. Loopback by name, never a
      # LAN address: _validate_llamacpp rejects any other host.
      environment.variables = {
        LLAMA_CPP_HOST = lib.mkForce "http://${bindHost}:${toString port}";
        LOCAL_LLM_MODEL = modelAlias;
      };

      # Must be `postActivation` (via lib.mkAfter, which merges with the other
      # modules' text): nix-darwin only embeds a hardcoded list of activationScripts
      # names in the built `activate`, so any other key evaluates fine in `nix eval`
      # and then never runs. Activation runs as root, so the user's HOME needs
      # `sudo --set-home -u`.
      system.activationScripts.postActivation.text = lib.mkAfter ''
        sudo --set-home -u ${username} bash <<'USERSCRIPT'
        mkdir -p "$HOME/.models"
        nohup bash -c '${modelDownloader}' </dev/null >>"$HOME/.models/download.log" 2>&1 &
        disown
        echo "[llama-model-downloader-local] Model check running in background -- tail ~/.models/download.log"
        USERSCRIPT
      '';

      # A LaunchDaemon with UserName (not a user agent), so it starts at boot on the
      # headless desktop as well as at login on the laptops. KeepAlive restarts it
      # after a crash; until the model file exists the launcher exits 1 and launchd
      # retries (ThrottleInterval keeps that from spinning).
      launchd.daemons.llama-server-local = {
        serviceConfig = {
          ProgramArguments = [
            "/bin/bash"
            "${serverLauncher}"
          ];
          EnvironmentVariables = {
            HOME = "/Users/${username}";
          };
          UserName = username;
          KeepAlive = true;
          RunAtLoad = true;
          ThrottleInterval = 30;
          StandardOutPath = "/tmp/llama-server-local.log";
          StandardErrorPath = "/tmp/llama-server-local.error.log";
        };
      };
    })

    (lib.mkIf cfg.onDemand30b {
      # Qwen3-Coder-30B local_edit model (loaded on demand by the ai-dev local_edit loader)
      environment.variables.LOCAL_EDIT_MODEL_FILE = "/Users/${username}/.models/${model30b.file}";
      environment.variables.LOCAL_BUILD_MODEL_FILE = "/Users/${username}/.models/${modelBuild.file}";

      system.activationScripts.postActivation.text = lib.mkAfter ''
        sudo --set-home -u ${username} bash <<'USERSCRIPT'
        mkdir -p "$HOME/.models"
        nohup bash -c '${downloader30b}; ${downloaderBuild}' </dev/null >>"$HOME/.models/download.log" 2>&1 &
        disown
        echo "[llama-model-downloader] Coder-30B and Qwen3.6-35B checks running in background -- tail ~/.models/download.log"
        USERSCRIPT
      '';
    })
  ];
}
