#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Writes protocol/vectors/session_export.json, the game session's GPX and CSV exports.

    python3 tools/session_export_vectors.py           write the file
    python3 tools/session_export_vectors.py --check   fail if it is stale
    python3 tools/session_export_vectors.py --validate GPX_XSD=...  (see below)

Draft RFC "player profile, game session and after-action", increment 8 (PRF-20, SHR-*). The app writes a
finished session as a GPX 1.1 file and a CSV file (app/lib/session/session_export.dart); this is a second,
independent writer of the same two formats in plain Python (standard library only), so the vectors pin the
Dart code to a spec written twice, and a server that later reads or writes the same files (the upload,
increment 10) has its side. Each case gives the session as the app keeps it (its JSON), the phone's own track
(none today: increment 5), the phone's offset from UTC, and the expected file name stem, GPX and CSV, which
app/test/session/session_export_test.dart checks byte for byte.

The GPX is also checked against the GPX 1.1 XSD when the schema file is given: GPX_XSD=/path/gpx.xsd with
`xmllint` installed (the schema is Topografix's, not vendored here); without them this step is skipped, and the
app's test checks the schema's structure by hand.
"""

from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any, Optional

REPO = Path(__file__).resolve().parents[1]
OUT = REPO / "protocol" / "vectors" / "session_export.json"

COLUMNS = ["time_utc", "game_time_ms", "kind", "type", "team", "detail", "lat", "lon", "level", "beacon", "hr"]
HIDDEN = {"player", "owner", "replica"}
FOLD = dict(zip("àáâãäåçèéêëìíîïñòóôõöùúûüýÿ", "aaaaaaceeeeiiiinooooouuuuyy"))
FOLD["ß"] = "ss"
EPOCH = datetime.datetime(1970, 1, 1)


def iso_utc(ms: int) -> str:
    t = EPOCH + datetime.timedelta(milliseconds=ms)
    s = t.strftime("%Y-%m-%dT%H:%M:%S")
    return s + ("" if t.microsecond == 0 else ".%03d" % (t.microsecond // 1000)) + "Z"


def slug(name: str) -> str:
    s = "".join(FOLD.get(c, c) for c in name.lower())
    s = re.sub("[^a-z0-9]+", "-", s).strip("-")
    if len(s) > 30:
        s = s[:30].rstrip("-")
    return s or "game"


def stem(session: dict, offset_minutes: int) -> str:
    local = EPOCH + datetime.timedelta(milliseconds=session["started_at"], minutes=offset_minutes)
    return "atalaia-%04d%02d%02d-%s" % (local.year, local.month, local.day, slug(session.get("game_name", "")))


def number(v: float, places: int = 7) -> str:
    t = format(v, ".%df" % places)
    if "." in t:
        t = t.rstrip("0").rstrip(".")
    return "0" if t == "-0" else t


def xml_text(s: str) -> str:
    out = []
    for ch in s:
        r = ord(ch)
        if r in (9, 10, 13) or 0x20 <= r <= 0xD7FF or 0xE000 <= r <= 0xFFFD and r != 0xFFFE or 0x10000 <= r <= 0x10FFFF:
            out.append({"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&apos;"}.get(ch, ch))
    return "".join(out)


def is_gps(p: dict) -> bool:
    lat, lon = p.get("lat"), p.get("lon")
    return lat is not None and lon is not None and -90 <= lat <= 90 and -180 <= lon <= 180


def mode_fallback(mode: str) -> str:
    last = re.sub("[_-]+", " ", mode.split(".")[-1]).strip()
    return mode if not last else last[0].upper() + last[1:]


def gpx(session: dict, track: list[dict]) -> str:
    gps = sorted((p for p in track if is_gps(p)), key=lambda p: p["at"])
    beacons = any(not is_gps(p) and p.get("beacon") is not None for p in track)
    levels: list[int] = []
    for p in gps:
        lv = p.get("level") or 0
        if lv not in levels:
            levels.append(lv)
    name = session.get("game_name") or "Atalaia game"
    desc = "Atalaia game"
    if session.get("mode_id"):
        desc += ", mode " + mode_fallback(session["mode_id"])
    desc += ". "
    desc += "No track was recorded for this session." if not gps else "Track recorded on the player's phone."
    if beacons:
        desc += " Indoor beacon points are not GPS and are left out."
    o = ['<?xml version="1.0" encoding="UTF-8"?>',
         '<gpx version="1.1" creator="Atalaia" xmlns="http://www.topografix.com/GPX/1/1" '
         'xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v2" '
         'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
         'xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">',
         "  <metadata>",
         "    <name>%s</name>" % xml_text(name),
         "    <desc>%s</desc>" % xml_text(desc),
         "    <time>%s</time>" % iso_utc(session["started_at"]),
         "  </metadata>"]
    for lv in levels:
        o += ["  <trk>", "    <name>%s (level %d)</name>" % (xml_text(name), lv), "    <trkseg>"]
        for p in gps:
            if (p.get("level") or 0) != lv:
                continue
            lon = -180 if p["lon"] == 180 else p["lon"]
            line = '      <trkpt lat="%s" lon="%s">' % (number(p["lat"]), number(lon))
            if p.get("ele") is not None:
                line += "<ele>%s</ele>" % number(p["ele"], 2)
            line += "<time>%s</time>" % iso_utc(p["at"])
            if p.get("hr") is not None:
                line += ("<extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>%d</gpxtpx:hr>"
                         "</gpxtpx:TrackPointExtension></extensions>" % p["hr"])
            o.append(line + "</trkpt>")
        o += ["    </trkseg>", "  </trk>"]
    o.append("</gpx>")
    return "\n".join(o) + "\n"


def csv_field(v: str, text: bool = True) -> str:
    s = v
    if text and s and s[0] in "=+-@\t\r":
        s = "'" + s
    if re.search('[",\r\n]', s) or s != s.strip():
        s = '"' + s.replace('"', '""') + '"'
    return s


def detail(e: dict) -> str:
    if e["kind"] == "self":
        return e.get("note") or ""
    parts = []
    for k in sorted(e.get("data", {})):
        if k in HIDDEN:
            continue
        v = e["data"][k]
        if isinstance(v, bool):
            t = "true" if v else "false"
        elif isinstance(v, (int, float)):
            t = str(v)
        elif v is None:
            t = ""
        elif isinstance(v, str):
            t = v
        else:
            t = json.dumps(v, separators=(",", ":"), ensure_ascii=False)
        parts.append("%s=%s" % (k, t))
    return "; ".join(parts)[:500]


def timeline(session: dict) -> list[tuple[int, dict]]:
    entries = session.get("entries", [])
    selfd = sorted(e["at"] - e["game_ms"] for e in entries if e["kind"] == "self" and "game_ms" in e)
    recd = sorted(e["at"] - e["game_ms"] for e in entries if e["kind"] == "recorded" and "game_ms" in e)
    offset: Optional[int] = selfd[len(selfd) // 2] if selfd else (recd[0] if recd else None)
    items = []
    for i, e in enumerate(entries):
        g = e.get("game_ms")
        axis = offset + g if g is not None and offset is not None else e["at"]
        items.append((axis, 1 if e["kind"] == "self" else 0, i, e))
    items.sort(key=lambda t: t[:3])
    return [(a, e) for a, _, _, e in items]


def csv(session: dict, track: list[dict]) -> str:
    rows: list[tuple[int, int, list[str]]] = []
    order = 0
    for axis, e in timeline(session):
        gm = e.get("game_ms")
        rows.append((axis, order, [iso_utc(axis), "" if gm is None else str(gm), e["kind"], csv_field(e["type"]),
                                   csv_field(e.get("team") or ""), csv_field(detail(e)), "", "", "", "", ""]))
        order += 1
    for p in track:
        g = is_gps(p)
        if not g and p.get("beacon") is None:
            continue  # a bad fix is no row
        rows.append((p["at"], order, [iso_utc(p["at"]), "", "position", "gps" if g else "beacon", "", "",
                                      number(p["lat"]) if g else "", number(p["lon"]) if g else "",
                                      "" if p.get("level") is None else str(p["level"]),
                                      csv_field(p.get("beacon") or ""), "" if p.get("hr") is None else str(p["hr"])]))
        order += 1
    rows.sort(key=lambda r: r[:2])
    return "".join(",".join(r[2]) + "\r\n" for r in [(0, 0, COLUMNS)] + rows)


AT = 1796914800000  # 2026-12-10T15:00:00Z


def entry(kind: str, type_: str, at_off: int, game: Optional[int] = None, **kw: Any) -> dict:
    e: dict[str, Any] = {"kind": kind, "type": type_, "at": AT + at_off}
    if game is not None:
        e["game_ms"] = game
    e.update(kw)
    return e


def cases() -> list[dict[str, Any]]:
    full = {
        "id": "11111111-1111-4111-8111-111111111111", "field_id": "f1", "game_id": 7,
        "game_name": "Domingo à Noite", "mode_id": "org.atalaia.domination", "team": "red", "manual": False,
        "started_at": AT, "ended_at": AT + 23 * 60000 + 5000, "totals": {"red": 120, "blue": 90},
        "entries": [
            entry("recorded", "medic.heal", 600000, 600000, team="red", node=2,
                  data={"player": "p1", "remaining": 2, "player_heals_used": 1}),
            entry("self", "hit", 300000, 300000),
            entry("recorded", "kill.confirmed", 650000, 640000, team="red",
                  data={"player": "p9", "owner": "p3", "note": "a, \"b\"", "ok": True}),
            entry("self", "note", 900000, 900000, note="sprained ankle, \"left\"\nnext line"),
            entry("self", "note", 905000, 905000, note="=HYPERLINK(\"x\")"),
            entry("self", "kill", 910000, 910000),
            entry("recorded", "zone.captured", 1000, None, team="blue", node=1),
        ],
    }
    manual = {"id": "22222222-2222-4222-8222-222222222222", "game_name": "", "manual": True,
              "started_at": AT + 10 * 3600000, "ended_at": AT + 10 * 3600000 + 60000, "entries": []}
    cjk = {"id": "33333333-3333-4333-8333-333333333333", "game_name": "週日遊戲 <&> 'x'", "manual": True,
           "started_at": AT + 9 * 3600000 + 1500, "entries": [entry("self", "note", 5000, None, note=" edge ")]}
    pts = [
        {"at": AT + 1000, "lat": 38.7223456, "lon": -9.1393123, "ele": 12.5, "level": 0},
        {"at": AT + 7000, "lat": 38.7224, "lon": -9.1392, "level": 0, "hr": 142},
        {"at": AT + 5000, "beacon": "stair-2", "level": 1},
        {"at": AT + 9000, "lat": 91.0, "lon": 0.0, "level": 0},
        {"at": AT + 12000, "lat": -0.00000001, "lon": 180.0, "ele": -3.456, "level": 1},
        {"at": AT + 300000, "lat": 38.7225, "lon": -9.1391, "level": 0},
    ]
    return [
        {"name": "full session, no track", "session": full, "track": [], "offset_minutes": 0},
        {"name": "full session, the phone one hour ahead of UTC", "session": full, "track": [], "offset_minutes": 60},
        {"name": "late evening, local date differs from the UTC date", "session": full, "track": [],
         "offset_minutes": 540},
        {"name": "manual session, no name", "session": manual, "track": [], "offset_minutes": 0},
        {"name": "Chinese name, markup and an open session", "session": cjk, "track": [], "offset_minutes": 480},
        {"name": "track on two levels with a beacon, a bad fix and heart rate", "session": full, "track": pts,
         "offset_minutes": 0},
        {"name": "beacons only: no GPS, so no trk", "session": manual,
         "track": [{"at": AT + 10 * 3600000 + 100, "beacon": "hall", "level": 0}], "offset_minutes": 0},
    ]


def build() -> dict[str, Any]:
    out = []
    for c in cases():
        out.append({**c, "stem": stem(c["session"], c["offset_minutes"]), "gpx": gpx(c["session"], c["track"]),
                    "csv": csv(c["session"], c["track"])})
    return {
        "_doc": ("Known answers for the game session's exports (draft RFC 'player profile, game session and "
                 "after-action', increment 8; PRF-20, SHR-*). Each case: the session as the app keeps it (its JSON), "
                 "the phone's own track (points with at, lat, lon, ele, level, beacon, hr: the session model's TrackPoint tMs, lat, lon, altitudeM, level, beaconId, hr), the phone's "
                 "offset from UTC in minutes, and the expected file name stem, GPX and CSV. Written by "
                 "tools/session_export_vectors.py (--check fails when this file is stale); the app's writers "
                 "(app/lib/session/session_export.dart) are checked against it byte for byte."),
        "csv_columns": COLUMNS,
        "cases": out,
    }


def validate(data: dict[str, Any]) -> int:
    xsd = os.environ.get("GPX_XSD")
    xmllint = shutil.which("xmllint")
    if not xsd or not xmllint:
        print("GPX schema check skipped (set GPX_XSD and install xmllint)")
        return 0
    bad = 0
    for c in data["cases"]:
        with tempfile.NamedTemporaryFile("w", suffix=".gpx", delete=False, encoding="utf-8") as f:
            f.write(c["gpx"])
        r = subprocess.run([xmllint, "--noout", "--schema", xsd, f.name], capture_output=True, text=True)
        os.unlink(f.name)
        if r.returncode != 0:
            bad += 1
            print("%s: %s" % (c["name"], r.stderr.strip()), file=sys.stderr)
    return 1 if bad else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--check", action="store_true", help="fail if the file is stale")
    ap.add_argument("--validate", action="store_true", help="validate the GPX with xmllint and $GPX_XSD")
    args = ap.parse_args()
    data = build()
    text = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    if args.validate:
        return validate(data)
    if args.check:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            print(f"{OUT.relative_to(REPO)} is stale: run python3 tools/session_export_vectors.py", file=sys.stderr)
            return 1
        return 0
    OUT.write_text(text, encoding="utf-8")
    print(f"wrote {OUT.relative_to(REPO)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
