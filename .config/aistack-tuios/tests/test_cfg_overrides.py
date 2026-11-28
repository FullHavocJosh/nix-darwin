"""Tests for config overrides via ai_dev_config.get."""

import os
import subprocess
import sys
import tempfile


def run_subprocess(cwd, env, cmd):
    """Run subprocess with given cwd and env."""
    return subprocess.run(
        cmd,
        cwd=cwd,
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )


def test_aidev_tiers_override():
    """Test that aidev_tiers picks up GATEWAY_URL from config."""
    tmp_path = tempfile.mkdtemp()
    config_file = os.path.join(tmp_path, "gateway.env")
    with open(config_file, "w") as f:
        f.write("GATEWAY_URL=https://gw.example/auto/v1\n")

    env = {
        "AI_DEV_CONFIG": tmp_path,
        "PYTHONPATH": os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."),
    }

    result = run_subprocess(
        tmp_path,
        env,
        [sys.executable, "-c", "import aidev_tiers; print(aidev_tiers._URL)"],
    )

    assert result.returncode == 0
    assert result.stdout.strip() == "https://gw.example/auto/v1"


def test_aidev_tiers_fallback():
    """Test that aidev_tiers falls back to the literal when config is empty."""
    tmp_path = tempfile.mkdtemp()

    env = {
        "AI_DEV_CONFIG": tmp_path,
        "PYTHONPATH": os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."),
    }

    result = run_subprocess(
        tmp_path,
        env,
        [sys.executable, "-c", "import aidev_tiers; print(aidev_tiers._URL)"],
    )

    assert result.returncode == 0
    assert result.stdout.strip() == "https://llm.rollet.family/auto/v1"


def test_planner_local_override():
    """Test that planner_local picks up GATEWAY_BASE from config."""
    tmp_path = tempfile.mkdtemp()
    config_file = os.path.join(tmp_path, "gateway.env")
    with open(config_file, "w") as f:
        f.write("GATEWAY_BASE=https://gw.example/auto\n")

    env = {
        "AI_DEV_CONFIG": tmp_path,
        "PYTHONPATH": os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."),
    }

    result = run_subprocess(
        tmp_path,
        env,
        [sys.executable, "-c", "import planner_local; print(planner_local.GATEWAY_BASE)"],
    )

    assert result.returncode == 0
    assert result.stdout.strip() == "https://gw.example/auto"


def test_planner_local_fallback():
    """Test that planner_local falls back to the literal when config is empty."""
    tmp_path = tempfile.mkdtemp()

    env = {
        "AI_DEV_CONFIG": tmp_path,
        "PYTHONPATH": os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."),
    }

    result = run_subprocess(
        tmp_path,
        env,
        [sys.executable, "-c", "import planner_local; print(planner_local.GATEWAY_BASE)"],
    )

    assert result.returncode == 0
    assert result.stdout.strip() == "https://llm.rollet.family/auto"


def test_aidev_pick_gateway_override():
    """Test that aidev_pick picks up GATEWAY_URL from config."""
    tmp_path = tempfile.mkdtemp()
    config_file = os.path.join(tmp_path, "gateway.env")
    with open(config_file, "w") as f:
        f.write("GATEWAY_URL=https://gw.example/auto/v1\n")

    env = {
        "AI_DEV_CONFIG": tmp_path,
        "PYTHONPATH": os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."),
    }

    result = run_subprocess(
        tmp_path,
        env,
        [sys.executable, "-c", "import aidev_pick; print(aidev_pick.GATEWAY_TIERS)"],
    )

    assert result.returncode == 0
    assert result.stdout.strip() == "https://gw.example/auto/v1"


def test_aidev_pick_gateway_fallback():
    """Test that aidev_pick falls back to the literal when config is empty."""
    tmp_path = tempfile.mkdtemp()

    env = {
        "AI_DEV_CONFIG": tmp_path,
        "PYTHONPATH": os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."),
    }

    result = run_subprocess(
        tmp_path,
        env,
        [sys.executable, "-c", "import aidev_pick; print(aidev_pick.GATEWAY_TIERS)"],
    )

    assert result.returncode == 0
    assert result.stdout.strip() == "https://llm.rollet.family/auto/v1"
