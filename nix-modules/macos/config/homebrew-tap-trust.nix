{ config, lib, ... }:
{
  # Prepend tap trust setup to system.checks so it runs BEFORE brew bundle. cleanup = "check" runs
  # brew bundle cleanup from system.checks, ahead of activationScripts.homebrew, and fails on any
  # untrusted tap when ~/.homebrew/trust.json is missing.
  system.checks.text = lib.mkBefore ''
        USER_HOME=$(eval echo ~${config.system.primaryUser})
        TRUST_FILE="$USER_HOME/.homebrew/trust.json"
        mkdir -p "$USER_HOME/.homebrew"
        /usr/bin/python3 -c "
    import json, os
    tf = '$TRUST_FILE'
    taps = 'agavra/tap anomalyco/tap dopplerhq/cli gcenx/wine minio/stable music-assistant/tap nikitabobko/tap sableclient/sable seunggabi/tap slima4/claude-tui vitobotta/tap warrensbox/tap xykong/tap'.split()
    try:
        with open(tf) as f:
            d = json.load(f)
    except (OSError, ValueError):
        d = {}
    d['trustedtaps'] = sorted(set(d.get('trustedtaps', []) + taps))
    with open(tf, 'w') as f:
        json.dump(d, f, indent=2)
        f.write('\n')
    "
        chown ${config.system.primaryUser} "$TRUST_FILE"

        # Upgrades leave orphaned dependencies, and cleanup = "check" aborts on them. brew autoremove
        # removes one layer per run, so repeat until a dry run lists nothing (at most 5 layers).
        for _ in 1 2 3 4 5; do
          [ -z "$(sudo -u ${config.system.primaryUser} HOME="$USER_HOME" /opt/homebrew/bin/brew autoremove --dry-run 2>/dev/null)" ] && break
          sudo -u ${config.system.primaryUser} HOME="$USER_HOME" /opt/homebrew/bin/brew autoremove || break
        done
  '';
}
