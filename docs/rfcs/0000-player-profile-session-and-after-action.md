<!--
SPDX-FileCopyrightText: 2026 The Atalaia contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# RFC 0000: The player's profile, arsenal, personal game session, after-action, achievements, kudos and health data

- **Author(s):** The Atalaia contributors (design requested by the maintainer on 2026-12-10; scope chosen by the maintainer)
- **Status:** Accepted (2026-12-10): the maintainer accepted the design and the recommended answer to every open question (see "Answers" below). Decisions are numbered **PRF-1** to **PRF-40** in this file. The maintainer's lawyer answered the health questions on 2026-12-10; **section 8 is still built only after she reviews increment 13's notice, DPIA and DPA text** (PRF-30). One question for her is still open: the basis for the profile, stats, kudos and leaderboards
- **Discussion:** the pull request that adds this file
- **Touches, once accepted:** ADR-P3-6 (positions: a track kept on the phone), ADR-P3-13 (my replicas), ADR-P4-8 (personal data: new tables), the privacy notice templates (`docs/templates/privacy-notice-*.md`) and the DPIA templates (`docs/templates/dpia-template*.md`)

## Summary in plain language

Players asked for what a commercial airsoft app showed at MOA 2026: a profile, a "deploy" screen during a game, a
summary afterwards that they can share, trophies, thumbs-up from other players, and their heart rate from a watch.
This RFC says how Atalaia can do the same **without breaking its rules**: the field works with no internet, a player's
own claims ("I was hit 7 times") never count in any game or ranking, and personal data stays where the player put it.

- **Profile.** A call sign that is unique on the site server, an optional photo (the phone can cut out the
  background, on the phone), and the player's replicas as an **arsenal**: the "my replicas" list the app already
  keeps, with a photo, notes and **loadouts** per replica (CQB, outdoor). Atalaia does not talk to the electronics
  of the replicas; these are records.
- **Deploy.** During a field game, a screen with the game clock, the game's own events that concern the player
  (from the boxes and the controller), buttons to note "I was hit", "I respawned", "I was healed", and a
  bleed-out / respawn timer that uses the game mode's own times where the mode has them. What the player taps is
  **theirs alone**: it is never sent to the controller and never appears on a leaderboard.
- **After-action.** When the game ends, the phone shows a timeline, the player's own track on the field plan (only
  if they chose to record it), a **share card** (an image) and GPX / CSV files. The player may upload it to their
  account on the site server; nothing is uploaded on its own.
- **Achievements, stats and kudos** live on the site server, and are computed **only from what the boxes and the
  controller recorded** (games, wins, heals, respawns at a respawn point...). Players who played the same game can
  send each other a thumbs-up; the app shows it the next time it talks to the site server.
- **Watch and health data** (heart rate, calories) from Health Connect, HealthKit, Bluetooth heart-rate straps,
  Garmin and the Apple Watch. Health data is a special category under the GDPR (Art. 9): it needs a **separate,
  explicit consent** for each step, can be withdrawn at any time (and withdrawal deletes it), is seen only by the
  player unless they opt in to a ranking, and **waits for the lawyer** before it is built.
- **Your track.** Today a shared position is live-only: the controller keeps only the latest fix and deletes it at
  the end of the game. Keeping a track afterwards is new: it is recorded **on the phone only**, by a separate
  switch, and leaves the phone only when the player presses a button. The privacy notice and the impact assessment
  must say so first.
- **No radio change.** None of this travels over LoRa; the controller's API gains two optional read-only fields.
- It is built in **17 small increments**, each shippable on its own (section 15), starting with the arsenal and the
  deploy screen, which need no server and no new personal data on any server.

## Motivation

The player's app today is a tool for the field: check in, declare replicas, see the game, share a position for
safety. Players also want something for themselves: a record of their kit, a summary of a game day, something to
show their friends, and recognition from other players. A commercial app shown at MOA 2026 (Wolverine's) does this
with a profile, a "deploy" session, an after-action report with a share card, achievements, kudos and watch data.

Atalaia can offer the same experience while keeping what makes it different: offline-first (a field often has no
internet), the field as the data controller with the site server optional, game results that come from the boxes
and never from a player's claim, and privacy by design (a pseudonymous player id on the controller, no tracks, no
analytics). The maintainer chose the scope listed in the summary on 2026-12-10, including health data "full, like
the video", and decided that self-reported stats are personal only.

## What exists today

Checked in the code on 2026-12-10 (`main` at `eb0bec14`).

| Area | What exists | Where |
| --- | --- | --- |
| Display name | The phone keeps the display name last used at check-in; the controller keeps the check-in's name or call sign for 30 days (`retention_days`) and **never sends it to the site server** (privacy notice 4.1) | `app/lib/storage/app_store.dart` (`displayName`), `controller/atalaia_controller/checkin.py` |
| Account | A username (lower-case, unique per server; in hosted mode per field, since each field has its own schema), optional email, login methods; the account rests on the contract (LEG-60), 16 or older by a tick box (LEG-61) | `server/atalaia_server/models.py` (`User`, `NoticeRecord`), `server/atalaia_server/tenancy.py`, `app/lib/site/account_screen.dart` |
| My replicas | Type, class, make and model per replica, kept on the phone; the registry id each field gave it | `app/lib/checkin/my_replicas.dart` (`MyReplica`, `CheckinStore`, list `my_replicas`), `app/lib/checkin/declare_replicas_screen.dart` (`NewReplicaDialog`) |
| Chrono registry | Replica records, signed readings, energy (`E = 0.5 m v²`), limit templates per class | `app/lib/chrono/` (`replica.dart`, `energy.dart`, `limit_template.dart`, `limit_templates/*.yaml`), `server/atalaia_server/chrono_registry.py`, `GET /api/v1/me/chrono` (`app/lib/site/chrono_screens.dart`) |
| Live game in the app | The stream: snapshot, game (with the mode's **public params**), totals, nodes, the newest 100 events, the player's check-in (`me`), the positions this token may see, lives from `player.respawn` | `app/lib/player/field_feed.dart` (`FieldFeed`, `lives`), `controller/atalaia_controller/engine.py` (`visibility.public_params`) |
| Mode rules a timer could use | Respawn and Lives: `respawn_cooldown_s`, `lives`, `per_player`; Medic Kit: `heal_hold_s`, `max_heals_per_player`, `cooldown_s`. **No mode defines a bleed-out time** | `modes/respawn/mode.yaml`, `modes/medic/mode.yaml` |
| Events that name a player | `player.respawn` (14), `player.checkin` (15, with the player's team), `kill.confirmed` / `kill.denied` (25, 26: whose tag), `money.collected` / `money.deposited` (33, 34), `chrono.checkin` / `chrono.spotcheck` (35, 36), `vip.extracted` (46), `medic.heal` (50) | `protocol/schema/events.yaml` |
| Vibration on events | The phone buzzes on key events for the player | `app/lib/player/field_buzz.dart` (VB-*) |
| Positions | Opt-in at check-in, per game; GPS or the strongest BLE beacon; the controller keeps the latest per player and deletes it at game end; the phone "keeps nothing"; on iOS only while the app is on screen (iOS-15) | `app/lib/position/position_reporter.dart`, `app/lib/platform/location.dart`, `controller/atalaia_controller/positions.py`, privacy notice 2.5, DPIA section 5 |
| Field plan | Levels, plan image, map features, boundary, grid, as the controller filtered them for the token | `app/lib/player/field_map.dart`, `app/lib/position/field_plan.dart`, `app/lib/position/field_bounds.dart` |
| Game history | Synced games, events, scores, nodes; the player's games through `field_player_ids`; 90 days with player ids, team results without ids 365 days (`game_results`, LEG-68) | `server/atalaia_server/services/history.py`, `server/atalaia_server/api/history.py`, `server/atalaia_server/models.py` (`Game`, `GameEvent`, `GameResult`, `FieldPlayerId`), `app/lib/site/history_screens.dart` |
| Consents | `consents` with a purpose, a notice version, withdrawal; today only `chrono_sharing` | `server/atalaia_server/models.py` (`Consent`), `server/atalaia_server/personal_data.py` (`give_consent`) |
| Personal data rule | Every table with personal data goes into `collect`, `erase` and `purge` in the same change, with tests | `server/atalaia_server/personal_data.py` (docstring), `server/tests/test_personal_data.py` |
| Images | Checked and stripped of metadata by the controller's `images.py`, stored by SHA-256 | `server/atalaia_server/models.py` (`BrandingImage`), `controller/atalaia_controller/images.py` |
| Encryption of a secret column | TOTP secrets encrypted; ATAK CA keys sealed with Fernet under a derived key | `models.py` (`totp_secret_enc`), `server/atalaia_server/atak_pki.py` (`CaBox`) |
| App platform code | Own Kotlin and Swift plugins, no Google Play services (PD5), few Dart packages; F-Droid is a target channel (design specification) | `app/pubspec.yaml`, `app/ios/Runner/*Plugin.swift`, `app/android/app/build.gradle.kts`, `docs/design-spec.md` |
| App languages | pt-PT (default), en, de, zh-TW | `app/lib/l10n/strings*.dart` |
| Site server pages | pt, en, de, zh-TW | `server/atalaia_server/web/i18n.py` (`LANGUAGES`) |

## Gaps

1. No call sign on the site server (the username is a login name, not meant to be shown), no photo.
2. "My replicas" has no photo, notes or loadouts, and lives on one phone only.
3. No personal session: the player screen shows the game but keeps nothing after it; no timer for respawn or
   bleed-out; nowhere to note one's own hits.
4. No track: by design (ADR-P3-6). Keeping one is a change to the privacy model (section 4).
5. No after-action view, no share image, no GPX or CSV export on the phone.
6. No per-player stats, achievements, leaderboards or kudos on the site server; the server knows a player's team in
   a game only from the `player.checkin` event, and keeps per-player history only 90 days.
7. No notification channel: the site server cannot send e-mail and the app has no push service. An inbox the app
   polls is the only channel today (as for the inactivity warning, SR-73).
8. No health data anywhere, no Art. 9 consent, no special-category text in the notice, the DPIA or the DPA
   (LEG-44 removed the DPA's special-category mark because none was processed).
9. No share sheet in the app (no `share_plus`; a native plugin like the existing ones is needed).

## Design

### 1. Principles

**Three kinds of data, never mixed** (PRF-1):

| Kind | Examples | Comes from | May count in stats, achievements, leaderboards? | May go to the controller? |
| --- | --- | --- | --- | --- |
| **Recorded** | a respawn at a respawn point, a heal at a Medic Kit, a game won by the player's team | boxes and the controller, synced to the site server | yes | it is the controller's |
| **Self-reported** | "I was hit", "I respawned", "a medic healed me" tapped on the phone | the player | **never** (maintainer's decision) | **never** |
| **Health** | heart rate, calories | the phone's health store, a strap, a watch | only an opted-in health leaderboard (section 8) | **never** |

The app shows the three differently (a box icon for recorded, a hand icon and the word "self-reported" for the
player's own, a heart for health), on screen, on the share card and in the exports.

**Where data lives** (PRF-2): the phone by default; the site server only when the player presses a button (or
turned on an automatic upload); the controller gets nothing new. A field with no site server loses nothing of the
phone's features.

### 2. Profile and arsenal

**Call sign** (PRF-3). Unique per site server, compared case-insensitively after Unicode NFKC normalisation and
case folding (`call_sign_key`). In hosted mode that is per field, because each field has its own schema and an
account is per field (privacy notice section 1). 2-24 characters: letters and digits of any script, space, `-`,
`_`, `.`; no leading or trailing space; no two spaces in a row. Optional: an account without one has no public
presence (no kudos received, no leaderboards). It is not the username: the username stays a private login name
(PRF-4). Staff with the `admin` role can clear an offensive call sign (audit log entry `call_sign_cleared`, the
player is told on the account page). The phone offers the call sign as the check-in name (it fills the field the
player can still change); the controller still never receives anything from the account.

Why unique per server and not per field in a single-field server: a single-field server is one field, the same
thing. Why not globally: there is no global directory and the project runs no server (privacy notice 2.10).

**Photo** (PRF-5). Optional, one per account. Taken or picked on the phone; **background removal is optional and
on the phone only**: on iOS 17+ with Vision's foreground-instance mask (`VNGenerateForegroundInstanceMaskRequest`),
on Android with an open model bundled with the app (a person-segmentation TFLite model under an open licence, run
with the TFLite runtime; no Google Play services and no ML Kit, which is proprietary and would keep the app off
F-Droid). Where neither is available the option is hidden and a square crop remains. The photo stays on the phone
until the player uploads it to the profile; the server checks it with `images.py` (format, size, metadata
stripped), keeps it in `profile_photos` (not in `branding_images`: a profile photo is not shared by hash, so two
accounts can never be linked by an identical image), and shows it to signed-in accounts of the same server who see
the call sign (kudos lists, leaderboards). The upload screen says: a recognisable face is personal data; the
photo is shown to other players of this server.

**Arsenal** (PRF-6). "My replicas" becomes the arsenal: the same `MyReplica` records, with new optional fields:
`nickname` (1-32), `notes` (up to 500), `photo` (a blob in the app's `blobs/`, as branding images are kept),
`bb_weight_g` (the usual BB, 0.12-0.50), `weight_kg` (the replica's own weight, for the carried load in section 8)
and `loadouts`. The declare-replicas screen and the site server's registration form keep using type, class and make
and model only: nothing new goes to a controller or a registration.

A **loadout** (PRF-7) is a named preset of one replica: `name` (1-32), `context` (`cqb`, `outdoor`, `milsim`,
`other`), `bb_weight_g`, `magazines`, `notes`, `extra_kg` (gear carried with it). With the replica's latest chrono
reading at a field (the readings the app already reads with `GET /api/v1/me/chrono` and the phone's own records),
the arsenal shows the energy that BB weight gives at the measured speed (`energy.dart`) next to the field's limit
for the class (`limit_template.dart`), marked "estimate: only a marshal's chrono counts". At most 8 loadouts per
replica, 50 replicas.

**No replica electronics** (PRF-8). Atalaia does not read or control the electronics of airsoft guns (gearbox
controllers, programmable MOSFETs, tracers, HPA engines). Their makers' apps and Bluetooth protocols are closed and
undocumented; using them would mean reverse-engineering a safety-relevant device. The arsenal holds records and
photos. If a maker publishes an open, documented protocol later (for example a shot counter over standard BLE
characteristics), a separate RFC may add it, read-only.

**Arsenal on the account** (PRF-9). Optional, off by default: "Keep my arsenal on my account" copies the records
(not the photos) to `profile_replicas`, so a second phone or a reinstall gets them back. Last writer wins per
replica (`updated_at`), deletions as tombstones for 30 days.

### 3. The personal game session ("deploy")

**Start** (PRF-10). A session starts by itself when the player's check-in has a running game on the stream
(`FieldFeed.game.state == running` with a player token), and the player can start one by hand without a field (a
game at a field without Atalaia boxes: then only the self-reported part and the timer exist). It ends with the
game (`ended`) or by hand. One session per game per phone.

**The deploy screen** shows:

- the game clock, the team, the squad, lives left (from `FieldFeed.lives`), objectives (as today);
- **the game's own events that concern the player**: events whose `data.player` (or `owner`, `holder`) is the
  player's id at this field (`me.player_id`), and the team's events, as the controller sent them; they are saved
  into the session as they arrive on the live stream (`FieldFeed.liveEvents`) and from the snapshot on reconnect
  (deduplicated by `(t, type, node)`);
- three large buttons: **Hit**, **Respawned**, **Healed** (and an "undo last" for 10 s), saved as self-reported
  entries with the phone's time and the game time;
- the **timer** (below);
- the position sharing switch, as today, and the separate track switch (section 4).

**The timer** (PRF-11). After **Hit**, the phone counts down, vibrates at 10 s left and at zero, and shows what to
do. Which times it uses, in order:

1. the game's mode parameters, as the stream gives them (`game.params`, already the public params): a respawn
   wait from `respawn_cooldown_s` (Respawn and Lives), the heal hold from `heal_hold_s` and the cooldown from
   `cooldown_s` (Medic Kit), heals left from `max_heals_per_player` minus the recorded `medic.heal` events'
   `player_heals_used`;
2. a **bleed-out time**, which no mode defines today: a new optional, standard parameter name `bleed_out_s`
   (0-1800) that any mode or role package may declare in its `mode.yaml`, and a field default in the controller's
   check-in settings (`[checkin] bleed_out_s`, sent with the check-in answer as `house_rules.bleed_out_s`; PRF-12);
3. else the player's own setting, shown with "your setting, not the field's rule".

The timer is advice: the boxes decide. When a recorded event resolves it (a `player.respawn` or `medic.heal` naming
the player), the timer stops and the screen says so. The timer and the buttons never send anything to the
controller (PRF-13): the deploy screen has no code path to the controller's write endpoints besides the existing
check-in and position reports, and a test asserts that.

**Screen on, battery** (PRF-14). The deploy screen keeps the screen on only while the player chooses; the session
records in the existing foreground service on Android (it already runs for position sharing, type `location`), so
a locked phone keeps recording. On iOS the app records while on screen, as positions do today (iOS-15); with the
track switch on it asks for background location updates (section 4).

### 4. Keeping a track: a change to the privacy model

Today a shared position is **live-only**: the controller keeps the latest fix and deletes it when the game ends,
the phone keeps nothing, and the notice (2.5, 7, 9) and the DPIA (5) say exactly that. A track is new processing.

**Design** (PRF-15):

- **A separate switch**, "Record my track on this phone", next to (not inside) position sharing. Off by default,
  never ticked for the player, asked per session. It works **without sharing**: recording reads the phone's own
  GPS for the phone and sends nothing to the controller. Sharing without recording stays exactly as today.
- **On the phone only.** Points (time, latitude, longitude, accuracy, altitude, level if given; or the beacon and
  its room indoors) at the reporter's interval (5-10 s), saved into the session file in the app's private folder
  (no backups, PD-* / section 9 of the notice). Only between the session's start and end, and only inside the
  field's boundary when the field has one (`field_bounds.dart`): a point outside is dropped, so the way to and
  from the field is never recorded.
- **Leaves the phone only by the player's action**: the export buttons (GPX, CSV, share card with the map) and the
  "upload to my account" button. No automatic upload of the track, even with automatic session upload on
  (PRF-16).
- **On the site server**, an uploaded track is the player's: only they see it; staff do not, in any page (the
  staff data export includes it as part of the field's dataset, as the notice already says for every table). Kept
  until the player deletes it, at most the field's personal retention (section 9, default 365 days); erased with
  the account.
- **On iOS**, recording with the app in the background needs `UIBackgroundModes` `location` and the blue
  indicator; the app asks for it only when the track switch is turned on (open question 4).

**What the notice and the DPIA must add before this ships** (PRF-17): section 2.5 ("you can also record your own
track on your phone; it is not shared; it leaves the phone only when you export or upload it"); section 7 (the
uploaded track's retention); section 9 (the session files on the phone); the DPIA's section 5 (a new operation:
the uploaded track, its access and retention; the risk "a track reveals a player's movements" with the measures:
off by default, phone-only, cut to the field's boundary, player-only access on the server). The app's sharing
notice and the check-in notice keep saying "the controller keeps no track", which stays true.

### 5. After-action, share card, exports

**After-action view** (PRF-18), on the phone when the session ends, and later from "My games":

- a summary: field, game name, mode, time played, the team's result (from the stream's final totals), recorded
  counts (respawns, heals, tags, money) and, separately marked, self-reported counts;
- the **timeline**: recorded events, self-reported entries and (with consent) heart rate on one time axis;
- the **map**: the track on the field plan the player was shown (the plan's features and boundary as the token saw
  them, kept in the session; open question 6 on plans a field wants private), level by level;
- once the site server has the game (after sync), a link to the account's history of that game
  (`history_screens.dart`), which shows the recorded events and the team results.

**Share card** (PRF-19). An image (PNG, 1080 × 1350 and 1080 × 1920) drawn on the phone from a widget tree
(`RepaintBoundary.toImage`): the call sign and photo (if set), the field's name and logo (the branding the app
already has), the mode, the date, time played, the team's result, recorded counts; self-reported counts only if the
player ticks them, labelled "self-reported"; the track only if the player ticks it; health figures only if the
player ticks them (their own disclosure). Nothing on it identifies another player. Shared through the system share
sheet by a new native plugin (`SharePlugin.kt` with a `FileProvider`, `SharePlugin.swift` with
`UIActivityViewController`), the image written to the app's cache and deleted after sharing.

**Exports** (PRF-20): **GPX 1.1** (the GPS track as one `trk` per level; indoor beacon points are not GPS and are
left out, with a note in `metadata/desc`; heart rate, if consented and ticked, in the open Garmin
`TrackPointExtension` v2 `hr` element that most tools read) and **CSV** (UTF-8, comma, one row per timeline entry:
`time_utc, game_time_ms, kind (recorded|self|health|position), type, team, detail, lat, lon, level, beacon, hr`).
Both through the share sheet. Files are named `atalaia-<date>-<game>.gpx` with no player id in them.

**Upload to the account** (PRF-21). "Save to my account" sends the session (summary, self-reported entries, recorded
events as the phone saw them, and, each by its own tick, the track and the health summary) to `POST
/api/v1/me/sessions`. The server links it to its own copy of the game by matching the field, the game's radio id,
the start time (± 10 minutes) and one of the account's player ids at that field appearing in the game's events; the
phone never needs the game's seed, which the controller keeps from non-staff (LIVE2-2). Uploaded sessions are a
private diary: their self-reported entries never feed stats, achievements or leaderboards (PRF-1), and the
server's recorded view of the game always comes from its own synced events, never from the phone's copy.

### 6. History, stats and leaderboards from recorded data only

**Lifetime stats** (PRF-22) per account, counted by the site server **once a synced game has ended** (`games.state`
`ended`), from that game's events and the account's player ids at the field. The server has no "final" flag (the
controller's `sync_state.final` stays on the controller, RET-3), and events of an ended game can still arrive, so
each game's contribution is recomputed whenever a batch for it arrives and only the difference is applied:

| Stat | From |
| --- | --- |
| games played | a `player.checkin` naming one of the account's player ids |
| wins, losses, draws | the team in the player's latest `player.checkin` of the game against the game's winner (`game_results` rule) |
| time played | the game's `duration_ms` |
| respawns | `player.respawn` naming the player |
| heals received | `medic.heal` naming the player |
| tags lost / recovered | `kill.confirmed` / `kill.denied` naming the player as the tag's owner |
| VIP extractions | `vip.extracted` naming the player |
| money collected, deposited | `money.collected`, `money.deposited` amounts |
| chrono passes | `chrono.checkin` naming the player (the readings' outcome) |
| kudos received | section 7 |

Counted once per (account, game): a ledger row `player_stat_games` holds that game's contribution (so a late event
changes the counters by the difference), hangs off the game and is deleted with it at the 90-day history purge,
after which the game can no longer be counted again. The counters themselves have no event in
them and no game id: they are kept until the account is erased or the player resets them (PRF-23; this extends what
is kept beyond the 90-day rule of LEG-68 for per-player data, so it is open question 8 and a notice change).

**Leaderboards** (PRF-24). A field's staff publish an **event leaderboard**: a title, a period (default: a
scheduled game's start to end) and up to four metrics from the table above (never self-reported, never health
unless section 8's health leaderboard is on and the player consented to it). Only accounts that opted in
("Show me on this field's leaderboards", off by default) and have a call sign appear; the others are counted in no
rank and the board says "N players chose not to appear". Ranks are computed from the games' events while the games
exist (90 days); at the purge the board is **frozen** (rows with the account, the metric values, the rank), kept
365 days like team results, rows removed at once when a player withdraws the opt-in or erases the account. Boards
are visible to signed-in accounts of the server, or publicly if staff tick "public" (then only call signs, never
photos).

### 7. Achievements and kudos

**Achievements** (PRF-25). A catalogue in code (`server/atalaia_server/achievements.py`): an id, a rule over the
lifetime stats or one game's recorded events, a tier, names and descriptions in pt, en, de and zh-TW. First set
(examples): first game; 10 / 50 / 100 games; first win; a game without a respawn in a mode with respawns; 5 heals
received; first VIP extraction; chrono passed at 3 fields; first kudos received. Earned when the stats are counted;
kept until erasure; the player can hide any from their profile. **Personal milestones** from self-reported data
(for example "noted 100 hits") are computed on the phone only, never uploaded, and drawn differently (PRF-26).

**Kudos** (PRF-27). A thumbs-up from one account to another **that played the same game** (both have a player id in
its events), within 7 days after the game, once per giver, receiver and game, with no text (no messaging, nothing
to moderate). Shown with the giver's call sign. A player can turn off receiving kudos (then they cannot be chosen)
and can turn off giving. The "players in this game" list shows only accounts with a call sign that accept kudos:
the server never reveals that a player id belongs to an account otherwise. Kept 365 days; the count goes into the
stats.

**Notifications** (PRF-28). An inbox on the site server (`notifications`: kudos received, achievement earned,
leaderboard published), which the app reads when it opens and every 15 minutes while it is open and online, with a
badge and a local notification (Android's `NotificationManager`, iOS `UNUserNotificationCenter`; no server push).
Push through FCM or APNs would need Google's and Apple's servers, a sender key on every site server and, for FCM,
Google Play services: not in this RFC (open question 10). Kept 90 days.

### 8. Watch and health data

> **Lawyer gate (PRF-30).** Everything in this section processes data concerning health (GDPR Art. 4(15), Art. 9).
> It must be reviewed by the maintainer's lawyer **before it is built or offered**, together with the notice and
> DPIA changes listed at the end of this section. Increments 13-17 stay blocked until then. The proposals below
> are a design for that review, not legal positions.

**Sources** (PRF-31), each optional, all read-only (Atalaia never writes into a health store):

| Source | How | Offline? | Notes |
| --- | --- | --- | --- |
| **Health Connect** (Android) | `androidx.health.connect:connect-client` (Apache-2.0), read `HeartRateRecord`, `ActiveCaloriesBurnedRecord`, `TotalCaloriesBurnedRecord` for the session's time window, after the game | yes | system module on Android 14+, an app on 9-13; Google Play requires the Health Connect declaration and its limited-use policy |
| **HealthKit** (iOS) | `HKSampleQuery` for `heartRate`, `activeEnergyBurned` in the window, after the game; the Apple Watch's samples arrive here | yes | App Store guideline 5.1.3 and the HealthKit entitlement; no health data in iCloud |
| **Bluetooth heart-rate straps and watches** | the standard GATT Heart Rate Service (0x180D, Heart Rate Measurement 0x2A37), live during the game | yes | open and documented; many watches (Garmin's "broadcast heart rate" among them) and chest straps speak it; shown live on the deploy screen |
| **Garmin** | 1) the watch's broadcast over BLE (row above); 2) Garmin Connect's own sync into HealthKit or Health Connect (rows above), where Garmin offers it; 3) later, a Connect IQ data field or widget that sends the session's heart rate to the app | yes (1, 2) | the **Garmin Health API** (cloud to cloud) is not proposed: it needs a business agreement with Garmin per operator, the site server reachable from Garmin's cloud, and a transfer outside the EU (open question 12) |
| **Apple Watch** | HealthKit on the iPhone (row above) after the game; later, a watchOS companion with an `HKWorkoutSession` for live heart rate on the wrist | yes | the watchOS app is a separate increment |

**Calories and carried weight** (PRF-32). The app shows the source's calories as they are. A load-adjusted
**estimate** is offered only when the player gave their body weight (a separate field, stored on the phone only)
and the session has a GPS track: the Pandolf equation's metabolic rate for walking with a load, from speed and
the carried load (the loadout's replica `weight_kg` plus `extra_kg`), integrated over the track's moving parts, and
labelled "estimate". Body weight is personal data and, combined with heart rate, health-adjacent: it never leaves
the phone. The estimate is never put on a leaderboard (open question 13).

**Consents** (PRF-33). Three separate, explicit consents (Art. 9(2)(a)), each with its own screen, unticked,
in plain words, each withdrawable from the same screen:

1. **Read health data on this phone** (`health_read`): the OS permission dialog plus Atalaia's own screen before
   it, saying what is read (heart rate, calories), for which window (the session's start to end, never outside it)
   and that it stays on the phone. Recorded on the phone with the date and the screen's version. Without it nothing
   is read.
2. **Keep my health summaries on my account** (`health_history`, recorded in `consents` with the notice version):
   the site server keeps per session the average, maximum and minimum heart rate, time in five zones, calories
   (source and estimate apart) and a 30-second heart-rate series for the chart. **Withdrawal deletes all of it at
   once** (not just stops new uploads: PRF-34), and the app says so before the player confirms.
3. **Show my health figures on this field's leaderboards** (`health_leaderboard`, recorded likewise): only
   calories and time in the top two zones, never heart-rate values; only on boards whose staff enabled a health
   metric. Withdrawal removes the rows at once.

No consent is bundled with the account, the check-in, position sharing or another consent; declining any of them
blocks nothing else (Art. 7(4)).

**Who sees it** (PRF-35): the player only. No staff page shows health data: not the admin's data page, not the
game's log, not the remote GM. The field's dataset export (an administrator's) and the hub operator's backups
contain the encrypted columns; staff tools never decrypt them. The values are encrypted at rest in the application
with a key derived from a new secret `ATALAIA_HEALTH_KEY` (Fernet, as `atak_pki.CaBox` does), so a database dump
alone does not reveal them; the server decrypts only for the account itself, for its export and for a consented
leaderboard metric.

**Field mode and hosted mode** (PRF-36). The controller never gets health data, in either mode (it is not
designed to send or receive it, and the radio never carries it). On a site server the field runs itself, the field
is the controller of the health data. On a hosted hub, the hub operator processes it as the field's processor: the
DPA must list special-category data again (LEG-44 removed that mark), with the measures above. A field that does
not want health data switches it off (`[health] enabled = false`, the default: PRF-37); the app then hides the
upload and leaderboard options for that server, while reading on the phone (consent 1) stays available.

**Minors** (PRF-38). Accounts are 16 or older (LEG-61), confirmed by a tick box; consents 2 and 3 need an account,
so a younger player plays through check-in without them. Consent 1 is on the phone, outside any account: the app
shows it only after the player confirms being 16 or older on that screen. Whether 16 suffices for explicit consent
to health data under Portuguese law (Lei 58/2019 sets 13 for information-society services under Art. 8 GDPR, which
is not the same question) is open question 14.

**Retention** (PRF-39): the 30-second series 90 days after the session (as game history with player ids); the
summaries until the player deletes them, withdraws consent 2 or erases the account, and at most the field's
personal retention (365 days by default); leaderboard health rows until the frozen board's 365 days or withdrawal.
Erasure deletes health rows (no anonymisation: a heart-rate series is not made anonymous by removing the account).
Export (`/me/export`) includes them decrypted, in `health.json`.

**What the privacy notice must add** (for the lawyer, then for each field's notice):

1. Section 2, a new subsection "Health data from your phone or watch (optional)": what is read, from which
   sources, the three consents and that each is separate and withdrawable, that withdrawal deletes, Art. 9(2)(a)
   explicit consent as the condition next to Art. 6(1)(a).
2. Section 2, new subsections for the profile (call sign, photo, arsenal copy), personal sessions and tracks,
   stats and achievements, kudos and notifications, leaderboards; each with its basis (contract for the profile
   and stats as part of the service the player asks for, or consent for leaderboards: for the lawyer).
3. Section 3 (recipients): other signed-in players see the call sign, photo, achievements shown, kudos given, and
   leaderboard rows; nobody but the player sees sessions, tracks and health data.
4. Section 6 (third parties): Health Connect and HealthKit are on the phone (Google's and Apple's own terms apply
   to the data the player keeps there); Garmin Connect, if the player uses it, is the player's own relationship
   with Garmin.
5. Section 7 (retention): every row of section 9's table below.
6. Section 8 (rights): export includes sessions, tracks, health; erasure deletes them; withdrawing a health consent
   deletes what it covered.
7. Section 9 (on your phone): sessions, tracks, the arsenal's photos, body weight, health readings in the session
   file; their deletion with the session or the app.
8. Section 11 (children): health features need an account (16+) or the on-phone age confirmation.
9. The DPA (`dpa-template*.md`): special-category data processed for the field, the encryption, no sub-processor
   access.

**What the DPIA must add** (a new section, "Health data", and rows in section 7):

1. Description: sources, data, the three consents, flows (phone, site server, never the controller), access.
2. Legal basis: Art. 6(1)(a) with Art. 9(2)(a); why consent is freely given (nothing depends on it).
3. Necessity and proportionality: summaries and a 30-second series rather than raw samples; window limited to the
   session; no staff access; encryption; retention.
4. Risks and measures: health data seen by staff or another player (no staff view, encryption, player-only API);
   inference of health conditions from heart-rate data (no raw samples, no heart-rate values on boards); pressure to
   consent in a group setting (separate unticked consents, nothing depends on them, field briefed not to ask);
   a minor's data (16+ gates); a leak of the database (application-level encryption, key outside the database);
   transfer outside the EU (no Garmin Health API; the hub in the EU, LEG-46).
5. Whether prior consultation of the CNPD is needed (Art. 36) if a risk stays high.
6. The tracks (section 4) and leaderboards with call signs (section 6) as operations of their own.

### 9. Data model

**On the phone** (app storage, `app/lib/storage/app_store.dart` lists and `blobs/`):

| List or file | Holds | Removed |
| --- | --- | --- |
| `my_replicas` (existing) | + `nickname`, `notes`, `photo_blob`, `bb_weight_g`, `weight_kg`, `loadouts[]`, `updated_at` | by the player |
| `profile` (new) | call sign as last saved, photo blob id, body weight (kg, optional), the timer's own defaults, the on-phone health consent record (`health_read`: given_at, screen version, withdrawn_at) | by the player; uninstall |
| `sessions` (new, index) | per session: id (UUID), field id, game id, game name, mode id, started_at, ended_at, team, uploaded_at, server id | by the player; a session older than the player's choice (default: keep) |
| `sessions/<id>.json` (new) | recorded events, self-reported entries, the plan snapshot, track points, health samples (in the window only) | with its index entry |
| `blobs/` (existing) | replica photos, profile photo (original and cut-out) | with their record |

**On the site server** (new tables, each in `personal_data.py`'s `collect`, `erase` and `purge` in the same
increment, ADR-P4-8's rule; one Alembic migration per increment, numbered from the next free revision, `0033_` at
the time of writing):

| Table | Columns (main) | Access / export | Erasure | Purge |
| --- | --- | --- | --- | --- |
| `player_profiles` | `user_id` PK FK users CASCADE, `call_sign` (24), `call_sign_key` (24, UNIQUE), `kudos_receive` bool true, `kudos_give` bool true, `leaderboard_opt_in` bool false, `hidden_achievements` JSONB, timestamps | `profile.json` | deleted | with the account |
| `profile_photos` | `user_id` PK FK CASCADE, `content_type`, `width`, `height`, `bytes`, `data`, `created_at` | the image file in the ZIP | deleted | with the account |
| `profile_replicas` | `id` UUID, `user_id` FK CASCADE, `local_id` UUID (UNIQUE with user), type, class, make_model, nickname, notes, `bb_weight_g`, `weight_kg`, `loadouts` JSONB, `updated_at`, `deleted_at` | `arsenal.json` | deleted | tombstones 30 days after `deleted_at` |
| `personal_sessions` | `id` UUID, `user_id` FK CASCADE, `field_id`, `game` FK games SET NULL, `game_radio_id`, `started_at`, `ended_at`, `title`, `summary` JSONB, `entries` JSONB (self-reported and the phone's recorded copy), `created_at` | `sessions.json` | deleted | the field's `personal_retention_days` (365 default, 30-3653) after `ended_at` |
| `personal_session_tracks` | `session_id` PK FK CASCADE, `points` (compressed JSON), `point_count`, `uploaded_at` | `sessions/<id>.gpx` | deleted | with the session |
| `player_stats` | `user_id` PK FK CASCADE, the counters of section 6, `first_game_at`, `last_game_at`, `reset_at` | `stats.json` | deleted | with the account |
| `player_stat_games` | `user_id` FK CASCADE, `game` FK games CASCADE, PK both, `contribution` JSONB | (internal) | deleted | with the game (90 days) |
| `player_achievements` | `user_id` FK CASCADE, `achievement_id` (64), `earned_at`, `game` FK SET NULL; UNIQUE (user, achievement) | `achievements.json` | deleted | with the account |
| `kudos` | `id`, `giver` FK users CASCADE, `receiver` FK users CASCADE, `game` FK games SET NULL, `game_radio_id`, `created_at`, `seen_at`; UNIQUE (giver, receiver, game) | given and received, with call signs (`kudos.json`) | deleted (both directions) | 365 days |
| `notifications` | `id`, `user_id` FK CASCADE, `kind`, `payload` JSONB (ids only, no names), `created_at`, `read_at` | `notifications.json` | deleted | 90 days |
| `event_leaderboards` | `id`, `field_id`, `title`, `metrics` JSONB, `starts_at`, `ends_at`, `scheduled_game_id` nullable, `public` bool, `created_by` SET NULL, `published_at`, `frozen_at` | (the field's) | `created_by` cleared | 365 days after `frozen_at` |
| `event_leaderboard_rows` | `board_id` FK CASCADE, `user_id` FK CASCADE, `values` JSONB, `rank` (frozen boards only) | the person's rows (`leaderboards.json`) | deleted | with the board; at once on opt-out |
| `health_session_summaries` (lawyer gate) | `session_id` PK FK personal_sessions CASCADE, `user_id` FK CASCADE, `source`, `data_enc` (Fernet: hr avg/max/min, zones, kcal source and estimate, load kg), `created_at` | decrypted, `health.json` | deleted | with the session, or at once on withdrawal of `health_history` |
| `health_session_series` (lawyer gate) | `session_id` PK FK CASCADE, `series_enc` (30 s heart rate), `created_at` | decrypted, `health.json` | deleted | 90 days after the session |
| `field_profile_settings` | `field_id` PK, `personal_retention_days` (365), `kudos_enabled` (true), `leaderboards_enabled` (true), `health_enabled` (false) | (the field's) | | |
| `consents` (existing) | new purposes `health_history`, `health_leaderboard` | as today | as today | as today |

**API** (`/api/v1`, the account's session; staff endpoints need the field's `admin` or `gm` with TOTP as today):

| Method and path | What |
| --- | --- |
| `GET /me/profile`, `PATCH /me/profile` | call sign (409 `call_sign_taken`, 422 `bad_call_sign`), kudos and leaderboard switches, hidden achievements |
| `PUT /me/profile/photo`, `DELETE /me/profile/photo`, `GET /profiles/{user}/photo` | the photo; the GET needs a signed-in account of the server and a profile that shows a call sign |
| `GET /me/arsenal`, `PUT /me/arsenal/{local_id}`, `DELETE /me/arsenal/{local_id}` | the optional copy of the arsenal |
| `POST /me/sessions`, `GET /me/sessions`, `GET /me/sessions/{id}`, `DELETE /me/sessions/{id}`, `PUT /me/sessions/{id}/track`, `DELETE /me/sessions/{id}/track` | personal sessions and their tracks (body limit: 2 MB per track) |
| `GET /me/stats`, `POST /me/stats/reset`, `GET /me/achievements` | lifetime stats and achievements |
| `GET /games/{game}/kudos-candidates`, `POST /games/{game}/kudos/{user}`, `GET /me/kudos` | kudos (403 `not_in_game`, 409 `kudos_given`, 410 `kudos_window_closed`) |
| `GET /me/notifications`, `POST /me/notifications/read` | the inbox |
| `GET /fields/{field}/leaderboards`, `GET /leaderboards/{id}`, staff: `POST /fields/{field}/leaderboards`, `PATCH /leaderboards/{id}`, `DELETE /leaderboards/{id}` | event leaderboards |
| `PUT /me/sessions/{id}/health`, `DELETE /me/sessions/{id}/health`, `PUT /me/consents/health-history`, `DELETE /me/consents/health-history`, `PUT /me/consents/health-leaderboard`, `DELETE /me/consents/health-leaderboard` | health (lawyer gate); `PUT .../health` is 403 `consent_required` without a live `health_history` consent and 404 `health_disabled` when the field turned health off |
| `GET /fields/{field}/profile-settings`, `PUT /fields/{field}/profile-settings` | the field's switches and retention (staff) |

The site server's web pages get the same: a profile page, "My games" with sessions, stats and achievements, kudos,
leaderboards, the staff settings and leaderboard pages; four languages (section 13).

### 10. Protocol impact

**None on the radio** (PRF-40). Nothing here is game state: no box needs a call sign, a session, a stat or a heart
rate to run a game, and the radio's airtime and duty cycle (RFC 0001 Amendment 13, SL-*) are for game frames. Self-
reported entries must never reach a box (PRF-13), and health data must never be broadcast. So no new frame, event,
CBOR key or RFC 0001 amendment.

On the controller's HTTP API (`protocol/checkin.md`, `controller/README.md` "REST API v1"), additive and optional:

- `house_rules` in the check-in answer and in the stream's `me`: `{bleed_out_s?}` from `[checkin] bleed_out_s`;
  an older app ignores it, an older controller sends none.
- `bleed_out_s` as a reserved standard parameter name in `protocol/mode-packages.md` (type int, 0-1800), so that a
  mode declaring it gets it in `game.params` like any public param.

The site server's sync (`protocol/sync.md`) does not change: stats come from events it already receives. The
app-to-site-server API grows (section 9); it is not a field protocol, but the new JSON bodies get JSON Schemas under
`server/schemas/` and shared vectors where the phone and the server must agree (the session upload and the GPX/CSV
columns).

### 11. Offline behaviour

Fields often have no internet (privacy notice 4.1). Everything on the phone works offline: the arsenal, the deploy
screen, the timer (the mode params come from the controller over the field's Wi-Fi), the track, the after-action
view, the share card (the image is made on the phone; sending it waits for the share target's own connection),
the exports, health reads from Health Connect / HealthKit and live BLE heart rate.

What needs the site server waits: a session upload is queued on the phone and sent when the server answers
(retried with backoff, at most once per minute, shown as "waiting to upload"); kudos, stats, achievements and
leaderboards appear after the controller synced the game (it connects out when it has internet) and the app
is online. The after-action view says "the field's record of this game is not on the site server yet" until then,
and never fills the gap with the phone's copy. Without a site server at all, the phone's features remain and the
server ones are hidden.

### 12. Privacy summary

| Data | Phone | Controller | Site server | Seen by | Kept |
| --- | --- | --- | --- | --- | --- |
| Call sign | yes | no (unless typed at check-in, as today) | `player_profiles` | signed-in players of the server; public boards | until changed or erased |
| Photo | yes | no | `profile_photos` | signed-in players of the server | until removed or erased |
| Arsenal, loadouts | yes | no (declarations as today) | optional copy | the player | until removed or erased |
| Self-reported entries | yes | **never** | only in an uploaded session | the player | personal retention (365) |
| Recorded events | session copy | as today | as today (90 days) | as today | as today |
| Track | only with the switch | **never** (sharing stays live-only) | only when uploaded | the player | personal retention (365) |
| Stats, achievements | personal milestones only | no | yes | the player; achievements shown on the profile | until reset or erased |
| Kudos | inbox | no | yes | giver and receiver | 365 days |
| Leaderboard rows | no | no | opted-in only | as the board's visibility | frozen board 365 days |
| Health summaries, series | in the session | **never** | only with consent 2 | the player (board metrics with consent 3) | series 90 days, summaries 365 or withdrawal |
| Body weight | yes | no | **never** | the player | until removed |

### 13. Languages

The app's texts in **pt-PT** (default; "tu", inclusive: "quem joga", "participante"), **en**, **de** and **zh-TW**, in
`app/lib/l10n/strings*.dart`, with the tests that already compare keys. The site server's pages and the achievement
catalogue in the same four (`server/atalaia_server/web/i18n.py`). **Polish only on the project page** (`site/`,
added there by the coordinator with the page's own five languages); the app and the server do not gain Polish in this
RFC. Proposed terms for the glossary (`docs/translations/glossary.md`), to be checked there first:

| English | pt-PT | de | zh-TW |
| --- | --- | --- | --- |
| call sign | callsign (indicativo) | Callsign | 呼號 |
| arsenal | arsenal | Arsenal | 裝備庫 |
| loadout | loadout | Loadout | 配置 |
| deploy (the session) | em jogo | Einsatz | 出擊 |
| after-action | resumo do jogo | Einsatzbericht | 戰後回顧 |
| self-reported | registado por ti | selbst notiert | 自行記錄 |
| bleed-out | tempo de sangramento | Ausblutzeit | 失血時間 |
| kudos | kudos | Kudos | 讚 |
| achievement | conquista | Erfolg | 成就 |
| leaderboard | classificação | Rangliste | 排行榜 |
| heart rate | frequência cardíaca | Herzfrequenz | 心率 |

German and Chinese are AI-drafted as the rest of the app (docs/translations/), with the same status.

### 14. Testing

Every increment brings its tests (section 15). Common rules: the app's widget and golden tests in four languages for
every new screen (`app/test/goldens/`); `server/tests/test_personal_data.py` extended for every new table
(collect, erase, purge, export); a test that the deploy screen and the session code never call a controller
endpoint other than check-in and positions (a fake controller that fails on any other request); a test that no
self-reported entry reaches stats, achievements or leaderboards (an uploaded session full of self-reported hits
changes no counter); shared vectors for the session upload body and the GPX / CSV exports (`protocol/vectors/` or
`server/tests/vectors/`), checked by the Dart and Python sides; hosted-mode tests that a call sign, kudos and
leaderboards never cross tenants; for health: encryption round trips, withdrawal deleting, staff endpoints never
returning health data, the field's switch.

### 15. Increments

In order; each is shippable on its own, updates its component's README, the manuals (`docs/manuals/{en,pt}/`) where
players see it, and the CHANGELOG, and runs the component's tests. Sizes: S about a day of agent work, M two to
four, L more.

| # | Increment | Changes | Tests | Needs | Size |
| --- | --- | --- | --- | --- | --- |
| 1 | **Arsenal on the phone** | `MyReplica` new fields (backward-compatible JSON), replica photo (camera / gallery through the existing plugins), notes, loadouts, the energy estimate next to the field's limit; screens in four languages | model round trips with old JSON, energy estimate cases, widget and golden tests | -- | M |
| 2 | **Deploy screen and self-reported entries** | session model and store (`sessions`), auto start / end from the stream, the three buttons with undo, recorded events filtered by player id and team, saved across reconnects | session store tests, event filter and dedup tests, the "no controller write" fake | 1 not needed | M |
| 3 | **The timer** | params from `game.params` (respawn, medic), heals left, own setting, vibration, stop on a recorded resolution; the controller's `[checkin] bleed_out_s` and `house_rules` (Pi and phone controller) and `bleed_out_s` in `mode-packages.md` | timer state machine, both controllers' contract cases (`protocol/vectors/controller_api.json`), mode validator accepts `bleed_out_s` | 2 | M |
| 4 | **Notice and DPIA text for tracks and sessions on the phone** | templates (en, pt) sections 2.5, 7, 9; DPIA section 5; the app's in-app texts | `tools/` doc checks, privacy-notice tests | maintainer's approval of section 4 | S |
| 5 | **Track on the phone** | the separate switch, recording in the foreground service / iOS background mode, boundary cut, beacon points | recorder tests with fake fixes, boundary cut cases, permission flow tests | 2, 4 | M |
| 6 | **After-action view** | summary, timeline, map on the kept plan, "My games" on the phone | widget and golden tests, timeline merge tests | 2 (5 for the map) | M |
| 7 | **Share card and share sheet** | the card's widget, PNG rendering, `SharePlugin.kt` / `SharePlugin.swift` | golden tests of the card in four languages, plugin channel tests with a fake | 6 | M |
| 8 | **GPX and CSV export** | writers, file naming, share | shared vectors, GPX schema validation in the test | 6 | S |
| 9 | **Profile on the site server** | migration `player_profiles`, `profile_photos`; endpoints; account page in the app and on the web; background removal (iOS Vision; the Android model behind a build flag until its licence is checked) | personal data tests, uniqueness and normalisation cases, hosted isolation, image checks, golden tests | -- | M |
| 10 | **Session upload** | `personal_sessions`, `personal_session_tracks`, matching to the synced game, the queue on the phone, `field_profile_settings` with the retention | matching cases, body limits, personal data tests, offline queue tests | 2, 9 (5 for tracks) | M |
| 11 | **Stats and achievements** | `player_stats`, `player_stat_games`, `player_achievements`, counting on an ended game with late-event differences, catalogue in four languages, screens | counting from event fixtures, idempotence across re-syncs, the self-reported negative test, purge | 9 | M |
| 12 | **Kudos, notifications, leaderboards** | `kudos`, `notifications`, `event_leaderboards`, rows; candidates list; inbox polling and local notifications; staff pages | window and uniqueness rules, privacy of non-accounts, freeze at purge, opt-out removal, hosted isolation | 11 | L |
| 13 | **Notice, DPIA and DPA text for health** (lawyer gate) | the lists in section 8 into the templates (en, pt) | doc checks | **the lawyer's review** | S |
| 14 | **Health on the phone** (lawyer gate) | consent 1 screens, Health Connect and HealthKit reads in the window, live BLE heart rate (0x180D) on the deploy screen, the after-action chart, the load-adjusted estimate | parsers for 0x2A37 (8- and 16-bit, RR intervals), window clipping, consent gating, Pandolf cases | 13, 6 | M |
| 15 | **Health on the account** (lawyer gate) | `health_*` tables, `ATALAIA_HEALTH_KEY`, consents 2 and 3, upload, delete on withdrawal, export, the field's switch | encryption, withdrawal, staff-never-sees, export, purge | 14, 10 | M |
| 16 | **Health leaderboard metrics** (lawyer gate) | calories and zone time as board metrics with consent 3 | consent gating, row removal | 15, 12 | S |
| 17 | **Garmin Connect IQ and watchOS companions** (lawyer gate; optional) | a Connect IQ data field sending the session's heart rate to the phone; a watchOS app with a workout session | their own test harnesses | 14, open questions 11 and 12 | L |

Increments 1-3 and 6-8 touch no server and no new personal data on any server, and can start once this RFC is
accepted; 5 waits for 4; 13 is drafted for the lawyer's review, and 14-17 wait for her review of 13.

## Compatibility

- **Older controllers**: send no `house_rules`; the timer uses the mode params or the player's setting. Older apps
  ignore `house_rules` and `bleed_out_s`.
- **Older site servers**: answer 404 to the new endpoints; the app hides the server features for that server, as it
  does for other optional endpoints (for example the chrono sharing pages).
- **Older app data**: `my_replicas` entries without the new fields read as before; new fields are optional.
- **No protocol version bump**: no radio, sync or check-in format changes beyond optional JSON fields.

## Alternatives

- **Self-reported stats on leaderboards**: rejected by the maintainer; they cannot be checked and would reward
  inflating them.
- **Sending self-reported hits to the controller as events** (as some apps feed a "kill feed"): rejected by the
  maintainer; game results come from the boxes.
- **Keeping the track on the controller** (from the shared positions): rejected; it would turn safety sharing into
  tracking, need a new basis, and make every shared position kept by default.
- **A global player directory or call signs across servers**: there is no project server for player data (notice
  2.10), and hosted accounts are deliberately unlinked.
- **ML Kit for background removal**: proprietary and needs Google Play services, against PD5 and F-Droid.
- **FCM / APNs push for kudos**: needs third-party servers and keys on every site server; an inbox is enough for
  kudos that can wait.
- **Garmin Health API**: needs a business agreement, inbound access from Garmin's cloud and a transfer outside the
  EU; BLE broadcast and the phone's health stores reach the same watches.
- **Raw heart-rate samples on the server**: more than the history chart needs; summaries and a 30-second series are
  enough (minimisation).

## Open questions

Each with the recommended answer.

1. **Call sign uniqueness**: unique per site server (per field in hosted mode), case-insensitive after NFKC?
   *Recommended: yes* (PRF-3).
2. **Who may see a profile** (call sign, photo, shown achievements): signed-in accounts of the same server only, or
   also public pages? *Recommended: signed-in only; public leaderboards show call signs without photos.*
3. **Android background removal**: bundle an open segmentation model (adds a few MB, licence to check), or offer
   it on iOS only at first? *Recommended: iOS first; Android after the model's licence is checked.*
4. **iOS background location for the track**: ask for `UIBackgroundModes` `location` (App Review asks why; the blue
   indicator shows), or record only while on screen? *Recommended: ask, only when the track switch is on.*
5. **The bleed-out time**: a standard `bleed_out_s` mode param plus a field default `[checkin] bleed_out_s`?
   *Recommended: yes* (PRF-12).
6. **Field plans kept in the session**: may the phone keep the plan the player was shown after the game, or should a
   field be able to forbid it (indoor layouts some fields keep private)? *Recommended: keep by default, add a
   controller setting `[checkin] keep_plan = false` later if a field asks.*
7. **Automatic session upload**: allow an "upload my sessions automatically" switch (never the track)?
   *Recommended: yes, off by default.*
8. **Lifetime stats beyond 90 days**: may per-account counters (no events, no game ids) be kept until the account is
   erased, beyond LEG-68's 90 days for data with a player id? *Recommended: yes, with the notice saying so;
   for the lawyer with the rest of the profile's bases.*
9. **Leaderboards: opt-in default**: off by default per account? *Recommended: yes* (PRF-24).
10. **Push notifications**: inbox and local notifications only, or also FCM / APNs (or UnifiedPush) later?
    *Recommended: inbox only now.*
11. **Connect IQ**: is the Connect IQ SDK's licence compatible with publishing a GPL data field from the project?
    *Recommended: check before increment 17; BLE broadcast covers Garmin until then.*
12. **Garmin Health API**: rule it out? *Recommended: yes, for the reasons in Alternatives.*
13. **Calories scaled by carried weight**: offer the Pandolf-based estimate (phone only, labelled estimate, never on a
    board)? *Recommended: yes, as increment 14's last step; or drop it if the maintainer prefers only the source's
    figure.*
14. **For the lawyer**: is a 16+ tick box enough for explicit health consent; is Art. 9(2)(a) the right condition
    for each of the three consents; is the leaderboard (consent 3) acceptable at all, and under App Store 5.1.3 and
    Google Play's Health Connect policy; does the hub need anything beyond the DPA's special-category entry; the
    basis for profile, stats, kudos and leaderboards (contract or consent); is an uploaded track special in any
    way beyond position data.
15. **Health switch default**: `health_enabled = false` per field, so each field decides (and adapts its notice)
    before players can upload? *Recommended: yes* (PRF-37).

### Answers (2026-12-10)

**The maintainer** accepted the recommended answer to questions 1-13 and 15, as written above (question 1 answered
explicitly: call signs unique per server, case-insensitive after NFKC).

**The maintainer's lawyer** (question 14):

- a 16+ confirmation is enough for explicit consent to health data: **yes**;
- GDPR Art. 9(2)(a), explicit consent, is the right condition for each of the three health consents: **yes**;
- a health leaderboard (consent 3) is acceptable, including under App Store rule 5.1.3 and Google Play's Health
  Connect policy: **yes**;
- the hosted hub needs nothing beyond restoring the special-category entry in its DPA: **correct, nothing more**;
- an uploaded track is not special beyond being position data and needs **no extra protection** beyond section 4.

**Still open for the lawyer**, asked again in plainer words: for a player's profile, stats, kudos and leaderboard
entries, may the site rely on "this is the service the player signed up for" (GDPR Art. 6(1)(b), contract), or must
it ask a separate, withdrawable "yes" for each (Art. 6(1)(a), consent)? The design already makes leaderboards opt-in
(PRF-24) and lets a player hide their profile and turn kudos off, so either answer only changes the notice text.
Until she answers, the notices say consent for leaderboards and contract for the profile, stats and kudos.

## Decisions in this RFC

| # | Question | Answer chosen | Why |
| --- | --- | --- | --- |
| PRF-1 | How are recorded, self-reported and health data kept apart? | Three kinds, shown differently; only recorded data counts in stats, achievements and leaderboards; health only on an opted-in health board | The maintainer's decision; results come from the boxes |
| PRF-2 | Where does the new data live? | Phone by default; site server only by the player's action or switch; nothing new on the controller | Offline-first; the controller holds only what a game needs |
| PRF-3 | Call sign uniqueness? | Unique per site server (per field in hosted mode), NFKC + case fold, 2-24 characters, optional, staff can clear | Accounts are per server and per hosted field; no global directory |
| PRF-4 | Is the username the call sign? | No; the username stays a private login name | Usernames may be e-mail-like and are not meant to be shown |
| PRF-5 | Photo and background removal? | Optional; cut-out on the phone (iOS Vision 17+, an open model on Android), never ML Kit; stored in `profile_photos`, not shared by hash | Privacy, PD5, F-Droid; identical images must not link accounts |
| PRF-6 | What is the arsenal? | "My replicas" extended (nickname, notes, photo, BB weight, weight, loadouts); declarations unchanged | Builds on ADR-P3-13; nothing new to controllers |
| PRF-7 | Loadouts? | Named presets per replica (context, BB weight, magazines, extra kg); energy estimate shown, marked as not a chrono | Useful for CQB vs outdoor without pretending to be a reading |
| PRF-8 | Replica electronics? | Not touched; records and photos only; a later RFC only for an open, documented protocol, read-only | Closed protocols, safety-relevant devices |
| PRF-9 | Arsenal on the account? | Optional copy without photos, last writer wins, 30-day tombstones | Second phone or reinstall, minimal data |
| PRF-10 | When does a session start? | Automatically with a running game on the player's stream; by hand without a field | No extra step on game day |
| PRF-11 | Where do the timer's times come from? | Mode params (`respawn_cooldown_s`, `heal_hold_s`, `cooldown_s`, heals left), then `bleed_out_s`, then the player's setting, labelled; advice only, a recorded event stops it | Respect each mode's rules where defined |
| PRF-12 | A bleed-out time? | New standard optional param `bleed_out_s` and a field default `[checkin] bleed_out_s` sent as `house_rules` | No mode defines one today |
| PRF-13 | Can the deploy screen send anything to the controller? | No; a test enforces it | The maintainer's decision |
| PRF-14 | Recording with a locked phone? | The existing foreground service on Android; on screen on iOS (background only with the track switch) | Reuses what positions already do |
| PRF-15 | How is a track kept? | Separate switch, off, per session; phone only; cut to the field's boundary; works without sharing | Sharing stays live-only; no commute recorded |
| PRF-16 | Does the track upload by itself? | Never; only the player's button | Track is the most sensitive non-health data here |
| PRF-17 | Notice and DPIA before tracks? | Yes: 2.5, 7, 9 and DPIA 5 changed first (increment 4) | The current texts promise no track |
| PRF-18 | After-action contents? | Summary, timeline, map on the kept plan, link to the server's history | The video's features from Atalaia's data |
| PRF-19 | Share card? | PNG drawn on the phone; self-reported, track and health only by ticks; native share plugins | No third party sees anything the player did not choose |
| PRF-20 | Export formats? | GPX 1.1 (GPS only, HR in Garmin's TrackPointExtension) and CSV with a `kind` column | Open, widely read formats |
| PRF-21 | How is an upload linked to the game? | Server matches field, radio id, start ± 10 min and the account's player id in the events; no seed on the phone | LIVE2-2 keeps the seed from non-staff |
| PRF-22 | Which stats? | Counted from an ended game's synced events only (table in section 6), each game's contribution recomputed on late events | Recorded data only; the server has no final flag |
| PRF-23 | How long are stats kept? | Counters without events until erasure or reset; the per-game ledger dies with the game | Lifetime stats need it; open question 8 |
| PRF-24 | Leaderboards? | Staff-published event boards, recorded metrics, opt-in accounts with a call sign, frozen at the purge, 365 days | Fair, consensual rankings |
| PRF-25 | Achievements? | Catalogue in code, four languages, from recorded stats | Auditable rules |
| PRF-26 | Self-reported milestones? | Phone only, drawn differently, never uploaded as achievements | Personal only |
| PRF-27 | Kudos rules? | Same game, 7 days, once per giver/receiver/game, no text, opt-out both ways, accounts with a call sign only | Nothing to moderate; no account revealed by a player id |
| PRF-28 | Notifications? | Server inbox polled by the app, local notifications; no FCM/APNs | No third-party servers or Play services |
| PRF-29 | Languages? | pt-PT, en, de, zh-TW in the app and server; pl only on the project page | The components' existing languages |
| PRF-30 | Health data's gate? | Lawyer review before building or offering anything of section 8 | Art. 9 special-category data |
| PRF-31 | Health sources? | Health Connect, HealthKit, BLE HR (0x180D), Garmin via BLE / health stores / later Connect IQ, Apple Watch via HealthKit / later watchOS; read-only | Open or OS-provided, offline |
| PRF-32 | Calories and carried weight? | Source's figure; optional Pandolf estimate with load, body weight phone-only, never on a board | Honest labelling; minimisation |
| PRF-33 | Health consents? | Three separate explicit consents (read on phone, keep on account, leaderboard), unticked, withdrawable | Art. 9(2)(a), Art. 7 |
| PRF-34 | What does withdrawal do? | Deletes what the consent covered at once | Expected by players; simplest compliance |
| PRF-35 | Who sees health data? | The player only; no staff page; encrypted at rest with `ATALAIA_HEALTH_KEY` | Minimise access; a dump alone reveals nothing |
| PRF-36 | Field vs hosted mode? | Never on the controller; field is controller; hub is processor with the DPA's special-category entry restored | ADR-P4-4, LEG-40, LEG-44 |
| PRF-37 | Health on by default? | Off per field (`health_enabled = false`) | Each field adapts its notice first |
| PRF-38 | Minors? | Account consents need an account (16+); the on-phone consent asks for a 16+ confirmation; Portuguese age question for the lawyer | LEG-61 |
| PRF-39 | Health retention and erasure? | Series 90 days; summaries until deleted, withdrawn or 365 days; erasure deletes, no anonymisation | A heart-rate series is not anonymous |
| PRF-40 | Radio impact? | None; only optional JSON fields on the controller's HTTP API | Nothing here is game state; airtime is for game frames |
