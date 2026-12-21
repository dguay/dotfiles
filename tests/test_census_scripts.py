"""Behavioral tests for the scheduled-task helper scripts in bin/."""

from __future__ import annotations

import datetime as dt
import importlib.machinery
import importlib.util
import os
from pathlib import Path
import sqlite3
import subprocess
import sys
import tempfile
import unittest

BIN = Path(__file__).resolve().parents[1] / "bin"


def load(name: str):
    loader = importlib.machinery.SourceFileLoader(name.replace("-", "_"), str(BIN / name))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def run(*args: str, env: dict | None = None) -> subprocess.CompletedProcess:
    return subprocess.run([sys.executable, *args], capture_output=True, text=True, env=env)


class WeekGateTests(unittest.TestCase):
    def test_runs_only_on_matching_weeks(self) -> None:
        # 2026-12-01 is ISO week 49, and 49 mod 4 = 1: the week a model once skipped.
        ran = run(str(BIN / "week-gate"), "1", "--date", "2026-12-01")
        self.assertEqual((ran.returncode, ran.stdout.strip()), (0, "Run (week 49)"))
        skipped = run(str(BIN / "week-gate"), "1", "--date", "2026-12-15")
        self.assertEqual((skipped.returncode, skipped.stdout.strip()), (1, "Skipped (week 51)"))


class BetStatusTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        (self.root / "git").mkdir()
        t3 = self.root / "t3"
        t3.mkdir()
        (t3 / "environment-id").write_text("env-1\n")
        db = sqlite3.connect(t3 / "statev2.sqlite")
        db.execute("create table orchestration_v2_projection_threads (thread_id text, title text, created_at text, deleted_at text)")
        db.executemany("insert into orchestration_v2_projection_threads values (?, ?, ?, null)", [
            ("thread:project:p:abc", "Deliver Motion Wall UX Changes", "2026-12-18T10:00:00Z"),
            ("thread:project:p:command%3Amcp%3Ax%3Adelegate-task%3Ay", "Sol: Pit Radio, wildcard", "2026-12-18T09:00:00Z"),
        ])
        db.commit()
        db.close()
        self.log = self.root / "bets.md"
        self.log.write_text(
            "## 2026-12-01 (board)\n\n"
            "1. **Old Idea** (New, web, Neon): hook.\n   Status:\n\n"
            "## 2026-12-18 (board)\n\n"
            "1. **Motion Wall** (From this week, tides, Fable): hook.\n   Status:\n\n"
            "2. **Pit Radio** (Wildcard, pit-engineer, Sol): hook.\n   Status:\n"
        )
        self.env = {**os.environ, "T3_USERDATA": str(t3), "BET_STATUS_GIT_ROOT": str(self.root / "git")}

    def test_fills_fired_and_ignored_but_not_young_or_delegate_matches(self) -> None:
        result = run(str(BIN / "bet-status"), "--log", str(self.log), "--today", "2026-12-20", env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        text = self.log.read_text()
        self.assertIn("   Status: ignored\n", text.split("## 2026-12-18")[0])
        self.assertIn('Status: fired (thread "Deliver Motion Wall UX Changes", 2026-12-18, t3-thread://v2/env-1/abc)', text)
        # Pit Radio only appears in the board's own delegate thread and is 2 days old: left empty.
        self.assertTrue(text.endswith("**Pit Radio** (Wildcard, pit-engineer, Sol): hook.\n   Status:\n"))


class ActionsWatchdogTests(unittest.TestCase):
    def test_projects_month_end_from_current_pace(self) -> None:
        watchdog = load("actions-watchdog")
        items = [
            {"date": "2026-12-01T00:00:00Z", "product": "actions", "unitType": "Minutes", "quantity": 800, "netAmount": 0, "repositoryName": "whisprd"},
            {"date": "2026-11-01T00:00:00Z", "product": "actions", "unitType": "Minutes", "quantity": 1900, "netAmount": 0, "repositoryName": "whisprd"},
        ]
        summary = watchdog.summarize(items, dt.date(2026, 12, 15))
        self.assertEqual((summary["minutes"], summary["projectedMinutes"], summary["percent"]), (800, 1653, 83))


if __name__ == "__main__":
    unittest.main()
