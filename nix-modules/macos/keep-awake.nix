{ pkgs, ... }:
let
  # Keeps the Mac awake while any tuios agent is working, through KeepingYouAwake's URL scheme
  # (keepingyouawake:///activate?minutes=N). A running caffeinate already holds the Mac awake (KeepingYouAwake
  # itself, a manual toggle, Claude Code), so nothing is started then. Each activation lasts 5 minutes and is
  # never deactivated: when the agents stop, the Mac can sleep again within 5 minutes.
  keepAwake = pkgs.writeShellScript "keep-awake-while-agents-work" ''
    export PATH=/opt/homebrew/bin:/usr/bin:/bin
    tuios list-agents --all-sessions --json 2>/dev/null \
      | /usr/bin/python3 -c 'import json,sys; sys.exit(0 if any(a.get("state") == "working" for a in json.load(sys.stdin).get("agents", [])) else 1)' \
      || exit 0
    /usr/bin/pgrep -x caffeinate >/dev/null && exit 0
    exec /usr/bin/open -g "keepingyouawake:///activate?minutes=5"
  '';
in
{
  # Laptop and work only: they install the keepingyouawake cask (packages-gui.nix). The desktop is headless.
  launchd.user.agents.keep-awake-while-agents-work.serviceConfig = {
    Label = "org.nixos.keep-awake-while-agents-work";
    ProgramArguments = [ "${keepAwake}" ];
    StartInterval = 30;
    RunAtLoad = true;
  };
}
