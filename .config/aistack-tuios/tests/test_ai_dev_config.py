"""Test ai_dev_config: config_dir, get over env and json files, and get_lines."""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import ai_dev_config


def _write(path, text):
    path.write_text(text, encoding="utf-8")
    return path


def test_config_dir_uses_env_var(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    assert ai_dev_config.config_dir() == tmp_path


def test_config_dir_rereads_env_var(tmp_path, monkeypatch):
    other = tmp_path / "other"
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    first = ai_dev_config.config_dir()
    monkeypatch.setenv("AI_DEV_CONFIG", str(other))
    assert first == tmp_path
    assert ai_dev_config.config_dir() == other


def test_config_dir_default_is_home_config(tmp_path, monkeypatch):
    monkeypatch.delenv("AI_DEV_CONFIG", raising=False)
    monkeypatch.setenv("HOME", str(tmp_path))
    assert ai_dev_config.config_dir() == tmp_path / ".config" / "ai-dev"


def test_get_default_when_dir_missing(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path / "nowhere"))
    assert ai_dev_config.get("URL") is None
    assert ai_dev_config.get("URL", "fallback") == "fallback"


def test_get_env_key_value(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(tmp_path / "gateway.env", "URL=http://gw:9\n\n# comment\nNAME='ai dev'\n")
    assert ai_dev_config.get("URL") == "http://gw:9"
    assert ai_dev_config.get("NAME") == "ai dev"
    assert ai_dev_config.get("MISSING", "fb") == "fb"


def test_get_env_double_quotes_and_inner_equals(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(tmp_path / "gateway.env", 'URL="http://gw?a=b"\n')
    assert ai_dev_config.get("URL") == "http://gw?a=b"


def test_get_env_empty_value_returns_default(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(tmp_path / "gateway.env", 'EMPTY=\nQUOTED=""\n')
    assert ai_dev_config.get("EMPTY", "fb") == "fb"
    assert ai_dev_config.get("QUOTED", "fb") == "fb"


def test_get_env_custom_file(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(tmp_path / "doppler.env", "DOPPLER_PROJECT=core\n")
    assert ai_dev_config.get("DOPPLER_PROJECT", file="doppler.env") == "core"


def test_get_json_top_level_values(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(tmp_path / "targets.json", json.dumps({"HOST": "nas", "PORT": 22}))
    assert ai_dev_config.get("HOST", file="targets.json") == "nas"
    assert ai_dev_config.get("PORT", file="targets.json") == "22"


def test_get_json_invalid_or_non_object(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(tmp_path / "bad.json", "{not json")
    _write(tmp_path / "list.json", "[1, 2]")
    assert ai_dev_config.get("HOST", "fb", file="bad.json") == "fb"
    assert ai_dev_config.get("HOST", "fb", file="list.json") == "fb"


def test_get_json_missing_null_and_empty_values(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(tmp_path / "targets.json", json.dumps({"A": None, "B": ""}))
    assert ai_dev_config.get("MISSING", "fb", file="targets.json") == "fb"
    assert ai_dev_config.get("A", "fb", file="targets.json") == "fb"
    assert ai_dev_config.get("B", "fb", file="targets.json") == "fb"


def test_get_unreadable_file_returns_default(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    (tmp_path / "gateway.env").mkdir()
    (tmp_path / "targets.json").mkdir()
    assert ai_dev_config.get("URL", "fb") == "fb"
    assert ai_dev_config.get("URL", "fb", file="targets.json") == "fb"


def test_get_home_default_without_config_file(tmp_path, monkeypatch):
    monkeypatch.delenv("AI_DEV_CONFIG", raising=False)
    monkeypatch.setenv("HOME", str(tmp_path))
    assert ai_dev_config.get("URL", "fallback") == "fallback"


def test_get_lines_skips_blank_and_comments(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    _write(
        tmp_path / "hosts.txt", "\n# a comment\n  nas.lan  \n\n# another\ntruenas.lan\n"
    )
    assert ai_dev_config.get_lines("hosts.txt") == ["nas.lan", "truenas.lan"]


def test_get_lines_missing_or_empty_file(tmp_path, monkeypatch):
    monkeypatch.setenv("AI_DEV_CONFIG", str(tmp_path))
    assert ai_dev_config.get_lines("missing.txt") is None
    assert ai_dev_config.get_lines("missing.txt", ["none"]) == ["none"]
    _write(tmp_path / "empty.txt", "\n   \n# only comments\n")
    assert ai_dev_config.get_lines("empty.txt", "fb") == "fb"
    (tmp_path / "adir").mkdir()
    assert ai_dev_config.get_lines("adir", "fb") == "fb"
