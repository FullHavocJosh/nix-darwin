{ config, lib, ... }:
let
  home = "/Users/${config.system.primaryUser}";
in
{
  system.activationScripts.preActivation.text = lib.mkAfter ''
    # The aidev, advisor and gpr commands come from the private ai-dev repo.
    # A Mac without it would lose them silently, so fail activation instead.
    missing=""
    [ -e "${home}/ai-dev/install.sh" ] || missing="$missing ${home}/ai-dev/install.sh"
    [ -e "${home}/ai-dev/hooks/advisor_hook.py" ] || missing="$missing ${home}/ai-dev/hooks/advisor_hook.py"
    if [ -n "$missing" ]; then
      echo "error: ai-dev is not installed; missing:$missing" >&2
      echo "Clone FullHavocJosh/ai-dev to ~/ai-dev, run ~/ai-dev/install.sh, then run darwin-rebuild again." >&2
      exit 1
    fi
  '';

  # ai-dev reads its URLs and hostnames from ~/.config/ai-dev; the shared copy lives in the
  # private ai-info repo. Link it on every Mac so no host drifts onto placeholder defaults.
  system.activationScripts.postActivation.text = lib.mkAfter ''
    if [ -d "${home}/ai-info/config/ai-dev" ]; then
      if [ -L "${home}/.config/ai-dev" ] || [ ! -e "${home}/.config/ai-dev" ]; then
        sudo -u ${config.system.primaryUser} mkdir -p "${home}/.config"
        sudo -u ${config.system.primaryUser} ln -sfn "${home}/ai-info/config/ai-dev" "${home}/.config/ai-dev"
      else
        # A real directory may hold local edits: do not delete it.
        echo "warning: ${home}/.config/ai-dev is not a symlink; move it aside to link ai-info/config/ai-dev" >&2
      fi
    else
      echo "warning: ${home}/ai-info is missing; ai-dev config not linked" >&2
    fi
  '';
}
