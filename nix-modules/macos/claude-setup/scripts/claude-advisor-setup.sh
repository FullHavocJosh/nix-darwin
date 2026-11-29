set -euo pipefail
A="${AI_DEV_HOME:-$HOME/ai-dev}"
mkdir -p "$HOME/.claude/output-styles" "$HOME/.local/bin"
ln -sfn "$A/hooks/advisor-style.md" "$HOME/.claude/output-styles/advisor.md"
ln -sfn "$A/hooks/advisor_hook.py" "$HOME/.local/bin/advisor"
path="$HOME/.claude/settings.json"
[ -f "$path" ] || exit 0
python3 - "$path" <<'PYEOF'
import json, os, sys
path = sys.argv[1]
with open(path) as f:
    settings = json.load(f)
before = json.dumps(settings, sort_keys=True)
hook = "python3 \"$HOME/ai-dev/hooks/advisor_hook.py\""
for rules in settings.get("hooks", {}).values():
    for rule in rules:
        rule_hooks = rule.get("hooks", [])
        for h in rule_hooks:
            if ".config/aistack/advisor_hook.py" in h.get("command", ""):
                h["command"] = hook
        seen = set()
        kept = []
        for h in rule_hooks:
            cmd = h.get("command", "")
            if cmd not in seen:
                seen.add(cmd)
                kept.append(h)
        rule["hooks"] = kept
    rules[:] = [r for r in rules if r.get("hooks")]
pre = settings.setdefault("hooks", {}).setdefault("PreToolUse", [])
if not any(h.get("command") == hook for r in pre for h in r.get("hooks", [])):
    pre.append({"matcher": ".*", "hooks": [{"type": "command", "command": hook, "timeout": 10}]})
settings.setdefault("outputStyle", "Advisor")
if json.dumps(settings, sort_keys=True) != before:
    with open(path + ".tmp", "w") as f:
        json.dump(settings, f, indent=2)
        f.write("\n")
    os.replace(path + ".tmp", path)
    print("[claude] Updated settings.json: advisor mode on (hook and output style)")
PYEOF
