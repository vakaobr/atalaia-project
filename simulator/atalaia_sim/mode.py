# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Mode packages: the manifest (mode.yaml), scripts and tests.

A package is a main mode (``kind: mode``, the default), a modifier
(``kind: modifier``), which runs alongside a main mode on the same node, a
role package (``kind: role``), which brings roles of its own to any game:
a node given one of its roles runs that package alone (a Medic Kit next to
Domination's zone boxes runs no capture rules), or a scenario
(``kind: scenario``, decision P4R7): a ``field.lua`` with no ``node.lua``
and no roles, which runs on the field controller over role packages such
as ``org.atalaia.objectives`` and configures their nodes with mode
commands. A game names a main mode and its other parts with one id, joined
by ``+`` (``org.atalaia.domination+org.atalaia.codes+org.atalaia.medic``),
a scenario first (``org.club.foxhound+org.atalaia.objectives``);
:func:`compose` turns that into one mode: the main mode's roles run the
main mode's and the modifiers' scripts in order, each in its own
``do ... end`` block, and each role package's roles run its script alone.
A node's join names only what it runs (:meth:`Mode.node_mode_id`), never a
scenario, so the Field Box builds the same chunk from its stored presets
(firmware/esp32/main/box_game.c) without knowing the kinds.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Optional

import yaml

KINDS = ("mode", "modifier", "role", "scenario")
# A game's mode id travels in the join payload (protocol/join.md): 63 bytes at most.
MODE_ID_MAX = 63
SEPARATOR = "+"
# A mode command (CMD opcode 8, RFC 0001 Amendment 5): the GM's or a field script's
# word for a node's script, which gets it as cmd.mode with the command's name in its data.
COMMAND_NAME = re.compile(r"^[a-z][a-z0-9_]{0,23}$")
# The output functions a role may name in its `outputs:` (draft RFC "The expansion port", EXP-19,
# EXP-22): the uses a box's admin gives an output (firmware/esp32/main/outputs.c,
# outputs_function_ok), and a second output with the same use (siren.2).
OUTPUT_FUNCTION = re.compile(r"^(siren|strobe|smoke|light|horn|out\.[1-9])(\.[2-9])?$")
OUTPUTS_MAX = 8


class ModeError(Exception):
    pass


@dataclass(frozen=True)
class RolePart:
    """A role package inside a composed game: the nodes with one of its roles run it alone."""

    id: str
    node_script: str
    chunk_name: str
    param_names: tuple[str, ...]


@dataclass
class Mode:
    path: Path
    id: str
    name: str
    version: str
    roles: dict[str, Any]
    params: dict[str, dict[str, Any]]
    node_script: str
    field_script: Optional[str] = None
    kind: str = "mode"
    description: str = ""
    # Translated display strings: {lang: {name, description, params: {param: label},
    # commands: {command: label}}}.
    i18n: dict[str, Any] = field(default_factory=dict)
    # For a composed mode: the ids of the main mode and its other parts, in order.
    parts: tuple[str, ...] = ()
    # Commands the GM console offers for the nodes of some roles (manifest `commands`):
    # {name: {"roles": [...], "label": ...}}. They reach the node's script as cmd.mode.
    commands: dict[str, dict[str, Any]] = field(default_factory=dict)
    # The optional scoring contract (manifest `scoring`, decision BSC-2): how a box scores while it
    # holds, so a controller can project the points between two STATEs. None = the mode does not say.
    scoring: Optional[dict[str, Any]] = None
    # For a composed mode: role -> the role package its nodes run instead of node_script.
    role_parts: dict[str, RolePart] = field(default_factory=dict)
    # For a composed mode: the id of what the main mode's roles run (main mode and modifiers).
    main_id: str = ""
    # For a composed mode led by a scenario: the scenario's parameters, which only its field.lua
    # reads, so no node's join carries them.
    scenario_params: frozenset[str] = frozenset()
    # For a composed mode: the folders of its parts, main mode first, where a box looks for a
    # screen template (screen_template_find). Empty: the mode's own folder.
    part_paths: tuple[Path, ...] = ()

    @property
    def screen_folders(self) -> tuple[Path, ...]:
        """Where ui.screen(name) finds `assets/screens/<name>.yaml`, in the order a box looks."""
        return self.part_paths or (self.path,)

    @property
    def tests(self) -> list[Path]:
        folder = self.path / "tests"
        return sorted(folder.glob("*.yaml")) if folder.is_dir() else []

    def node_script_for(self, role: str) -> str:
        """The script a node with this role runs."""
        part = self.role_parts.get(role)
        return part.node_script if part else self.node_script

    def chunk_name_for(self, role: str) -> str:
        part = self.role_parts.get(role)
        return part.chunk_name if part else f"@{self.path.name}/node.lua"

    @property
    def gm_only_params(self) -> frozenset[str]:
        """Parameters only staff may read (manifest `gm_only: true`, decision M5-1): a Bomb's
        team codes, the codes of Codes, a terminal's revealed code. The field controller leaves
        them out of what players and the read token get; the nodes still receive them."""
        return frozenset(n for n, spec in self.params.items() if spec.get("gm_only"))

    def public_params(self, params: dict[str, Any]) -> dict[str, Any]:
        """A game's parameters without the gm_only ones."""
        hidden = self.gm_only_params
        return {k: v for k, v in params.items() if k not in hidden}

    def node_mode_id(self, role: str) -> str:
        """The mode id a node with this role is given in its join: what it runs."""
        part = self.role_parts.get(role)
        return part.id if part else (self.main_id or self.id)

    def params_for(self, role: str, params: dict[str, Any]) -> dict[str, Any]:
        """The game's parameters that a node with this role runs with (its join's)."""
        if not self.role_parts:
            return dict(params)
        part = self.role_parts.get(role)
        if part is not None:
            return {k: v for k, v in params.items() if k in part.param_names}
        others = {n for p in self.role_parts.values() for n in p.param_names} | self.scenario_params
        return {k: v for k, v in params.items() if k not in others}

    def resolve_params(self, overrides: dict[str, Any], teams: list[str]) -> dict[str, Any]:
        """Defaults from the manifest plus overrides, checked against the schema."""
        unknown = set(overrides) - set(self.params)
        if unknown:
            raise ModeError(f"{self.id}: unknown parameter(s) {sorted(unknown)}")
        values: dict[str, Any] = {}
        for name, spec in self.params.items():
            if name in overrides:
                value = overrides[name]
            elif "default" in spec:
                value = spec["default"]
            elif spec.get("optional"):
                continue
            else:
                raise ModeError(f"{self.id}: parameter '{name}' has no value")
            _check_param(self.id, name, spec, value, teams)
            values[name] = value
        return values


def _check_param(mode_id: str, name: str, spec: dict[str, Any], value: Any, teams: list[str]) -> None:
    kind = spec.get("type")
    where = f"{mode_id}: parameter '{name}'"
    if kind == "int":
        if not isinstance(value, int) or isinstance(value, bool):
            raise ModeError(f"{where} must be an integer, got {value!r}")
        if "min" in spec and value < spec["min"]:
            raise ModeError(f"{where} must be at least {spec['min']}")
        if "max" in spec and value > spec["max"]:
            raise ModeError(f"{where} must be at most {spec['max']}")
    elif kind == "bool":
        if not isinstance(value, bool):
            raise ModeError(f"{where} must be true or false, got {value!r}")
    elif kind == "team":
        if value not in teams:
            raise ModeError(f"{where} must be one of the game's teams {teams}, got {value!r}")
    elif kind == "string":
        if not isinstance(value, str):
            raise ModeError(f"{where} must be text, got {value!r}")
        if "max" in spec and len(value.encode()) > spec["max"]:
            raise ModeError(f"{where} must be at most {spec['max']} bytes")
    else:
        raise ModeError(f"{where} has unknown type {kind!r}")


# Standard parameters: names with a meaning the platform gives them, so a mode that declares one must declare
# it as the platform reads it. `bleed_out_s` (RFC player profile, PRF-12): the seconds a hit player may wait for
# a medic before they are out. Optional, and no mode has to set it; the player's app uses it for its timer
# when the mode (or a role package) declares it. Advice only: it changes nothing in a game.
BLEED_OUT_PARAM = "bleed_out_s"
BLEED_OUT_MAX_S = 1800


def check_standard_params(params: dict[str, Any], where: str) -> None:
    """A declared standard parameter has the type and range the platform reads: ``bleed_out_s`` is an
    ``int`` with ``min`` and ``max`` inside 0-1800 (and a default, when it has one, inside them too)."""
    spec = params.get(BLEED_OUT_PARAM)
    if spec is None:
        return
    name = f"{where}: parameter {BLEED_OUT_PARAM!r}"
    if spec.get("type") != "int":
        raise ModeError(f"{name} is the standard bleed-out time: type int")
    low, high = spec.get("min"), spec.get("max")
    for bound in (low, high):
        if isinstance(bound, bool) or not isinstance(bound, int):
            raise ModeError(f"{name} needs min and max, whole numbers within 0-{BLEED_OUT_MAX_S}")
    if not 0 <= low <= high <= BLEED_OUT_MAX_S:
        raise ModeError(f"{name} needs min and max within 0-{BLEED_OUT_MAX_S}")


def check_scoring(manifest: dict[str, Any], where: str) -> None:
    """The optional `scoring` block (decision BSC-2): ``scoring: {hold: {every: tick_s, points:
    points_per_tick}}`` says the mode's box scores `points` for the team that owns it every `every`
    seconds of game time, counted from the game's start. Each value is a whole number from 1 or the
    name of one of the mode's whole-number parameters. A mode that scores otherwise leaves the block
    out and keeps the 15 s of its STATEs."""
    scoring = manifest.get("scoring")
    if scoring is None:
        return
    if manifest.get("kind", "mode") != "mode":
        raise ModeError(f"{where}: only a mode (not a role package or scenario) has scoring")
    if not isinstance(scoring, dict) or set(scoring) != {"hold"}:
        raise ModeError(f"{where}: scoring has one key, hold: {{every, points}}")
    hold = scoring["hold"]
    if not isinstance(hold, dict) or set(hold) != {"every", "points"}:
        raise ModeError(f"{where}: scoring.hold has every and points")
    params = manifest.get("params") or {}
    for key in ("every", "points"):
        value = hold[key]
        if isinstance(value, bool) or not (isinstance(value, int) and value >= 1 or isinstance(value, str)):
            raise ModeError(f"{where}: scoring.hold.{key} is a whole number from 1 or a parameter's name")
        if isinstance(value, str):
            spec = params.get(value)
            if not isinstance(spec, dict) or spec.get("type") != "int":
                raise ModeError(f"{where}: scoring.hold.{key} names {value!r}, which is not an int parameter")
            if not isinstance(spec.get("min"), int) or spec["min"] < 1:
                raise ModeError(f"{where}: parameter {value!r} needs min: 1 or more to be a scoring.hold.{key}")


def hold_scoring(scoring: Optional[dict[str, Any]], params: dict[str, Any]) -> Optional[tuple[int, int]]:
    """A mode's `scoring.hold` with a game's parameters: (every in game ms, points), or None when
    the mode has no such block or a value cannot be read."""
    hold = (scoring or {}).get("hold")
    if not isinstance(hold, dict):
        return None
    values = []
    for key in ("every", "points"):
        value = hold.get(key)
        if isinstance(value, str):
            value = params.get(value)
        if isinstance(value, bool) or not isinstance(value, int) or value < 1:
            return None
        values.append(value)
    return values[0] * 1000, values[1]


def check_manifest(manifest: dict[str, Any], where: str) -> None:
    """The optional parts of a manifest: kind, commands and i18n."""
    kind = manifest.get("kind", "mode")
    if kind not in KINDS:
        raise ModeError(f"{where}: kind must be one of {', '.join(KINDS)}, got {kind!r}")
    if kind == "scenario":
        # A scenario runs on the field controller only (decision P4R7): its nodes run role
        # packages, so it has no roles and no GM commands of its own.
        if manifest.get("roles"):
            raise ModeError(f"{where}: a scenario has no roles: its nodes run role packages")
        if manifest.get("commands"):
            raise ModeError(f"{where}: a scenario has no commands: they are for the nodes' roles")
    params = manifest.get("params") or {}
    if not isinstance(params, dict) or not all(isinstance(spec, dict) for spec in params.values()):
        raise ModeError(f"{where}: params must map a parameter name to its schema")
    for name, spec in params.items():
        if not isinstance(spec.get("gm_only", False), bool):
            raise ModeError(f"{where}: parameter {name!r}: gm_only is true or false")
    check_standard_params(params, where)
    check_scoring(manifest, where)
    check_roles(manifest.get("roles"), where)
    commands = manifest.get("commands")
    if commands is not None:
        if not isinstance(commands, dict):
            raise ModeError(f"{where}: commands must map a command name to its roles and label")
        roles = manifest.get("roles") or {}
        for name, spec in commands.items():
            if not isinstance(name, str) or not COMMAND_NAME.match(name):
                raise ModeError(f"{where}: command {name!r}: 1-24 of a-z, 0-9 and _, "
                                "starting with a letter")
            if (not isinstance(spec, dict) or set(spec) - {"roles", "label"}
                    or not isinstance(spec.get("label"), str)
                    or not isinstance(spec.get("roles"), list) or not spec["roles"]
                    or not all(isinstance(r, str) and r in roles for r in spec["roles"])):
                raise ModeError(f"{where}: command {name!r} needs a label and a list of the "
                                "mode's roles")
    i18n = manifest.get("i18n")
    if i18n is None:
        return
    if not isinstance(i18n, dict):
        raise ModeError(f"{where}: i18n must map a language to its strings")
    for lang, strings in i18n.items():
        if not isinstance(lang, str) or not isinstance(strings, dict):
            raise ModeError(f"{where}: i18n.{lang} must be a map of strings")
        for key, value in strings.items():
            if key in ("params", "commands"):
                if not isinstance(value, dict) or not all(
                        isinstance(k, str) and isinstance(v, str) for k, v in value.items()):
                    what = "parameter" if key == "params" else "command"
                    raise ModeError(f"{where}: i18n.{lang}.{key} maps {what} names to labels")
            elif key in ("name", "description"):
                if not isinstance(value, str):
                    raise ModeError(f"{where}: i18n.{lang}.{key} must be text")
            else:
                raise ModeError(f"{where}: i18n.{lang} has an unknown key {key!r}")


def check_roles(roles: Any, where: str) -> None:
    """A role's optional `outputs:` (draft RFC "The expansion port", EXP-22): the output functions its
    script switches, 1-8 different ones of OUTPUT_FUNCTION, with `output` in the role's `requires:`
    (it cannot play without one) or `optional:` (it plays without), since that is what the start check
    looks at. Other role keys are not checked here."""
    if not isinstance(roles, dict):
        return
    for name, spec in roles.items():
        if not isinstance(spec, dict) or "outputs" not in spec:
            continue
        outputs = spec["outputs"]
        if (not isinstance(outputs, list) or not 1 <= len(outputs) <= OUTPUTS_MAX
                or not all(isinstance(o, str) and OUTPUT_FUNCTION.fullmatch(o) for o in outputs)
                or len(set(outputs)) != len(outputs)):
            raise ModeError(f"{where}: role {name!r}: outputs is a list of 1-{OUTPUTS_MAX} different output "
                            "functions: siren, strobe, smoke, light, horn or out.1-out.9 (siren.2 for a second)")
        listed = [n for key in ("requires", "optional") for n in (spec.get(key) or [])
                  if isinstance(spec.get(key), list)]
        if "output" not in listed:
            raise ModeError(f"{where}: role {name!r} lists outputs, so it needs output in its requires: "
                            "(it cannot play without one) or its optional: (it plays without)")


def load_mode(path: Path) -> Mode:
    manifest_path = path / "mode.yaml"
    if not manifest_path.exists():
        raise ModeError(f"{path}: no mode.yaml")
    node_path = path / "node.lua"
    field_path = path / "field.lua"
    return mode_from_text(
        path,
        manifest_path.read_text(encoding="utf-8"),
        node_path.read_text(encoding="utf-8") if node_path.exists() else None,
        field_path.read_text(encoding="utf-8") if field_path.exists() else None,
        where=str(manifest_path),
    )


def mode_from_text(path: Path, manifest_text: str, node_script: Optional[str],
                   field_script: Optional[str], where: str = "mode.yaml") -> Mode:
    """A mode from its files' text (load_mode reads them from a folder; the web view's
    POST /api/reload gets them from the mode editor). `path` names the mode's folder: the
    scripts' chunk names come from it. Raises ModeError, also for YAML that does not parse."""
    try:
        manifest = yaml.safe_load(manifest_text) or {}
    except yaml.YAMLError as exc:
        raise ModeError(f"{where}: not valid YAML: {exc}") from exc
    if not isinstance(manifest, dict):
        raise ModeError(f"{where}: a manifest is a map of keys and values")
    scenario = manifest.get("kind") == "scenario"
    for key in ("id", "version") if scenario else ("id", "version", "roles"):
        if key not in manifest:
            raise ModeError(f"{where}: missing '{key}'")
    check_manifest(manifest, where)
    check_files(manifest.get("kind", "mode"), node_script is not None, field_script is not None,
                str(path))
    return Mode(
        path=path,
        id=manifest["id"],
        name=manifest.get("name", manifest["id"]),
        version=str(manifest["version"]),
        roles=manifest.get("roles") or {},
        params=manifest.get("params") or {},
        node_script=node_script or "",
        field_script=field_script,
        kind=manifest.get("kind", "mode"),
        description=str(manifest.get("description", "")),
        i18n=manifest.get("i18n") or {},
        commands=manifest.get("commands") or {},
        scoring=manifest.get("scoring") or None,
    )


def check_files(kind: str, has_node: bool, has_field: bool, where: str) -> None:
    """A scenario is a field.lua and no node.lua (decision P4R7); every other kind has a node.lua."""
    if kind == "scenario":
        if has_node:
            raise ModeError(f"{where}: a scenario has no node.lua: its nodes run role packages")
        if not has_field:
            raise ModeError(f"{where}: a scenario needs a field.lua")
    elif not has_node:
        raise ModeError(f"{where}: no node.lua")


def compose_scripts(scripts: list[str]) -> str:
    """One Lua chunk from a main mode's script and its modifiers' scripts, in that order.

    Each script keeps its own locals in a do ... end block; handlers for the
    same event run in load order. One script is returned unchanged.
    """
    if len(scripts) == 1:
        return scripts[0]
    return "".join(f"do\n{s}\nend\n" for s in scripts)


def split_id(mode_id: str) -> list[str]:
    return mode_id.split(SEPARATOR)


def compose(main: Mode, modifiers: list[Mode]) -> Mode:
    """A main mode with modifiers and role packages: one id, one parameter schema.

    The main mode's roles run the main mode's and the modifiers' node scripts
    in one chunk; each role package's roles run that package alone. The field
    scripts of every part run together on the controller, in the id's order.
    Parameter, role and command names must differ between the parts.

    A scenario (decision P4R7) leads the id and is followed by at least one
    role package (``org.club.foxhound+org.atalaia.objectives``), optionally
    after one main mode and its modifiers
    (``org.club.foxhound+org.atalaia.respawn+org.atalaia.objectives``). It adds
    its field.lua (first) and its parameters, never a role: no node runs it,
    and no join names it.
    """
    scenario: Optional[Mode] = None
    if main.kind == "scenario":
        scenario = main
        if not modifiers:
            raise ModeError(f"{main.id} is a scenario: it needs a role package after it, such as "
                            "org.atalaia.objectives")
        lead: Optional[Mode] = None
        if modifiers[0].kind == "mode":
            lead, modifiers = modifiers[0], modifiers[1:]
    else:
        if not modifiers:
            return main
        if main.kind != "mode":
            raise ModeError(f"{main.id} is a {main.kind}; a game needs a main mode first")
        lead = main
    leaders = [m for m in (scenario, lead) if m is not None]
    seen = {m.id for m in leaders}
    if len(seen) != len(leaders):
        raise ModeError(f"{leaders[-1].id} is named twice")
    params: dict[str, dict[str, Any]] = {}
    for m in leaders:
        clash = set(params) & set(m.params)
        if clash:
            raise ModeError(f"{m.id} and {leaders[0].id} both have the parameter(s) {sorted(clash)}")
        params.update(m.params)
    roles = dict(lead.roles) if lead else {}
    commands = dict(lead.commands) if lead else {}
    first = leaders[0]
    mods: list[Mode] = []
    role_parts: dict[str, RolePart] = {}
    for mod in modifiers:
        if mod.kind == "scenario":
            raise ModeError(f"{mod.id} is a scenario: a scenario leads the game's id")
        if mod.kind == "mode":
            if scenario is not None:
                raise ModeError(f"{mod.id} is a main mode: a scenario's game has one, right after "
                                "the scenario")
            raise ModeError(f"{mod.id} is a main mode, not a modifier")
        if mod.id in seen:
            raise ModeError(f"{mod.id} is named twice")
        seen.add(mod.id)
        clash = set(params) & set(mod.params)
        if clash:
            raise ModeError(f"{mod.id} and {first.id} both have the parameter(s) {sorted(clash)}")
        params.update(mod.params)
        clash = set(commands) & set(mod.commands)
        if clash:
            raise ModeError(f"{mod.id} and {first.id} both have the command(s) {sorted(clash)}")
        commands.update(mod.commands)
        if mod.kind == "modifier":
            if lead is None:
                raise ModeError(f"{mod.id} is a modifier: it runs with a main mode, and this "
                                "scenario's game has none")
            mods.append(mod)
            continue
        clash = set(roles) & set(mod.roles)
        if clash:
            raise ModeError(f"{mod.id} and {first.id} both have the role(s) {sorted(clash)}")
        roles.update(mod.roles)
        part = RolePart(mod.id, mod.node_script, f"@{mod.path.name}/node.lua", tuple(mod.params))
        for role in mod.roles:
            role_parts[role] = part
    if scenario is not None and not role_parts:
        raise ModeError(f"{scenario.id} is a scenario: it needs a role package after it, such as "
                        "org.atalaia.objectives")
    parts = [*leaders, *modifiers]
    mode_id = SEPARATOR.join(m.id for m in parts)
    if len(mode_id.encode()) > MODE_ID_MAX:
        raise ModeError(f"{mode_id}: a mode with its modifiers is named in at most {MODE_ID_MAX} bytes")
    runs = [lead, *mods] if lead is not None else []
    fields = [m.field_script for m in parts if m.field_script is not None]
    i18n: dict[str, Any] = {}
    for lang in sorted({lang for m in parts for lang in m.i18n}):
        names = [m.i18n.get(lang, {}).get("name", m.name) for m in parts]
        labels: dict[str, str] = {}
        command_labels: dict[str, str] = {}
        for m in parts:
            labels.update(m.i18n.get(lang, {}).get("params", {}))
            command_labels.update(m.i18n.get(lang, {}).get("commands", {}))
        entry: dict[str, Any] = {"name": " + ".join(names), "params": labels}
        if command_labels:
            entry["commands"] = command_labels
        if "description" in first.i18n.get(lang, {}):
            entry["description"] = first.i18n[lang]["description"]
        i18n[lang] = entry
    return Mode(
        path=first.path,
        id=mode_id,
        name=" + ".join(m.name for m in parts),
        version=first.version,
        roles=roles,
        params=params,
        node_script=compose_scripts([m.node_script for m in runs]) if runs else "",
        field_script=compose_scripts(fields) if fields else None,
        kind="mode",
        description=first.description,
        i18n=i18n,
        parts=tuple(m.id for m in parts),
        commands=commands,
        role_parts=role_parts,
        main_id=SEPARATOR.join(m.id for m in runs),
        scenario_params=frozenset(scenario.params) if scenario is not None else frozenset(),
        part_paths=tuple(m.path for m in parts),
    )


def find_modes(paths: list[Path]) -> list[Path]:
    """Mode folders in the given paths: a mode folder itself or a folder of modes."""
    found = []
    for p in paths:
        if (p / "mode.yaml").exists():
            found.append(p)
        else:
            found.extend(sorted(m.parent for m in p.glob("*/mode.yaml")))
    return found
