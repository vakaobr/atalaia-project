# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: AGPL-3.0-or-later
"""The achievements catalogue (RFC 0000 section 7, increment 11; decisions PRF-25, STS-*): code, not data, so a rule
is one anyone can read and check. An achievement is an id, a tier, a rule and its name and description in the four
languages of the server and the app (pt-PT, en, de, zh-TW; the pt-PT text is gender-neutral and impersonal).

A rule reads **only recorded data**: the lifetime counters (``player_stats``, counted from an ended game's synced
events) or one game's contribution (``player_stat_games``). Nothing a player noted down can reach a rule (PRF-1): the
functions below get two plain mappings and nothing else.

Two kinds:

- ``stat``: the counter ``stat`` has reached ``need``. Earned once, kept until the account is erased: counters only go
  up, and a reset of the counters leaves what was earned.
- ``game``: one game's contribution is enough (``played_without_respawn``). Earned in that game; if a late event of that
  very game takes it back (a respawn that arrives after the game ended), the achievement is withdrawn with the recount.

Third kind (increment 12): ``kudos`` ("first kudos received"), earned by ``services/kudos.py`` when another account
gives kudos, never by the counters; it is kept until the account is erased like the others.

Not built (the RFC lists it): "chrono passed at 3 fields" (the counters keep no field, STS-6).
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Mapping, Optional

LANGUAGES = ("pt", "en", "de", "zh-tw")
DEFAULT_LANGUAGE = "en"
TIERS = ("bronze", "silver", "gold")
HOUR_MS = 3_600_000


@dataclass(frozen=True)
class Achievement:
    id: str
    tier: str
    kind: str                       # "stat", "game" or "kudos"
    stat: Optional[str] = None      # the counter, for a "stat" rule
    need: int = 0                   # the value it must reach
    texts: Mapping[str, tuple[str, str]] = None  # type: ignore[assignment]  # language -> (name, description)

    def met(self, stats: Mapping[str, Any], game: Optional[Mapping[str, Any]]) -> bool:
        """Whether the rule holds for the lifetime ``stats`` or, for a game rule, that game's ``contribution``."""
        if self.kind == "stat":
            return int(stats.get(self.stat or "", 0)) >= self.need
        if self.kind == "kudos":
            return False  # earned when kudos arrive (services/kudos.py), not by a counter
        return game is not None and played_without_respawn(game)

    def progress(self, stats: Mapping[str, Any]) -> Optional[dict[str, Any]]:
        """``{stat, have, need}`` for a counter rule, None for a game rule."""
        if self.kind != "stat":
            return None
        return {"stat": self.stat, "have": min(int(stats.get(self.stat or "", 0)), self.need), "need": self.need}


def played_without_respawn(game: Mapping[str, Any]) -> bool:
    """Played the game, in a game that had respawns (someone respawned or the mode is the respawn mode), and never did."""
    return bool(game.get("games_played")) and bool(game.get("respawn_game")) and not int(game.get("respawns", 0))


def _stat(id: str, tier: str, stat: str, need: int, **texts: tuple[str, str]) -> Achievement:
    return Achievement(id, tier, "stat", stat, need, {"zh-tw": texts.pop("zh_tw"), **texts})


CATALOGUE: tuple[Achievement, ...] = (
    _stat("first_game", "bronze", "games_played", 1,
          pt=("Primeiro jogo", "Um jogo terminado em que o campo registou a participação."),
          en=("First game", "A finished game the field recorded you in."),
          de=("Erstes Spiel", "Ein beendetes Spiel, in dem das Spielfeld deine Teilnahme erfasst hat."),
          zh_tw=("第一場遊戲", "完成一場由場地記錄你參與的遊戲。")),
    _stat("games_10", "bronze", "games_played", 10,
          pt=("10 jogos", "Dez jogos terminados com participação registada."),
          en=("10 games", "Ten finished games with your part recorded."),
          de=("10 Spiele", "Zehn beendete Spiele mit erfasster Teilnahme."),
          zh_tw=("10 場遊戲", "完成十場有參與記錄的遊戲。")),
    _stat("games_50", "silver", "games_played", 50,
          pt=("50 jogos", "Cinquenta jogos terminados com participação registada."),
          en=("50 games", "Fifty finished games with your part recorded."),
          de=("50 Spiele", "Fünfzig beendete Spiele mit erfasster Teilnahme."),
          zh_tw=("50 場遊戲", "完成五十場有參與記錄的遊戲。")),
    _stat("games_100", "gold", "games_played", 100,
          pt=("100 jogos", "Cem jogos terminados com participação registada."),
          en=("100 games", "One hundred finished games with your part recorded."),
          de=("100 Spiele", "Hundert beendete Spiele mit erfasster Teilnahme."),
          zh_tw=("100 場遊戲", "完成一百場有參與記錄的遊戲。")),
    _stat("first_win", "bronze", "wins", 1,
          pt=("Primeira vitória", "Um jogo terminado em que a equipa ficou à frente no placar."),
          en=("First win", "A finished game where your team ended ahead on the scoreboard."),
          de=("Erster Sieg", "Ein beendetes Spiel, in dem dein Team in der Wertung vorne lag."),
          zh_tw=("首次獲勝", "完成一場你的隊伍在計分板上領先的遊戲。")),
    _stat("wins_10", "silver", "wins", 10,
          pt=("10 vitórias", "Dez jogos terminados com a equipa à frente no placar."),
          en=("10 wins", "Ten finished games with your team ahead on the scoreboard."),
          de=("10 Siege", "Zehn beendete Spiele, in denen dein Team in der Wertung vorne lag."),
          zh_tw=("10 次獲勝", "十場遊戲中你的隊伍在計分板上領先。")),
    Achievement("no_respawn", "silver", "game", texts={
        "pt": ("Sem reentrar", "Um jogo com reentradas em que a participação acabou sem nenhuma."),
        "en": ("Never respawned", "A game with respawns that you finished without using one."),
        "de": ("Ohne Respawn", "Ein Spiel mit Respawns, das du ohne einen einzigen beendet hast."),
        "zh-tw": ("不曾重生", "在有重生機制的遊戲中，一次都沒有重生就完成。")}),
    _stat("heals_5", "bronze", "heals_received", 5,
          pt=("5 curas", "Cinco curas recebidas de um Kit de Médico."),
          en=("5 heals", "Five heals received from a Medic Kit."),
          de=("5 Heilungen", "Fünf Heilungen von einem Medic-Kit erhalten."),
          zh_tw=("5 次治療", "從醫療包接受五次治療。")),
    _stat("first_vip", "silver", "vip_extractions", 1,
          pt=("Primeira extração", "Um VIP extraído com o identificador registado."),
          en=("First VIP extraction", "A VIP extracted under your recorded player id."),
          de=("Erste VIP-Evakuierung", "Ein VIP, der unter deiner erfassten Spieler-ID evakuiert wurde."),
          zh_tw=("首次護送成功", "以你記錄的玩家代號成功撤離一名 VIP。")),
    _stat("first_chrono", "bronze", "chrono_passes", 1,
          pt=("Cronógrafo aprovado", "Uma passagem pelo cronógrafo aprovada num jogo."),
          en=("Chrono passed", "A chronograph check passed during a game."),
          de=("Chrono bestanden", "Eine Chrono-Prüfung während eines Spiels bestanden."),
          zh_tw=("測速通過", "在遊戲中通過一次測速檢查。")),
    _stat("banker_100", "bronze", "money_deposited", 100,
          pt=("Banqueiro", "Cem unidades depositadas em bancos de jogo."),
          en=("Banker", "One hundred units deposited in game banks."),
          de=("Bankier", "Hundert Einheiten in Spielbanken eingezahlt."),
          zh_tw=("銀行家", "在遊戲銀行存入一百單位。")),
    _stat("ten_hours", "silver", "time_played_ms", 10 * HOUR_MS,
          pt=("Dez horas em jogo", "Dez horas de jogos terminados."),
          en=("Ten hours in the field", "Ten hours of finished games."),
          de=("Zehn Stunden im Spiel", "Zehn Stunden beendeter Spiele."),
          zh_tw=("十小時", "累計十小時已結束的遊戲時間。")),
    Achievement("first_kudos", "bronze", "kudos", texts={
        "pt": ("Primeiros kudos", "Kudos recebidos de alguém que jogou o mesmo jogo."),
        "en": ("First kudos", "Kudos received from someone who played the same game."),
        "de": ("Erste Kudos", "Kudos von jemandem erhalten, der dasselbe Spiel gespielt hat."),
        "zh-tw": ("第一個讚", "收到同一場遊戲中另一位玩家給的讚。")}),
)

BY_ID = {a.id: a for a in CATALOGUE}
GAME_RULES = tuple(a for a in CATALOGUE if a.kind == "game")


def language(code: Optional[str]) -> str:
    """The catalogue's language for a code such as ``pt``, ``zh-TW`` or ``zh_tw`` (English for anything else)."""
    if not code:
        return DEFAULT_LANGUAGE
    code = code.strip().lower().replace("_", "-")
    if code in LANGUAGES:
        return code
    return {"pt-pt": "pt", "zh-hant-tw": "zh-tw", "zh-hant": "zh-tw"}.get(code, DEFAULT_LANGUAGE)


def text(achievement: Achievement, lang: str) -> tuple[str, str]:
    return achievement.texts[lang]


def earned_by(stats: Mapping[str, Any], game: Optional[Mapping[str, Any]]) -> list[Achievement]:
    """Every achievement whose rule holds for these lifetime counters (and this game's contribution, if any)."""
    return [a for a in CATALOGUE if a.met(stats, game)]
