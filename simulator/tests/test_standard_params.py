# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""The standard parameter `bleed_out_s` (RFC player profile, PRF-12, modes/README.md "Standard parameters"):
optional, declared by no built-in mode, and read by the player's app for its timer, so a mode that declares it
declares it as the platform reads it.

    cd simulator && python -m unittest discover -s tests
"""

from __future__ import annotations

import unittest
from pathlib import Path

from atalaia_sim.mode import ModeError, check_manifest, load_mode

MODES = Path(__file__).resolve().parents[2] / "modes"


def manifest(spec):
    return {"id": "org.x.y", "version": "1", "roles": {"r": {}}, "params": {"bleed_out_s": spec}}


class BleedOutParamTests(unittest.TestCase):
    def test_a_mode_may_declare_it_optional_with_or_without_a_default(self):
        for spec in ({"type": "int", "min": 0, "max": 1800, "optional": True},
                     {"type": "int", "min": 30, "max": 900, "default": 300},
                     {"type": "int", "min": 0, "max": 0}):
            with self.subTest(spec):
                check_manifest(manifest(spec), "m")

    def test_a_mode_that_does_not_declare_it_is_fine(self):
        check_manifest({"id": "org.x.y", "version": "1", "roles": {"r": {}}}, "m")

    def test_a_declaration_the_platform_could_not_read_is_refused(self):
        for spec in ({"type": "string", "max": 5}, {"type": "bool"}, {"type": "int"}, {"type": "int", "min": 0},
                     {"type": "int", "max": 600}, {"type": "int", "min": -1, "max": 600},
                     {"type": "int", "min": 0, "max": 1801}, {"type": "int", "min": 600, "max": 300},
                     {"type": "int", "min": 0, "max": True}, {"type": "int", "min": 0.5, "max": 600}):
            with self.subTest(spec), self.assertRaises(ModeError):
                check_manifest(manifest(spec), "m")

    def test_no_built_in_mode_sets_it_by_default(self):
        for folder in sorted(MODES.iterdir()):
            if not (folder / "mode.yaml").is_file():
                continue
            spec = load_mode(folder).params.get("bleed_out_s")
            with self.subTest(folder.name):
                self.assertTrue(spec is None or "default" not in spec)


if __name__ == "__main__":
    unittest.main()
