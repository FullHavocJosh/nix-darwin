"""AI_DEV_CONFIG gateway.env overrides reach the aidev_lib and remote_builder literals; an empty
config dir leaves the old literals in place. The doppler args are not tested here.

Run: python3 -m pytest .config/aistack/tests/test_cfg_overrides_lib.py -q
"""

import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
AISTACK = os.path.dirname(HERE)

OVERRIDES = {  # the gateway.env written into the config dir under test
    "TAMER_MINI_URL": "http://m.example:1/v1",
    "LUMO_PUBLIC_URL": "https://l.example/v1",
    "GATEWAY_V1_URL": "https://gw.example/v1",
    "TIERS_URL": "https://gw.example/tiers",
}
LOOKUPS = [  # (module, name, value with the overrides, fallback literal)
    ("aidev_lib", "TAMER_MINI_URL", "http://m.example:1/v1", "http://macminim1.rollet.family:3003/v1"),
    ("aidev_lib", "TAMER_PUBLIC_URL", "https://l.example/v1", "https://llm.rollet.family/lumo/v1"),
    ("remote_builder", "DEFAULT_URL", "https://gw.example/v1", "https://llm.rollet.family/v1"),
    ("remote_builder", "TIERS_URL", "https://gw.example/tiers", "https://llm.rollet.family/auto/v1/tiers"),
]


def lookup(mod, name, config_dir):
    """mod.name in a fresh interpreter whose AI_DEV_CONFIG is config_dir."""
    env = dict(os.environ)
    env.pop("AISTACK_TAMER_MINI_URL", None)  # hermetic whatever the caller has set
    env.pop("AISTACK_LUMO_PUBLIC_URL", None)
    env["AI_DEV_CONFIG"] = str(config_dir)
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    env["PYTHONPATH"] = AISTACK
    result = subprocess.run(
        [sys.executable, "-c", f"import {mod}; print({mod}.{name})"],
        cwd=AISTACK,
        env=env,
        capture_output=True,
        text=True,
    )
    assert result.returncode == 0, result.stderr
    return result.stdout.strip()


def test_cfg_overrides():
    with tempfile.TemporaryDirectory() as config_dir:
        with open(os.path.join(config_dir, "gateway.env"), "w", encoding="utf-8") as fh:
            fh.writelines(f"{key}={value}\n" for key, value in OVERRIDES.items())
        for mod, name, override, fallback in LOOKUPS:
            assert lookup(mod, name, config_dir) == override, (mod, name)

    with tempfile.TemporaryDirectory() as config_dir:  # empty: the old literals
        for mod, name, override, fallback in LOOKUPS:
            assert lookup(mod, name, config_dir) == fallback, (mod, name)


if __name__ == "__main__":
    test_cfg_overrides()
    print("all passed")
