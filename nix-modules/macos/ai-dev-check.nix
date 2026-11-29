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
    [ -e "${home}/.config/aistack/advisor_hook.py" ] || missing="$missing ${home}/.config/aistack/advisor_hook.py"
    if [ -n "$missing" ]; then
      echo "error: ai-dev is not installed; missing:$missing" >&2
      echo "Clone FullHavocJosh/ai-dev to ~/ai-dev, run ~/ai-dev/install.sh, then run darwin-rebuild again." >&2
      exit 1
    fi
  '';
}
