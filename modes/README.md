# Game modes

Each mode is a folder with a manifest and one or two Lua scripts:

```
<mode>/
  mode.yaml     id, version, licence, kind, minimum device tier, roles, parameters, GM commands, translations
  node.lua      runs on each prop with the mode's role (a scenario has none)
  field.lua     optional: runs on the field controller for logic across props
  assets/       optional: sound clips, screen templates (assets/screens/<name>.yaml)
  tests/        event sequences with expected results
```

The GM console builds its settings form from `params` in `mode.yaml`, so GMs never edit Lua. A mode can also be written in blocks in the simulator's mode editor, which generates these files ([simulator/README.md](../simulator/README.md#write-a-mode-in-blocks)).

| Mode | Kind | Runs on | Status |
| --- | --- | --- | --- |
| [Domination](domination/) | main mode | boxes | Runs in the simulator and on the Field Box; its screens are YAML templates since phase 3; the GM's owner override works (E7); 7 tests |
| [Bomb / Rush](bomb/) | main mode | boxes | Runs in the simulator and on the Field Box (played on a Heltec V4.3, 2026-10-20); per-team keypad codes since the mode pack; its screens are YAML templates since phase 3, with the arm and defuse holds filling a bar; an explosion ends the game (GE-10), and can fire the box's smoke and siren outputs (expansion port, increment 4); 17 tests |
| [Hold-All Domination](holdall/) | main mode | boxes + controller (`field.lua`) | Mode pack (phase 2); 5 tests, plus simulator, controller and host-box tests |
| [Last Stand](laststand/) | main mode | boxes + controller (`field.lua`) | Mode pack (phase 2); 5 tests, plus simulator and controller tests |
| [Codes](codes/) | modifier | boxes, alongside any main mode | Mode pack (phase 2); 3 tests (alone, with Domination, with Bomb's team codes), plus simulator and host-box tests |
| [Kill Confirmed](kill_confirmed/) | main mode | boxes and Android props with NFC | Phase 3; 2 tests, plus host-box tests with signed tags |
| [Respawn and Lives](respawn/) | main mode | boxes and Android props with NFC (or team buttons) | Phase 3; 3 tests |
| [Player Check-in](player_checkin/) | main mode | boxes and Android props with NFC | Phase 3; 2 tests |
| [Medic Kit](medic/) (Ligaduras) | role package | its own boxes and Android props with NFC, next to any main mode; controller (`field.lua`) | After phase 3 plan phase E; 7 tests, plus simulator, controller, host-box, browser and on-device tests |
| [Master and Satellites](master_satellites/) (Mestre e Satélites) | main mode | boxes + controller (`field.lua`) | Phase 4 plan phase 1, in software; test-played on four bench boxes on 2026-11-01, not yet in a field; the master's siren when one team holds every satellite (expansion port, increment 4); 13 tests, plus controller, host-box and Field Box preset tests |
| [Target Windows](target_windows/) (Janelas de Alvo) | main mode | boxes with the target addon (`hit`, `led`) | Phase 4 plan phase 2: the logic, in software; the addon does not exist yet (HW2), so it is not a Field Box preset and no Android prop offers it; 7 tests |
| [Hacking Terminal](hacking_terminal/) (Hackeia o terminal) | main mode | boxes and Android props with a keypad | Phase 4 plan phase 4, in software (not yet on a phone in the field: HW3); 13 tests, plus controller, host-box, Field Box preset, browser and Dart tests |
| [VIP / Payload](vip_payload/) (VIP / Carga) | main mode | checkpoint boxes and Android props, a payload prop with GPS (Android), the VIP's phone through the controller (`field.lua`) | Phase 4 plan phase 5, in software (not yet with real GPS in the field: HW3); 8 tests, plus simulator, controller, host-box, Field Box preset, browser and Dart tests |
| [Money Factory](money_factory/) (Fábrica de Dinheiro) | main mode | factory and bank boxes and Android props with NFC + controller (`field.lua`) | Phase 3, built after the maintainer's go-ahead of 2026-10-23 (decision A1's blocker solved by the controller, MF-A1 to MF-A12), in software (not yet on radio hardware); 10 tests, plus simulator, controller, host-box, Field Box preset, browser and Dart tests |
| [Progressive Domination](progressive_domination/) (Domínio Progressivo) | main mode | boxes + controller (`field.lua`) | Maintainer's request of 2026-10-26, in software (not yet on radio hardware); 8 tests, plus simulator, controller, firmware and Dart tests |
| [Sabotage](sabotage/) (Sabotagem) | main mode | boxes | Maintainer's request of 2026-10-28, in software (not yet on radio hardware); 13 tests, plus simulator, firmware (host box and picker, reference images) and Dart tests |
| [Objectives](objectives/) (Objetivos) | role package for custom scenarios | boxes and Android props, set up by a scenario's `field.lua` on the controller | Phase 4 plan phase 6, in software (not yet on radio hardware); 9 tests, 7 of them with a hand-written example scenario, plus simulator, controller, host-box, Field Box preset, browser and Dart tests; the scenario compiler (plan phase 7, in software) writes scenario packages from a YAML manifest and plays the same tests with its own Foxhound |

The script API is described in the "Game runtime and scripting" section of the [design specification](../docs/design-spec.md), and implemented in [`core/src/script_api.c`](../core/src/script_api.c).

Standard events, their data fields and their default priorities are listed in [`protocol/schema/events.yaml`](../protocol/schema/events.yaml); `emit()` uses that priority unless you pass `{ prio = ... }`. `team` and `squad` may go in any event's data. A mode's own events are named `x.<club>.<name>` and can carry any data. Tests fail if a mode emits anything else, or an event too large for a LoRa packet (200 bytes, see [protocol/README.md](../protocol/README.md#events-on-lora)).

## The mode pack (phase 2)

Ideas from public community requests (design specification sections 2 and 15); the rules and texts are our own.

- **Hold-All Domination** (`org.atalaia.holdall`): boxes are captured as in Domination, but they do not score. The controller's `field.lua` scores a team only while it holds every zone box (`points_per_tick` every `tick_s` seconds, the first tick one full `tick_s` after the last box fell), and only with at least `min_zones` boxes in play. Events: `holdall.scoring_start` and `holdall.scoring_stop` (from the controller).
- **Last Stand** (`org.atalaia.laststand`): the `defenders` hold every zone when the game starts. Once their defence is set up, a countdown of `countdown_s` runs while they hold `last_zones` zones or fewer (default: 1 of N); retaking a zone stops it, and it starts over (`reset`, the default) or carries on where it stopped. When it runs out, `laststand.defeated` is logged and, with `end_game`, the game ends with the `attackers` as winners. Events: `laststand.countdown_start` and `laststand.countdown_cancel` (with `duration_s`), `laststand.defeated`.
- **Bomb team codes**: with `team_codes` (`red=1234,blue=5678`) the keypad arms and defuses instead of the team buttons. In standby a team's code arms the bomb for that team; once armed, another team's code defuses it. `bomb.armed` and `bomb.defused` then carry the team and `reason: code`. Without `team_codes` the bomb behaves exactly as before.
- **Bomb's end** (GE-10): an explosion ends the game, the team that armed the bomb winning: right after `bomb.exploded` and the `exploded` screen the script calls `game.win(<that team>)` (the attackers; with team codes, whichever team's code armed it), so the box shows EXPLODED and, on a controller, the game ends (Bomb has no `field.lua`; see `game.win()` below). A defuse does not end the game: the bomb stays `defused` (or goes back to standby with `reset_after_defuse`) and the game runs on until the GM ends it. Bomb has no time limit of its own. After a power loss in a game a controller leads, the box starts afresh (standby), so no explosion and no end; a box playing a game on its own gives the armed bomb back with its fuse, and if the fuse ran out meanwhile it explodes at once and ends the game. The Codes modifier does not touch the end. Sabotage (its own mode) is unchanged.
- **Bomb's smoke and siren** (expansion port, increment 4): `smoke_s` and `siren_s` (0-10 s, empty or 0 by default: off) fire the box's `smoke` and `siren` outputs when the bomb explodes, with `cap("smoke"):pulse(ms)` from the script's `game.end` handler. The explosion ends the game, and a box turns every output off when a game ends, before its `game.end` handlers run; what they switch on is the end's grace, so at most 10 s (hence the limit). A box without that output, or with outputs not enabled by its admin, ignores the call. See "Outputs" below.
- **Bomb hold progress**: while the attackers hold their button in standby, the `standby` screen's data has `progress` (0-1, in hundredths); while the defenders hold on the armed bomb, the `countdown`'s has `defuse`. Letting go early drops the key and the bar empties.
- **Codes** (`org.atalaia.codes`, a modifier): `codes` lists keypad codes as `digits:kind[:points][:team]`, comma-separated, where kind is `points`, `hint` or `unlock` (`4711:points:50,0815:hint,2222:unlock:red`). Type the digits, then `#`; `*` clears. Each code works once per game on each box. `code.used` tells the GM which code (its place in the list), what it gave, the team it counted for (the code's team, else the team holding the box) and the team holding the box (`holder`). A points code with no team and no holder is refused.

On a box without a controller (picked from the box's own preset list), Hold-All and Last Stand boxes only capture: their scoring and countdown live in `field.lua`.

**How late a score is:** points a box makes itself (Domination, King of the Hill, Money Factory) reach the controller, the console and the app with the box's periodic STATE, every 15 s, so they trail the box's own screen by up to about 15 s plus the relay; a capture is sent at once. Points a `field.lua` makes (Hold-All, Master and Satellites) are the controller's own and current (decision SL-1 to SL-5). A mode that scores by holding can say so in its manifest (`scoring`, "Projected score" below) and gets a projected total in between (SL-6, BSC-2).

## Master and Satellites (phase 4)

Design specification section 15; decisions P4R2, P4R3 and M1-1 to M1-5 in `docs/review/decisions-to-review.md`.

- **The boxes:** one box joined with the role `master`, any number with the role `satellite`. Both run the same `node.lua`: a team captures a box by holding its input for `capture_hold_ms`, as in Domination, and boxes do not score. Satellites report their captures with the standard `zone.captured` and `zone.neutralized` (no events of their own).
- **Scoring:** the controller's `field.lua` scores the master's holder every `tick_s` seconds (the first points one full tick after the capture): `points_per_tick` (default 2), plus `satellite_bonus_pct` % of it (default 50) for every satellite the same team holds, rounded down, because points are whole numbers (`score.add` takes integers). With the defaults that is 2, 3, 4 and 5 points a tick with 0 to 3 satellites. While the holder has fewer than `min_satellites` satellites (default 0) the master scores nothing. Nobody scores while nobody holds the master; a satellite alone never scores.
- **The master changes hands:** when the master leaves a team's hands (another team captures it, or the GM sets it to another team or to none), `field.lua` frees every satellite (`field.send(id, "set_owner", { team = "none" })`), each of them logs `zone.neutralized`, and the new holder starts without a bonus. The first capture of a free master frees nothing. A satellite that rebooted is freed at the next change of the master, as on the field. With more than one master box, only the first (the lowest node id) counts.
- **Screens:** `neutral` (nobody holds the box), `captured` (a satellite: the team and how long it has held it) and `master_status` (the master: the team, its satellites of all of them, its points per tick, red at 0, and how long it has held it), which the master shows when `field.lua` tells it (the mode command `status`, with the team's `total` score; sent when something on it changes, so every tick while the master scores). `final_score` is the Field Box's built-in screen, as for Hold-All.
- **Which box is which on the screen** (decision TFT-1): a script does not know its role, so `field.lua` tells every box what it is with the mode command `role` (`master` or `satellite`) at its first second, every 30 s again and after the box rebooted. A box that was told puts it in the header: `MESTRE` / `SATÉLITE` (pt; en `MASTER` / `SATELLITE`, de `MASTER` / `SATELLIT`, zh-TW `主站` / `衛星`) when free, `MESTRE OCUPADA` (a mestre is feminine) and `SATÉLITE OCUPADO` (masculine) when held; a box never told (no controller) keeps `ZONA` / `ZONA OCUPADA`. The Field Box's big screen counts up the held time (`ocupada há 1:23`; a phone says `desde …`), draws the hold bar of a team taking the box over, and on the master shows each team's total in the corner (decision TFT-2).
- **The GM** sees the master's holder and the satellites held in the console's field state (`master`, `held`), and every capture and freed satellite in the log.
- **The master's siren** (expansion port, increment 4): with `siren_all_s` (1-600 s; empty or 0, the default: off), when one team comes to hold every satellite, `field.lua` pulses the master box's `siren` output for that long (`field.send(master, "output", { capability = "siren", act = "pulse", ms = ... })`, CMD opcode 12 with `src: field`). It sounds again only after that team lost a satellite (or the master changed hands, which frees them). The box caps it at its siren's own longest time (30 s until the field's admin sets another); a master without a siren output ignores it. A send the controller holds back (one start to a box every 2 s) is tried again a second later.

On a box without a controller (picked from the box's own preset list), Master and Satellites boxes only capture. It is the tenth built-in preset, on the second page of the box's keypad picker (`0` turns the page, decision M2-1).

## Target Windows (phase 4)

Design specification section 15; decisions P4R4, P4R26 and M2-2 to M2-5 in `docs/review/decisions-to-review.md`.

- **The target:** a box with the target addon (a plate with a hit sensor and an LED ring), the role `target`, which requires the capabilities `hit` and `led`. It is armed (`cap("hit"):arm()`) when the game starts and disarmed when it ends; a hit reaches the script as `hit.hit` with `strength` 0-255.
- **Windows:** the target stays dark for `interval_s` seconds (default 20), then lights up (`cap("ring"):fill(team)`) in a random team's colour for `window_s` seconds (default 5). The team is one of `game.teams()`, picked with the game's seeded `rand()`, so a replay picks the same teams. The next window opens `interval_s` after the last one closed.
- **Hits:** a hit of at least `min_strength` (default 40) while the window is open scores `hit_points` (default 5) for the window's team, on the target, and logs `target.hit` with that team and `window_open: true`; the first such hit closes the window unless `multi_hit`, which lets every hit in the window score. A hit while the target is dark scores nothing and logs `target.hit` with `window_open: false`, so the GM sees it. Weaker hits are ignored. The GM's owner override (`cmd.set_owner`) means nothing to a target and is ignored.
- **Screens:** `standby` while the target is dark (the team of the last scoring hit, and how many there were), `window` while it is open (the team's colour and the seconds left); `final_score` is the Field Box's built-in screen.

The addon and its driver are hardware work (phase 4 HW2): until they exist this mode runs in the simulator (the tests' `input` step gives `hit.hit`) and through the core in the app's tests, and is not a Field Box built-in preset (decision P4R23).

## Hacking Terminal (phase 4)

Design specification section 15; decisions P4R1, P4R5, P4R23 and M4-1 to M4-9 in `docs/review/decisions-to-review.md`.

**On a Heltec V3 (Reduced tier, 64 KB):** the terminal composed with the Codes modifier uses about 57 KB of script memory, close to the limit; it runs, and the box logs a warning when it loads (decision M4-8). A V4 has room to spare.

- **The terminal:** a box or an Android prop with a keypad (the role `terminal` requires `keypad`; the team buttons, a team display, a screen and sound are optional). On an Android prop the on-screen keypad is shown from the start. It sets one puzzle, `puzzle`, of length `digits` (3-6, default 4):
  - `code` (the default): a code of `digits` different digits. Type a guess and `#` (`*` clears); the terminal shows how many digits are in the right place and how many are in the code but elsewhere, for the last three guesses.
  - `wires`: `digits` numbered wires to cut in the right order: press a wire's number.
  - `sequence`: any key shows a sequence of `digits` keys (1-9), one a second; then type it back (`*` shows it again).
  An unknown `puzzle` plays the code.
- **Wrong answers** (a wrong guess, a wrong wire, a wrong key) lock the terminal for `lockout_s` seconds (default 10; 0: no lock), with the seconds left on the screen; the wires are joined again and the sequence must be watched again, but the puzzle stays the same. Wrong answers are not events: the screen shows them.
- **Seeded:** every puzzle comes from the scripts' `rand()`, seeded from the game's key, the game's seed and the node's id (HMAC-SHA256, `protocol/vectors/rand.json`), so a replay by anyone who holds the key sets the same puzzles, every terminal has its own, and a player who reads the seed and the node ids from the API cannot work the codes out (they are public, the key is not). The controller gives every game a seed; a Field Box gives every game picked on the box a new one, and a stand-alone game (no key) is seeded from the seed and the node id alone.
- **The solving team** is the team that pressed its button last (`team_input.press`) since the last solve, or else the terminal's `team` parameter; with neither, nobody known solves it.
- **Solving** emits `hacking.solved` (47, critical) with `puzzle` (36), the code it reveals (`reveal_code`, as `code`, 10) and the team, scores `points` (default 10) for the team, and shows `ACESSO CONCEDIDO` / `ACCESS GRANTED` with the team and the code. Without `capture` the terminal then stays solved; with `capture` the terminal becomes the team's zone (`zone.captured`, the team display), and after 10 s of the solved screen it sets a new puzzle for the other teams, which its holder cannot solve (the screen says so). The GM's owner override applies with `capture` only, and the box's command "New puzzle" (`reset`) sets a new puzzle at once, unlocked and unsolved.
- **Screens** (`lang`: empty by default, the game's language; `pt`, `en`, `de` or `zh-tw` to choose one; the texts are in the templates; Chinese shows a guess as Taiwan's 1A2B game does): `hack_code`, `hack_wires`, `hack_sequence`, `hack_solved`; `final_score` at the end. The GM console's feed says who solved which puzzle and the code it revealed; the players' feed says only who hacked a terminal.

It is the eleventh built-in Field Box preset, the second entry of the picker's second page. On a box picked from its own preset list it needs no controller.

## VIP / Payload (phase 4)

Design specification section 15; decisions P4R1, P4R6, P4R25 and M5-3 to M5-7 in `docs/review/decisions-to-review.md`.

- **The escort:** the team `vip_team` (default red) takes its VIP, or a payload, to an extraction zone: a circle of `radius_m` (10-1,000 m, default 25) around `extraction`, the zone's centre as `latitude,longitude` in degrees (`38.722345,-9.139312`, as map apps copy it; spaces and a `+` are fine). A malformed `extraction` stops the game from starting, with the reason; without one there is no extraction and the checkpoints play alone.
- **The VIP** is a checked-in player whose role is `vip` and who shares their position from the app (phase 3's position reports). The controller hands each of their GPS reports to `field.lua` only, as the input `position.fix` (`player`, `team`, `role`, `lat`, `lon`, `acc`, `src`): it is never an event, never on the radio, MQTT or the stream, and never in `state.field` (decision P4R6). A fix of the escorting team's VIP inside the zone extracts them (`geo.in_zone`, an edge counts as in); a fix less precise than the zone's radius (`acc` above `radius_m`) does not count, and neither does anyone else's: a player, a squad leader, another team's VIP.
- **The payload** is an Android prop with GPS (the role `payload` requires `gps`). The app gives its script `gps.fix` (`lat`, `lon`, `acc`) every 2 s while the game runs, and one without `lat` and `lon` when the game starts, before the phone's first fix. The prop checks the zone itself and emits only `vip.extracted`: its position never leaves the phone. Its screen shows the metres left to the zone's edge (`geo.distance`, rounded up), a weak fix, or that it is extracted.
- **The extraction** happens once per game: `vip.extracted` (46, critical) with the team and, for the VIP, `player` (from the controller), or from the payload's node; `vip_points` (default 100) for the escorting team; with `end_on_extract` (the default) the game ends, won by that team. Leaving the zone and coming back changes nothing.
- **Checkpoints** (the role `checkpoint`, boxes or Android props) are captured by holding a team input for `capture_hold_ms`, as in Domination, and freed or given by the GM's owner override; they do not score on the box. Every second, `field.lua` counts who holds each checkpoint (the boxes' own reports): a team that has held one for `tick_s` seconds in a row (default 10) scores `checkpoint_points` (default 1; 0 for none), and counts again from zero.
- **One script, two roles:** a script does not know its role, so `node.lua` answers its own inputs: team inputs reach only checkpoints, `gps.fix` only a payload (decision M5-5).
- **Screens** (the texts are in the templates, in the box's language, data `lang`: `pt`, `de` or `zh-tw`, English otherwise, as the other modes' do; the `lang` parameter is no longer used and stays only so games saved with it still load, decision TFT-9): `checkpoint_free`, `checkpoint_held`, `payload`; `final_score` at the end. A checkpoint on the Field Box's big screen counts up how long its team has held it (`capturado há 1:23`; a phone says `desde …`) and draws the hold bar of a team taking it over; its OLED shows the team and `held for 1:23` as Domination's does (decision TFT-8); there are no corner totals, as a checkpoint's points are the controller's (decision TFT-2).

On a Field Box picked from its own preset list it is a checkpoint that only captures: the extraction and the checkpoints' points are `field.lua`'s. It is the twelfth built-in preset, the third entry of the picker's second page (decision M5-6).

## Custom scenarios and the objectives package (phase 4)

Decisions P4R7, P4R8, P4R24 and M6-1 to M6-9 in `docs/review/decisions-to-review.md`. A Field Box runs only the scripts built into its firmware and refuses a join for a mode it does not have (decision K10), so a scenario never brings scripts of its own to the boxes:

- **A scenario** is a package with `kind: scenario`: a `mode.yaml` (id, version, names, parameters, translations) and a `field.lua`, with no `node.lua`, no roles and no GM commands. It is uploaded to a controller (`POST /api/v1/modes`), never built in, and leads the game's id, followed by at least one role package: `org.club.foxhound+org.atalaia.objectives`, or with a main mode right after it, `org.club.foxhound+org.atalaia.respawn+org.atalaia.objectives`. No node runs it and no join names it: each box's join names what it runs (`org.atalaia.objectives`), without the scenario's parameters. Its `field.lua` runs first on the controller. The scenario compiler (plan phase 7, [controller/README.md](../controller/README.md#scenarios): `python3 -m atalaia_controller.scenarios compile scenario.yaml`) writes these packages from a YAML manifest; [`objectives/tests/fixtures/foxhound`](objectives/tests/fixtures/foxhound/) is the hand-written example that came first, and the compiler's version of it ([controller/tests/scenarios/foxhound.yaml](../controller/tests/scenarios/foxhound.yaml)) passes the same tests.
- **The objectives package** (`org.atalaia.objectives`, a role package, no parameters) is what the nodes run, a built-in preset on every Field Box. Its roles: `objective` (requires `team_input`; uses a keypad, NFC, a screen, sound and a team display when there are some) and `bomb_site` (requires `team_input`). A node does nothing until the scenario's `field.lua` tells it what it is for with the mode command `setup` (`field.send(node, "mode", { name = "setup", kind = "capture", ... })`, at most 127 bytes of JSON):

  | `kind` | The node | Reports |
  | --- | --- | --- |
  | `capture` | A team holds its input for `hold_ms` (3000) to take it; `team`: only that team may | `zone.captured`; the GM's owner override gives `zone.captured` / `zone.neutralized` |
  | `code` | Type `code` and `#` (`*` clears); a wrong code is only on the screen | `code.used` with the team (`team`, else the last team to press its input), never the code |
  | `tags` | Players scan their own tags, each once, until a team has `count`; with `any: true`, any card counts (intel cards found on the field), for `team` or the last team to press its input | `tag.scanned` (`tag`: the card's uid, `owner`: the player, `team`) for each tag counted |
  | `bomb` | `team` (the attackers, else anyone) holds `hold_ms` to arm, any other team holds `defuse_ms` to defuse; the fuse is `fuse_s` (60) | `bomb.armed`, `bomb.defused`, `bomb.exploded` |
  | `off` / `done` / `failed` | Shows an inactive objective, or one completed (by `team`) or failed | nothing |

  `label` is the objective's name on the screen and `lang` (`pt`, the default, `en`, `de` or `zh-tw`; PKB-9) the screen's language (a scenario's `label` is the objective's name in `lang`: `i18n.<lang>.name` when the manifest has it, else the English one, SCL-1; a scenario in `pt` sends no `lang`, so a German or Chinese box shows its own language: the templates have `de` and `zh-tw` too, decision P5H-12); after a reboot the scenario also sends `holder` (capture), `have` (tags) or `armed` and `left` (a bomb goes on with the fuse it had left); a node that took a `setup` says so with the event `node.setup_applied` (`kind`; id 56, RFC 0001 Amendment 16), and a scenario that does not hear it sends the same setup again after 8, 16, 32, 64 and 128 s (five times at most; PKB-3). The node never scores and never decides: the scenario's `field.lua` counts, completes or fails each objective, scores (`score.add`), reveals the next ones, and logs the scenario events: `scenario.started` (45, `scenario`), `scenario.objective.revealed` (44), `scenario.objective.completed` (42) and `scenario.objective.failed` (43, with `reason`), with `objective` (key 34, an objective id, never a text) and the team. Which objective an event is about reaches staff, and the players it is for by its visibility in the scenario's `mode.yaml` (the controller's stream and REST; MQTT never: decisions M6-5, P4R24, M8-4).
- **When an objective is known** (RVL-1; core/scenario/README.md): an objective with `visibility: hidden` is known only when it opens or is revealed; one that depends on others and says nothing about its visibility follows the *game's* reveal setting: in a game with squads only the active ones are known (the next appears when the one before it is completed), else they all show from the start, unless the GM chose otherwise when creating the game (`objective_reveal`: `all` or `active`; the scenario's top-level `reveal` is its own default). The runtime reads the game's value from the parameter `scenario_reveal`. An objective's own `visibility` always wins.
- **Nodes and names:** the scenario finds its nodes by the names they have in the game (`field.nodes()`): the test's `nodes:` names in the simulator, on the controller the name the GM gave the box in the console's Join tab (one of a compiled scenario's `nodes`; decision M8-6), else the box's own name (its HELLO). It sets up a node at the start, every second for one that has not been set up yet (a box that joins late), and again after `node.rebooted`, as the Medic Kit's `heals`. A script does not know its role (decision M5-5): the setup's `kind` says what a node does, so no `node.role()` is needed (decision M6-6).
- **Secrets:** a code objective's digits travel only in the `setup` command to its node (CMDs are not on the stream); nothing secret goes into `state.field`, which players can read.
- **Screens** (texts in the templates, the language from the setup): `obj_status` (waiting, inactive, completed, failed), `obj_capture`, `obj_code`, `obj_tags`, `obj_bomb`; `final_score` at the end.

On a Field Box picked from its own preset list (the thirteenth built-in preset, the fourth entry of the picker's second page) a box of it waits for a scenario.

## Phase 3 modes (player tags)

These modes identify players by their **player tag**: an NFC tag signed with the game key ([protocol/nfc-tag.md](../protocol/nfc-tag.md)). The box checks the tag before the script sees it and gives the script `nfc.tag` with `valid`, and `player` and `team` (or the `reason` it was refused). In a game a box picked from its own preset list there is no game key, so tags are refused there (`no_game`); these modes are for games run by a field controller. Each box counts on its own: no state is shared between boxes.

- **Kill Confirmed** (`org.atalaia.kill_confirmed`): players drop their tag when hit. A team presses its button at the station and scans the tags it collected within `turn_in_s` seconds (each tag that counts keeps the station open). An enemy's tag confirms the kill: `kill.confirmed`, `confirm_points` for the team and `penalty_points` off the tag's team (`score.delta`). A teammate's tag denies it: `kill.denied`, no points. The same player's tag counts again only after `retag_after_s` seconds. The box reports the points each team lost as well as the points it gained (STATE key 9, RFC 0001 Amendment 18, decision BSC-1), so the controller's totals subtract the penalty; the console also lists the `score.delta` event.
- **Respawn and Lives** (`org.atalaia.respawn`): a respawn point counts lives, per team (default) or per player (`per_player`). A player scans their tag to come back in (`player.respawn` with `lives_left`) and waits `respawn_cooldown_s` before the next respawn. Without tags, a team's button press is a respawn for that team (with a 2 s guard against double presses). A team with no lives left is refused and reported once: `team.eliminated`.
- **Player Check-in** (`org.atalaia.player_checkin`): players check in at a checkpoint with their tag (`player.checkin`); the screen shows the count per team, and the team gets `points` per check-in. A player counts once per game, or again after `repeat_after_s` seconds; a scan before that is a duplicate and is refused.

Money Factory (also phase 3, below) is the one tag mode whose boxes share state, through the controller.

## Money Factory (Fábrica de Dinheiro)

Design specification section 15 and ADR-P3-8 (its events); deferred by decision A1 because "collect, then deposit elsewhere" needs state shared between boxes, and built on 2026-10-23 with that state in the controller's `field.lua` (decisions MF-A1 to MF-A12 in `docs/review/decisions-to-review.md`). Its boxes identify players by their player tag, so, like the other tag modes, it is for games run by a field controller.

- **Factories** (the role `factory`, requires `nfc` and `team_input`): a team captures a factory by holding its input for `capture_hold_ms` (3000), as in Domination, and the GM's owner override gives or frees it (`zone.captured`, `zone.neutralized`). While a team holds it, it makes `production` money (1) every `tick_s` seconds (10), up to `capacity` (50); taken over, it keeps its money for the new holder. A player of the holding team scans their tag to **collect**: they take all it holds, up to what they may still carry (`carry_max`, 20; 0: no limit), and the factory emits `money.collected` (33: `player`, `amount`, the team). Collecting scores nothing. With `capture` off, every factory always makes money and anyone collects (team buttons and the override then do nothing).
- **Banks** (the role `bank`, requires `nfc`): a player scans their tag to **bank** all they carry: `money.deposited` (34: `player`, `amount`, the team) and as many points for the player's team, scored on the bank box (box STATE carries them to the controller, decision E6). Any team banks at any bank.
- **What a player carries** lives in the controller's `field.lua`: `money.collected` adds to a player's wallet, `money.deposited` takes the amount off (never below 0), and after each change it tells every bank, and every factory when `carry_max` is set, the player's money with the mode command `wallet` (`player`, `amount`, `n`). `n` grows with each change of that wallet, so a box ignores an older or repeated word; a box's own collection or deposit counts at once until the next word. A box out of the controller's reach goes on with what it knows: its events arrive later and the wallet follows them, so a player could bank the same money at two banks while one of them is out of reach (decision MF-A5).
- **One script, two roles:** a script does not know its role (decision M5-5), so a node is a factory until `field.lua` tells it it is a bank (the mode command `bank`): at the start, within a second for a bank that joins late, every 30 s again, and after it rebooted (with every non-zero wallet).
- **With the Medic Kit** in the same game (`org.atalaia.money_factory+org.atalaia.medic`), a player healed at a kit loses what they carry (`drop_on_heal`, on by default): being healed means they were hit.
- **The target:** with `target` above 0, the first team whose banked money reaches it, at every bank together, wins the game (`game.win` from `field.lua`). The console's field state shows `banked` (each team's money banked).
- **Screens** (texts in the templates, in the box's language: `pt`, `de` or `zh-tw`, English otherwise): a factory shows `neutral` (nobody holds it; while a team holds its input, `taker` and a filling bar) and `captured` (the team, since when, the money in it), or `factory` without capture; a bank `bank` (the money banked there, per team). After a scan, for 4 s: `collected`, `deposited` or `refused` with the `reason`: `forged`, `game`, `not_tag`, `no_game`, `no_team`, `neutral` (capture it first), `not_yours` (another team holds it), `empty`, `full` (carrying the most), `nothing` (nothing to bank). `final_score` at the end is the Field Box's built-in screen. The names `neutral` and `captured` give the box's OLED its zone words.

On a box without a controller (picked from the box's own preset list, the fourteenth built-in preset, the fifth entry of the picker's second page) a box is a factory that captures and makes money, but every tag is refused (`no_game`).

## The Medic Kit (Ligaduras)

Requested by the maintainer (decisions MK1-MK8 and MK9 on in `docs/review/decisions-to-review.md`). A **role package** (`org.atalaia.medic`, below): its `medic` boxes or phones stand next to any main mode, and a node given that role runs only the kit.

- **A heal:** a hit player scans their player tag (required: decision MK1), then holds a button for `heal_hold_s` seconds (default 10), as when arming the Bomb. Any team button counts: the tag says who the player is. Letting go early cancels: the player scans again. The screen fills up while the button is held, then shows the player back in the game and the heals left.
- **Limits:** the kit holds `charges` heals (default 5) and shows how many are left; at 0 it is empty (`medic.empty`) and refuses everyone until the GM refills it from the console (the *Boxes* tab's command, `refill`). A player gets at most `max_heals_per_player` heals in the game (default 2; 0 for no limit), at every kit, and waits `cooldown_s` between two (default 0). With `team` the kit serves that team only; empty, every team.
- **Refusals say why on the screen:** a forged tag, a tag from another game, a card that is not a player tag, a team the game lacks, a player of a team the kit does not serve, a player at the limit, still in the cooldown (with the seconds left), a hold without a scan, letting go early. Nothing is sent to the controller for a refusal.
- **Across kits:** each heal is `medic.heal` (`team`, `player`, `remaining`, `player_heals_used`). The kit's `field.lua` on the controller counts every player's heals for the whole game and tells the other kits (the mode command `heals`, below), so a limit of 2 holds across kits. A kit out of the controller's reach goes on with what it knows (its own heals, and what it was told): a player may get one heal too many there, and when the kit's events arrive the controller's count is the larger of the two. A kit that rebooted is told every count again. The kit's own charges start again after a reboot in a field game; a kit playing a game picked on the box itself keeps them (they are in `state.node`, see [After a power loss](#after-a-power-loss)).
- **Language:** `lang` (empty by default: the game's language; or `pt`, `en`, `de` or `zh-tw`) picks the kit's screens; the texts are in the templates and the refusals in the script. The Field Box's fonts have the letters of Portuguese and German and the Chinese letters of these texts (the refusals included, `tools/gen_box_fonts.py`).
- **Screens:** `medic_idle` ("Lê a tua etiqueta", "Restam N ligaduras"), `medic_hold` ("Mantém premido para tratar", a filling bar, the seconds left), `medic_healed`, `medic_refused` (the reason), `medic_empty`.

## Main modes, modifiers, role packages and scenarios

`kind: modifier` marks a package that runs alongside a main mode on the same node. `kind: role` marks a **role package**: it brings roles of its own to any game, and a node given one of them runs that package alone (a medic kit next to Domination's zone boxes runs no capture rules). A game and a preset name a main mode and its other parts with one id joined by `+`, main mode first:

```
org.atalaia.domination+org.atalaia.codes+org.atalaia.medic
```

The scripts are composed into one Lua chunk, the main mode's first, each in its own block, so their locals stay apart and their handlers for the same event run in that order:

```
do
<main node.lua>
end
do
<modifier node.lua>
end
```

The simulator (`atalaia_sim.mode.compose`), the field controller and the Field Box (`firmware/esp32/main/box_game.c`, from its stored presets) build the same chunk; `field.lua` scripts compose the same way. The parameters of the parts are merged into one schema, so their names must differ; the whole id is at most 63 bytes. A modifier on its own is a valid game too: Codes alone makes the box a code terminal.

Role packages are composed by role, not into the chunk:

- The game's roles are the main mode's and the role packages' (names must differ; a modifier adds none). The game form of the GM console lists role packages apart from the modifiers.
- A node with a main mode's role runs the main mode and the modifiers, as above. A node with a role package's role runs that package's `node.lua` alone, with that package's parameters only.
- The controller makes each box's join with **what that box runs**: a kit's join payload names `org.atalaia.medic` and carries the kit's parameters, a zone box's names `org.atalaia.domination+org.atalaia.codes` and the zone's parameters ([protocol/join.md](../protocol/join.md)). So the Field Box and the Android prop compose exactly as before and need not know the kinds; a standby controller's join names the whole game.
- `field.lua` scripts of every part run together on the controller, in the id's order, and see every node's events.
- A role package on its own is a valid game (a field of medic kits only); it cannot lead other parts.
- A scenario (`kind: scenario`) leads the id, followed by an optional main mode (with its modifiers) and at least one role package; it adds its `field.lua` (run first) and its parameters (only its `field.lua` reads them: no join carries them), never a role. A modifier needs a main mode, so a scenario's game without one takes none. The rules are written down as shared vectors in [`protocol/vectors/composition.yaml`](../protocol/vectors/composition.yaml), which the simulator and the app's Dart test runner both pass.

**The roles a game needs before it starts** (the controller's start guard, decisions RJ-1 and RJ-3): every role of the game's main mode and of its role packages, since each role `requires:` capabilities and is part of what the mode is (a Master and Satellites game needs a `master` and a `satellite`, Domination with the Medic Kit a `zone` and a `medic`). Until each has a joined node (a box, or an Android prop linked over Wi-Fi), the console offers only *Start anyway*, after a confirmation. A role a game can do without says so in its manifest with `needed: false` (`roles: { bomb_site: { requires: [team_input], needed: false } }`); no built-in mode does. A scenario's game needs the roles of the boxes its manifest names (`nodes`). Integer parameters named `min_<role>s` (Hold-All's and Last Stand's `min_zones`, Master and Satellites' `min_satellites`) and `last_<role>s` (Last Stand's `last_zones`) are checked against the joined nodes too, but only as warnings.

Scripts on one box that read keypad codes share them through the global table `keypad_codes`: each adds a function that says whether a code is its own, so a code meant for one script is not reported as wrong by the other (Bomb's team codes and Codes do this).

While its prompt is up, Codes keeps the screen: it wraps `ui.screen`, holds the main mode's screens and shows the newest one when the prompt closes.

### Mode commands

A manifest may declare commands that the GM console offers for nodes of some roles:

```yaml
commands:
  refill: { roles: [medic], label: "Refill the kit" }
i18n:
  pt:
    commands:
      refill: Repor as ligaduras
```

The console shows a button per command on each box of those roles (the *Boxes* tab); the controller sends it as a **mode command**, CMD opcode 8 with the command's name in its params (`{"name": "refill"}`, RFC 0001 Amendment 5), and refuses names the game does not declare, or a box of another role. A `field.lua` sends mode commands of its own with `field.send(node, "mode", { name = "heals", ... })` (names: 1-24 of `a-z`, `0-9` and `_`, starting with a letter; they need no declaration). Either way the node's script gets `cmd.mode` with the params, the name included, and checks `e.name`.

### Projected score (`scoring`, optional)

A box's points reach the controller with its STATE every 15 s, so the totals the controller, the console and the app show trail a box that scores on its own tick by up to a STATE. A mode that scores **by holding** can say how, and the controller then shows a projected total between two STATEs (decisions SL-6 and BSC-2; the mode opts in, nothing changes for one that does not):

```yaml
scoring:
  hold: { every: tick_s, points: points_per_tick }
```

- **The contract:** the box gives `points` to the team that owns it every `every` seconds of game time, counted from the game's start (the box's `every(tick_s, ...)` starts at `game.start` and its game time stops while paused). Each value is a whole number from 1 or the name of one of the mode's `int` parameters whose `min` is 1 or more (the game's own value is used). Only a mode (`kind: mode`) may have it; a game made of a main mode with modifiers, role packages or a scenario has none, whatever its parts say. Built in: Domination.
- **What the controller does:** for each box that reported a STATE, is online and running, and whose last STATE named an owner, it adds `points` for each boundary k x `every` crossed between the box's own report time (`game_time_ms` of its STATE) and the controller's game time. Nothing is projected while the game is paused or over, for an offline box, for a box nobody holds, or for a game without the block. **A capture is followed** (decision BSC-4): a `zone.captured` event from a box that has reported (its `team`) moves the projection to the new owner **from the event's own game time `t`** (the box's clock, like its STATE's): the old owner keeps the ticks up to `t`, the new owner gets those after it, until the box's next STATE. A `zone.neutralized` stops the projection for that box the same way. An event that is not newer than the box's last STATE is already in it and is ignored, one dated after the controller's own game time counts from the controller's now, and `previous_team` is not used (the old owner is whoever the last STATE or the event before it said). So a capture whose following STATE is lost does not keep scoring for the old owner.
- **Display only:** the stored totals, `score.delta`, MQTT's `.../score`, the sync to a site server and the final result come from the boxes' reports as before. Every STATE replaces the projection of its box (and what its events said), so it never accumulates; the drift is at most the ticks a lost event or a box's own tick jitter hides. `GET /api/v1/games/{id}/score` and the stream's `score` message carry it as `projected` (per team; a stream message sent only because the projection moved also has `tick: true` and is not sent to MQTT); the console writes it as an estimate. `GET /api/v1/controller` has `projection` (`every_ms`, `points`, and the drift against each box's next STATE: `samples`, `off`, `max_abs`, `sum_abs`, `last`), measured the way `docs/runbooks/projected-score-bench.md` says.
- **Not for:** modes whose points depend on something other than holding (Money Factory's deposits, a hit, a code) leave the block out and keep the 15 s; the simulator's mode editor does not write it yet (add it to `mode.yaml` by hand).

## Translations

`mode.yaml` may carry translated display strings. English is the manifest's own text; other languages go under `i18n` (European Portuguese, German and Traditional Chinese as written in Taiwan, `zh-tw`, for every built-in mode; the last two drafted by an AI model and not yet reviewed, [docs/translations/status.yaml](../docs/translations/status.yaml)), and the GM console and the app show them in their language, English for a language a manifest lacks. Any language code may be a key; every language lists the same keys (the registry's lint, item 11), and `tools/i18n_check.py` checks the built-in ones against English:

```yaml
i18n:
  pt:
    name: Domínio Total
    description: ...
    params:
      tick_s: Segundos por ponto enquanto uma equipa tem todas as caixas
```

String parameters may set `max` (bytes). A game's parameters travel to the boxes in the join payload, whose parameter JSON is at most 200 bytes.

## Standard parameters

A parameter name can have a meaning the platform gives it. A mode or role package that declares such a name declares it as the platform reads it (the loaders and the mode editor refuse another type or range). None is required, and no built-in mode sets a default for any.

| Name | Type | What it is for |
| --- | --- | --- |
| `bleed_out_s` | `int`, `min` and `max` within 0-1800 | The seconds a hit player may wait for a medic before they are out (decision PRF-12). The player's app counts it down on the deploy screen after a hit. Where a mode has its own times, they come first (Respawn and Lives: `respawn_cooldown_s`; Medic Kit: `heal_hold_s`, `cooldown_s`, `max_heals_per_player`); then `bleed_out_s` of the game's parameters; then the field's default (`[checkin] bleed_out_s`, told to the app as `house_rules`); then the player's own setting. Advice only: nothing in a game reads it, and no radio frame carries it. |

```yaml
params:
  bleed_out_s: { type: int, min: 30, max: 900, default: 300, label: "Seconds a hit player may wait for a medic" }
```

Declare it with `optional: true` and no default when the mode only wants the setting to be there for a GM who chooses it. It reaches the app with the game's other public parameters (the controller's stream and game views), unless the mode marks it `gm_only`.

## Inputs from the hardware

Modes react to semantic capabilities, so the same script works on a box with team buttons, a keypad or a touchscreen. The platform shell turns hardware into these events:

| Event | Data | When |
| --- | --- | --- |
| `team_input.press` | `team`, optional `squad` | A team presses its input (on the Field Box, when a team button goes down) |
| `team_input.hold` | `team`, `ms`, optional `squad` | Every 250 ms while a team holds its input; `ms` is the time held so far |
| `team_input.release` | `team`, `ms`, optional `squad` | The team lets go |
| `keypad.key` | `key` (`0`-`9`, `*`, `#`) | A keypad key is pressed |
| `hit.hit` | `strength` (0-255) | A hit sensor (the target addon's plate) is hit while armed (`cap("hit"):arm()`; draft RFC 0000 Amendment 1) |
| `nfc.tag` | `uid`, `valid`, then `player` and `team` (valid) or `reason` | A tag is read, checked against the game's key first ([nfc-tag.md](../protocol/nfc-tag.md)): `reason` is `unsigned`, `no_game`, `format`, `version`, `game`, `mac` or `team` |
| `cmd.set_owner` | `team` (or `none`) | The GM's owner override from the console (decision E7); handled by Domination, Hold-All, Last Stand, Progressive Domination (the active box only), Master and Satellites, Hacking Terminal, Objectives (captures), VIP / Payload (checkpoints) and Money Factory; Target Windows ignores it, and Bomb does not handle it (the bomb has no owner, so the override has no clear meaning there) |
| `cmd.mode` | `name`, then the command's own params | A mode command from the GM (a manifest's `commands`) or the field script (CMD opcode 8); the Medic Kit's `refill` and `heals` |
| `gm.message` | `text` | A message from the GM |
| `gps.fix` | `lat`, `lon`, `acc` (metres), or nothing before the first fix | A prop's own GPS (an Android prop whose role uses `gps`, every 2 s while the game runs); it stays on the phone (decision P4R6) |
| `position.fix` | `player`, `team`, `role`, `lat`, `lon`, `acc`, `src` | `field.lua` only: a VIP's position report through the controller (decision P4R6); never an event |

## Positions and zones

`geo.distance(lat1, lon1, lat2, lon2)` gives the distance in metres between two points (haversine on a sphere of 6,371 km: within 0.5 % of the ellipsoid, far closer than a phone's GPS at game distances), and `geo.in_zone(lat, lon, zone)` says whether a point is in a zone, for node and field scripts alike (ADR-P4-9):

```lua
local extraction = { type = "circle", lat = 38.7223, lon = -9.1393, radius_m = 15 }
local compound = { type = "polygon", points = { {38.7220, -9.1400}, {38.7220, -9.1390},
                                                {38.7226, -9.1390}, {38.7226, -9.1400} } }
if geo.in_zone(lat, lon, extraction) then ... end
```

- Coordinates are WGS 84 degrees, latitude from -90 to 90 and longitude from -180 to 180; anything else (a string, NaN, a missing value) is a script error (`script.error`), as is a zone without a known `type`, a negative `radius_m` or a polygon with fewer than 3 or more than 32 points.
- A point on a circle's edge, on a polygon's edge or on a vertex is inside (decision M3-2). Polygons are tested in plain latitude and longitude, so keep them simple (not self-intersecting) and off the 180th meridian; circles work anywhere.
- The results are the same to the last bit on the Field Box, the controller and a phone, so a game replays the same everywhere (decision M3-1). Lua's own `math.sin` and friends come from each platform's C library and may differ in the last bit: use `geo` for positions.
- Where positions come from: a VIP's phone through the controller (`position.fix`, for `field.lua` only) and a payload prop's own GPS (`gps.fix`), as VIP / Payload uses them; positions are never events (P4R6): the simulator reports an event whose data has a key such as `lat`, `lon`, `position` or `gps` as a problem, so a test fails.

## After a power loss

A Field Box playing a game picked on the box itself (no controller) saves the game every second and, when the power comes back, carries on (decision HB-7):

- **What comes back:** the game's time and timer, the scores, the seed of `rand()` (a Hacking Terminal keeps its puzzle), and the script's `state.node` table. The script loads again and its `state.node { defaults }` keeps the restored values, filling only the keys that are missing. Keep only plain values in `state.node` (numbers, text, booleans, tables of them: it travels as JSON, at most 1 KB); a state that cannot is not kept, and the mode starts from its defaults.
- **Timers:** the time the box was off is not replayed, so nothing is counted twice. Timers made at load keep their rhythm (`every`) or, if they fell due meanwhile, fire once (`after`). A timer the script made in a handler (Bomb's fuse) is gone: make it again from the state in a `node.rebooted` handler, which runs after the load and `game.start`. Bomb's handler gives an armed bomb the fuse it had left, or explodes it when that ran out.
- **Locals** (not in `state.node`) start again, as do the screens: draw the current phase again in `node.rebooted`.

In a field game the script starts again with no state, as the simulator's `reboot` step does, and the controller's `field.lua` sets the node up again after `node.rebooted` (the counts, a scenario's setup).

## Outputs (expansion port)

Draft RFC "The expansion port" ([docs/rfcs/0000-expansion-port.md](../docs/rfcs/0000-expansion-port.md)), increment 4. A box can switch a siren, a strobe, a light or a smoke machine's remote through a simple output (an RC relay switch on one GPIO) or, later, an output module. Each output has a **function**, the name a mode calls it by: `siren`, `strobe`, `smoke`, `light`, `horn` or `out.1` to `out.9` (a second one with the same function is `siren.2`). Outputs are **off on a box until the field's admin enables them at the box**, with the admin PIN, and gives each its function and longest time ([Field Box manual](../docs/manuals/en/field-box.md#outputs-a-siren-a-strobe-a-smoke-machine)).

- **A role says it uses outputs** in `requires:` (`output`: the role cannot play without one; the start check then refuses a box without one unless the GM starts anyway) or `optional:` (it plays without; a box without one is a note), and names the functions it switches in `outputs:`, 1-8 different ones: `bomb: { requires: [team_input], optional: [keypad, audio, led, display, output], outputs: [smoke, siren] }`. The simulator's, the Pi's and the phone's validators refuse an `outputs:` with an unknown function, one twice, or without `output` in `requires:` or `optional:`. The GM console's game form says which outputs a mode would switch ("Bomb / Rush would switch these outputs on a box that has them: smoke, siren"), and the start check notes a joined box that has outputs but none of those (`outputs`).
- **A node script** switches its own box's outputs: `cap("siren"):pulse(ms)`, `:on()` or `:on(max_ms)`, `:off()`, `:pattern(on_ms, off_ms, ms)`. **A field script** switches a box's with `field.send(node, "output", { capability = "siren", act = "pulse", ms = 10000 })` (CMD opcode 12; `act` is `on`, `off`, `pulse` or `pattern`; `ms` 1-600000 for all but `off`; `capability = "*"` with `off` for all). The controller sends a box at most one start every 2 s (`field.send` then gives `false`); an off always goes.
- **The box's rules**, whoever asks: an output switches on only while the game runs; every output goes off when the game starts, is paused (and stays off when it goes on), ends or its script is halted, and when the box boots; for 10 s after the end a `game.end` handler may still pulse one (an end-of-game horn), never past those 10 s; a call never runs longer than the output's longest time; a simple output shows a change for at least 500 ms, and a pattern's on and off times are 0.5-10 s. A call to an output the box does not have does nothing, so **a mode must play the same without any output**. Each start, and each off before its time, is an `output.switched` event (`capability`, `ms`, `source`: `script`, `field`, `gm` or `box_admin`).
- **In the tests** a box has the outputs its role lists in `outputs:` (each with the default longest time, 30 s), unless the test says which: `outputs: { bomb: [smoke] }`, `outputs: { master: { siren: 20 } }` (function: longest time in seconds) or `outputs: { bomb: [] }` (none). The simulator models the box's rules above (not its 2 starts a second per script, nor the 500 ms between an off and the next on), logs `output.switched` as the box's event, and its web view draws each box's outputs, on (with the seconds left) or off. Built in: Bomb (`smoke_s`, `siren_s`) and Master and Satellites (`siren_all_s`).

## Tests

Every mode ships tests in `tests/*.yaml`, and CI runs them in the [simulator](../simulator/) on every change. A test sets up a game and runs its steps in order:

```yaml
name: Attackers arm the bomb and it explodes when the fuse runs out
params: { fuse_s: 60 }        # optional: overrides of the mode.yaml defaults
teams: [red, blue]            # optional: this is the default
nodes: { bomb: bomb }         # optional: node name -> role; default is one node per the first role
seed: 1                       # optional: seeds rand()
outputs: { bomb: [smoke] }    # optional: a box's outputs; default: those its role lists in outputs:
steps:
  - hold: { team: red, s: 5 }
  - expect: { type: bomb.armed, team: red, at: 5 }
  - wait: 59
  - expect_no: bomb.exploded
  - wait: 1
  - expect: { type: bomb.exploded, at: 65 }
```

The game starts automatically at time 0 (`autostart: false` turns that off). Only `wait` and `hold` move time forward. A modifier's test may name a main mode to run with (`main: domination`, a sibling folder), a main mode's test its modifiers (`modifiers: [codes]`), and a role package's test a scenario package that leads the game (`scenario: fixtures/foxhound`, a folder relative to the test file).

When the mode has a `field.lua`, it runs as the controller runs it: it receives every node's events (with `node` and `team` in the data), `field.owner()` is the team of each node's last `zone.captured` (as box STATE reports it), `field.send(node, "set_owner", "message" or "mode", params)` reaches the node as `cmd.set_owner`, `gm.message` or `cmd.mode` (and `"output"` switches the box's outputs, as CMD 12 does; see "Outputs"), its own events are logged from node `controller`, its points count in the field total, and a `game.win()` or `game.finish()` ends the game on every node. Time then moves in steps of 100 ms.

**`game.win()` and `game.finish()` in a field game.** The core turns both into a `game.end` event (`{reason, winner}`); what happens next depends on where the script runs. In a `field.lua`, the controller ends the game on the next tick with that reason and winner. In a `node.lua`, a mode **with** a `field.lua` only emits the event: the controller logs it and hands it to the `field.lua` like any other box event, and the script decides (a box's `game.end` does not end the game by itself). In a mode **without** a `field.lua` (Sabotage's time limit, for example) the controller ends the game on the **first** `game.end` from a box assigned in that game: the winner is the event's `winner` when it is one of the game's teams, else the game is a draw (the points of the field do not decide); the reason is the event's. Later `game.end` events from boxes are only logged. The controller's own `game.end` carries who ended it (`by_node`, `by_name`) and the console's log says *ended by box ...*. A `game.end` from a box that is not assigned to the game, or that arrives while the game is paused (the GM stopped it, and the box's script clock is stopped too), does not end the game: it stays in the log, and the GM can end the game by hand. The simulator does the same, so a mode's `tests/*.yaml` sees the game end at the box's `game.end`.

| Step | Example | What it does |
| --- | --- | --- |
| `wait` | `wait: 30` | Lets 30 seconds of game time pass |
| `hold` | `hold: { team: red, s: 5 }` | A team holds the input for 5 s and lets go; time passes |
| `press` | `press: { team: blue }` | A team presses the input |
| `keys` | `keys: "4711#"` or `keys: { node: a, keys: "12#" }` | Keypad presses, one `keypad.key` per character |
| `scan` | `scan: { player: b1, team: blue }` | A player tag read: signed with the test game's key and checked by the core as on a box. `forged: true` signs it with another key, `game: 7` writes it for another game, `scan: { uid: "04deadbeef" }` is a card without a player tag |
| `input` | `input: { type: nfc.tag, data: { uid: "04a1" } }` | Any event to a node |
| `position` | `position: { player: p-vip, team: red, role: vip, lat: 38.7224, lon: -9.1393, acc: 5 }` | A player's position report for `field.lua` (`position.fix`), as the controller hands a VIP's over; `src` defaults to `gps` |
| `gps` | `gps: { node: cargo, lat: 38.7224, lon: -9.1393, acc: 8 }` | A fix from a prop's own GPS (`gps.fix`); `gps: { node: cargo }` is the one before the first fix |
| `reboot` | `reboot: site` | A node loses power and comes back in the running game, as a Field Box does: its script starts again with no state (`game.start`, the game's time, `node.rebooted`), and it reports `node.rebooted` (reason `power`) to `field.lua` |
| `start`, `end`, `pause`, `resume` | `end: time` | Game events from the controller to every node |
| `expect` | `expect: { type: zone.captured, team: red, at: 3, data: { previous_team: blue } }` | The next matching event exists; later `expect`s search after it |
| `expect_no` | `expect_no: bomb.exploded` | No matching event since the last `expect` |
| `expect_score` | `expect_score: { team: red, points: 6 }` | Field total, or one node's with `node:` (`node: controller` for the field script's) |
| `expect_screen` | `expect_screen: { template: countdown, data: { left: 1 } }` | The last screen a node showed; `data` lists the keys to check, and a key given as `null` must be absent (Lua leaves out `nil` values) |
| `expect_status` | `expect_status: ended` | `running`, `ended` or `halted` |
| `expect_output` | `expect_output: { node: master, capability: siren, active: true, left_s: 10, source: field }` | A box's output (its function) on (`active: true`) or off now; `left_s` (the seconds it stays on) and `source` (`script`, `field`, `gm`) are optional. The key is `active`, not `on`, which YAML reads as `true` |

Steps that target a node take `node:`, which can be left out when the game has one node. In `expect`, a plain string matches the event type only; `data` matches a subset of the event's data; `node: controller` matches the controller's events (game lifecycle and the field script's). Events at the same game time keep the order in which they happened.

## Screens

`ui.screen(name, data)` shows one of the mode's screens. A mode ships its screens as YAML templates in `assets/screens/<name>.yaml` (ADR-P3-4); the Field Box draws them with LVGL and the Android app draws the same files with Flutter (`app/lib/ui/template/`, the same parser and expressions ported to Dart and checked against the core's). A name without a template falls back to the Field Box's built-in screens (`code_entry`, used by Codes and Bomb's team codes, and the older C versions of the screens below), so Hold-All, Last Stand and Codes keep their C screens for now; the app has `code_entry` and `final_score` as templates of its own (`app/lib/prop/shell_screens.dart`).

```yaml
template: countdown              # the file's name
style: { background: panel }     # optional: the screen's background
layout:
  - type: row
    style: { width: fill, height: 44, background: danger }
    children:
      - type: label
        text: ARMED
        style: { font_size: 20, width: fill, align: center }
  - type: label
    text: "{left|clock}"
    style: { font_size: 48, color: "{left <= 10 && 'danger' || 'white'}" }
  - type: progress_bar
    value: "{left / params.fuse_s}"
    style: { width: 240, height: 10, color: team }
```

| Widget | Property | |
| --- | --- | --- |
| `label` | `text` | text with `{expressions}` |
| `progress_bar` | `value` | 0-1, a number or `{expression}` |
| `icon` | `icon` | `ok`, `close`, `warning`, `pause`, `play`, `stop`, `bell`, `home`, `refresh`, `gps`, `wifi`, `battery`, `power`, `bluetooth`, `settings`, `eye`, `plus`, `minus`, `left`, `right`, `up`, `down`, `audio`, `mute`, `bars`, `loop`, `charge` |
| `qr_code` | `data` | text with `{expressions}` (drawn as text on the Field Box until a template needs it: the QR library is left out of the image) |
| `spacer` | `height` | pixels or `fill` |
| `row`, `column` | `children` | widgets, side by side or stacked, centred |

Every widget takes `id` and `style`: `font_size` (the Field Box has 14, 20, 28 and 48 and picks the nearest), `align` (`left`, `center`, `right`), `color` and `background`, `padding` (a number or `{ top, right, bottom, left }`), `width` and `height` (pixels or `fill`, the room left in the parent), and `visible` (`false` or `{expression}`). The screen's widgets stack in a centred column, 320x240 on the Field Box.

A colour is a team name, `red`, `blue`, `green`, `yellow`, `orange`, `purple`, `white`, `black`, `grey`, `muted`, `accent`, `danger`, `panel`, `background`, `#RRGGBB`, `team` (the colour of the data's `team`), `contrast` (black or white, whichever reads on the background behind it) or `{expression}` giving one of these.

Expressions read the screen's data (`left`, `team`; dots reach into objects) and the game's parameters (`params.fuse_s`), with numbers, `'text'`, `+ - * /`, comparisons, `!`, `&&`, `||` and parentheses; `&&` and `||` give the deciding value, as in Lua, so `{a && 'x' || 'y'}` chooses. A missing name is empty (0 in arithmetic), and division by zero gives 0. In text, `{expression|clock}` shows seconds as `M:SS` (`H:MM:SS` from an hour), `|upper` in capitals and `|int` without decimals; `{{` and `}}` are braces. No functions, loops or conditionals beyond these.

The simulator's mode tests check every template with the core's own parser (the one the Field Box uses), and that its name matches its file; the parser and the expressions are in [`core/src/screen_template.c`](../core/src/screen_template.c). The simulator's web view (`python -m atalaia_sim serve`) draws each screen from its template as the Field Box does, in the box language you pick, so a layout can be checked without a box ([`simulator/README.md`](../simulator/README.md#how-a-screen-is-drawn)). Text a script writes is the script's (English for most modes: the messages of Bomb, Codes, Kill Confirmed, Respawn and Player Check-in stay English on a German, Portuguese or Chinese box; the keypad's headers `ARM`, `DEFUSE` and `CODE` are the exception, the box translates those three words, `box_text_title`). The Field Box's OLED shows a mode's id in its header and, for a screen with no countdown, the template's name in the middle: for the built-in modes and templates, in the box's language (`mode_names` and `screen_names` in `firmware/esp32/main/box_text.c`; a new built-in mode or template needs an entry, `simulator/tests/test_i18n_check.py` fails without one), and as the id and the name say for a mode package's. A box gives its templates the game's language as data `lang` (`en`, `pt`, `de` or `zh-tw`) when the mode sets none, and so does an Android prop with the join's; a template picks each text with a chain, the last one English for any other language: `{lang == 'pt' && 'ZONA' || lang == 'de' && 'ZONE' || lang == 'zh-tw' && '據點' || 'ZONE'}`. A noun after a count takes its singular form for exactly 1: put the test inside the language's branch, before the plural, as `{points} {lang == 'pt' && points == 1 && 'ponto' || lang == 'pt' && 'pontos' || lang == 'de' && points == 1 && 'Punkt' || lang == 'de' && 'Punkte' || lang == 'zh-tw' && '分' || points == 1 && 'point' || 'points'}` (Chinese has no plural; German often has the same word, as "Leben"; `n == 1` compares as a number, so a value the box sends as text never equals 1). The same expression language runs in the core, the Field Box and the app, so no helper was needed (decision PLU-1). A text whose words change order around a value is a label per language with `visible` (`{lang == 'de'}`, and `{lang != 'pt' && lang != 'de' && lang != 'zh-tw'}` for English). A mode can also take the language as a parameter, as the Medic Kit and the Hacking Terminal do with `lang` (`params.lang`; VIP did too until decision TFT-9, and now reads the box's `lang` like the others): left empty, the host fills it with the game's language (the field controller when it makes the game, a box when it starts one with none: `box_text_fill_lang`), English when the game has none, so these modes follow the box's language and a script that writes text (the Medic Kit's refusals) can too without reading it (decision P5H-23); the phone's own controller and an Android prop fill it the same way (a prop from its join's language, English without one). A template holds 3072 bytes of text in all (its strings after parsing; decision P5H-12; boxes before 0.4.0 hold 1536) and its file at most 4096 bytes. The Field Box's fonts have ASCII, the letters of Portuguese and German, and the Chinese letters of the box's own texts and of the built-in templates (`tools/gen_box_fonts.py`, at the size each label draws them): a template draws other accented letters without the accent and any other character, a Chinese letter the label's font lacks included, as `?` (`firmware/esp32/main/screen_template.c`, decisions P5K-5, P5H-12); the app draws every character.

### Authoring limits of a screen expression

| Limit | Value | When it bites |
| --- | --- | --- |
| `'text'` literals in one `{expression}` | 256 bytes in all; each takes its length in UTF-8 + 1, **every one counts, in every branch of `&&` and `\|\|`** (a chain for four languages and a role is one expression), and the filter after `\|` is not part of it | The mode's tests and the registry's check **refuse** the template: `<mode> / <screen> / layout[2] label text: the expression {...} has 'text' literals of 281 bytes in all ...; the limit is 256`. Always the same, whatever the data and the language. The Field Box and the app refuse it too when they load the template |
| Strings an expression reads from the data (`lang`, `team`, ...) | 160 bytes in all, kept apart from the literals (decision TPL-1); a longer one is cut, and once the 160 are used a further string reads `?` | A render that gets here shows the cut text or `?` and the box logs `screen expression {...}` once; it is never an empty text |
| A widget's text after the expressions | 159 bytes of UTF-8 (cut) | |
| A template | 3072 bytes of text in all, 4096 bytes of file, 32 widgets | The check refuses it |

`python3 -m atalaia_sim test <mode folder>` also prints a `warning:` for an expression above 230 of the 256 literal bytes, so a long header is shortened before a translation tips it over. If an expression is too long, split the label in two or more with a `visible` each (one per language, or one per role) instead of one long chain; the shipped templates use at most 186 bytes (Bomb's and Sabotage's standby label). An expression that fails to render anyway (a template that skipped the check, a very long data text) shows `?` in its place, on the box and in the app, and the box's log names it once.

## On the Field Box

Every mode in this folder is built into the Field Box firmware (`firmware/esp32/main/CMakeLists.txt`) as a preset (the Medic Kit too, so a box can be joined as a kit, and the objectives package, so a box can play its part in any scenario), and a box adds the presets of built-in modes it does not have yet at boot; the scripts are data, so a mode needs no firmware code of its own. Its screen templates are built in the same way. A preset holds up to 16 KB of script (a main mode with its modifiers, composed). The largest combination, Bomb with Codes, takes about 50 KB of a Reduced-tier box's 64 KB Lua heap when loaded; Full-tier boxes have 256 KB.

## Progressive Domination (2026-10-26)

Decisions PD-MODE-1 to PD-MODE-20 in `docs/review/decisions-to-review.md`. Needs the controller.

- **The boxes:** any number of boxes with the role `zone`, all running the same `node.lua`. Only the **active** box can be captured (by holding a team button for `capture_hold_ms`, as in Domination); a box that is not active (`inactive`: buttons ignored, LED off) or is completed (`completed`: locked, in the team's colour) ignores its buttons and the GM's owner override.
- **The order:** fixed at the start by `field.lua`: the box names in `order` (comma-separated) first, then the other boxes by box id, or shuffled with the game's seeded `rand()` when `random_order`.
- **Announcing:** `field.lua` activates the first box at the start and logs `progressive.activated` (`zone` the box's name, `step` its place); the console's feed and plan, the player app and its feed show it in four languages. The box plays the `alarm` clip, its LED is white while nobody holds it, and its screen says ACTIVE BOX n/N (FINAL BOX for the last).
- **Points:** each full minute a team holds the active box pays `params.points_per_min` to it (the first one minute after the capture). After `complete_min` minutes held the box is completed for that team (`progressive.completed`, plus `complete_bonus`), locked, and the next box is announced.
- **Recapture:** a team taking the box before it completes starts its own count from zero; what the first team earned stays. The GM freeing the box stops the count.
- **The end:** after the last box the team with the most points wins (a tie ends the game without a winner); a team reaching `target_score` wins at once; the game's own duration also ends it.
- **Screens:** `inactive`, `neutral` (the active box, nobody holds it), `captured` (holder, minutes held of the minutes needed, points those minutes paid, and, on the Field Box's big screen, how long the holder has held the box, counting up; a phone says `since …`), `completed`; `final_score` is the Field Box's built-in one. The big screen has no corner totals here (decision TFT-2): `points` are what one box's minutes paid, not a team's score.
- **The word to the boxes:** the mode command `pd` (`phase` wait, active or done; `step`, `of`, `done`, `team`; `n` grows with each change, so an older word is ignored), said again every 10 s and to a box that rebooted.

It is the fifteenth built-in preset, on the second page of the box's keypad picker (`0` turns the page, then `6`); picked on its own a box only waits for a controller.

## Sabotage (Sabotagem, 2026-10-28)

Decisions SAB-1 to SAB-10 in `docs/review/decisions-to-review.md`. One bomb box (role `bomb`, as in Bomb / Rush), runs without a controller. It reuses Bomb's mechanics and its standard events (`bomb.armed`, `bomb.defused`, `bomb.exploded`); it adds no event.

- **Roles and rounds:** `attackers` arm the bomb (hold their button `arm_hold_ms`), `defenders` defuse it (hold `defuse_hold_ms`) before the fuse (`fuse_s`) runs out. After an explosion or a defuse the result stays on the screen for 5 s, then the box rests for `pause_s` seconds (default 10, `0`: none) and goes back to standby for the next round. As in Bomb, optional `team_codes` (`red=1234,blue=5678`) make the keypad arm (a team's code) and defuse (another team's code) instead of the buttons; during the result and the pause a code arms nothing (`Next round soon`).
- **Both score:** an explosion scores 1 for the attackers, a defuse 1 for the defenders (`score.add`, so the points are the counters of the box's STATE and the field total; no `score.delta` event, which is for penalties). The standby and pause screens show the score.
- **The end:** `game_time_min` (default 20) is the game's time limit, kept by the box's own script. At it the game ends: the team with more points wins (`game.win`), equal points end it as a draw (`game.finish("draw")`). A bomb armed at that moment is dropped and does not count (decision SAB-3); a game the GM ends earlier shows the same game-over screen. On a controller the box's `game.win` / `game.finish` ends the game too (see "`game.win()` and `game.finish()` in a field game" above): Sabotage has no `field.lua`, so the first `game.end` of a box ends it.
- **Screens** (texts in the box's language, as in Bomb): `standby` (the score, the game time left, the round, the hold bar), `countdown`, `defused`, `exploded` (each naming the team that scored), `pause` (the score, the last result, the time to the next round), `game_over` (the winner, or a draw, and the score); with team codes the standby is the keypad prompt with the score as its message.
- **After a power loss** (a game picked on the box itself): the armed bomb's fuse, the result or the pause go on, and the score and the time limit follow the game's clock; in a field game the box starts afresh.
- Made for one box. With several boxes each keeps its own rounds and score and decides the winner on its own total at the time limit; the field total adds them.

It is the sixteenth built-in preset, on the second page of the box's keypad picker (`0` turns the page, then `7`).
