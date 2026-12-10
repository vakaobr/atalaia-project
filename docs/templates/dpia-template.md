<!--
SPDX-FileCopyrightText: 2026 The Atalaia contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Data protection impact assessment (DPIA): [FIELD OR CLUB NAME]

> **TEMPLATE for a field operator to adopt and adapt. Not legal advice.** A
> DPIA (GDPR Art. 35) is the **controller's** duty: the Atalaia project
> cannot do it for a field. This template covers the three processing
> operations of Atalaia that call for one, written from what the software
> does today and from the positions the maintainer's lawyer approved on
> 2026-10-30. Pt-PT version: `dpia-template-pt.md`; both say the same.
>
> How to read the marks:
> - **[BRACKETS]**: something the field fills in.
> - **[FIELD CHOICE: ...]**: a choice that belongs to the field operator.
> - Check every statement against what the field really does, remove what
>   does not apply (for example sharing, if the field never switches it on),
>   remove every mark, and date and sign it (section 9).
>
> Read it with `privacy-notice-en.md` (the notice says what people are told;
> this document says why the processing is justified and how its risks are
> kept small) and `dpa-template.md` (hosted mode).
>
> Version: [draft-2026-10-30]

## 1. Why a DPIA

Against the EDPB criteria (WP248 rev.01) the three operations below meet at
least two criteria each, so a DPIA is needed (Art. 35(1)):

| Operation | Criteria met |
| --- | --- |
| Violations register and bans (3) | Evaluation of people (the repeat-offender indicator); data used to decide on access to a service (a ban); possibly vulnerable people (minors playing) |
| Sharing chronograph readings between fields (4) | Combining data from different controllers; data used to decide on access to a service; possibly minors |
| Live positions during a game, and a player's own track (5) | Systematic monitoring of location; possibly minors |

<!-- BEGIN health data text (increment 13): criteria -->
A fourth operation, **health data from a phone or watch (5A)**, is optional and off by default. If the field turns it
on, it meets these criteria: sensitive data (Art. 9); a new technology (wearables and heart-rate sensors); possibly
minors; and, for the leaderboard, ranking of people. A DPIA is therefore needed before it is switched on.
<!-- END health data text: criteria -->

The CNPD's list of processing that requires a DPIA (Regulation 1/2018) is
also to be checked by the field. [FIELD CHOICE: record the result of that
check here.]

## 2. The field and the system

- **Controller:** [OPERATOR'S LEGAL NAME, ADDRESS, TAX NUMBER]; contact
  [EMAIL].
- **Data protection officer:** none appointed: the field is not a public
  body and its core activities are not large-scale regular and systematic
  monitoring of people or large-scale processing of special categories of
  data (Art. 37(1)). [FIELD CHOICE: change if one is appointed.]
- **Where the data is:** the field's game controller (a Raspberry Pi or a
  phone, offline); the players' phones; optionally a site server, run by the
  field or hosted by a processor, the hub operator, **in an EU data centre**.
- **Who sees the data:** the field's staff (administrators, game masters,
  marshals) as their role allows; each person sees their own data.
- **The project** writes the software and receives none of the field's data.
- **Notice:** the field's privacy notice, version [VERSION], is shown at
  sign-up and check-in.
- **Number of people:** about [NUMBER] players a year; [FIELD CHOICE: whether
  players under 18 take part, and the field's own rule for them].

## 3. Violations register and bans

### 3.1 Description

- A marshal measures a replica with a chronograph. **The reading is signed**
  by the marshal's key, so it cannot be altered afterwards without
  detection.
- A reading over the field's limit (or within its tolerance) creates a
  **violation**. The software marks the person a **"repeat offender"** when
  they have an earlier violation at the field whose outcome was more than a
  plain warning; **plain warnings do not count**. The mark is **advisory**
  and says so in the staff screens.
- Staff can record an **outcome**: `warning`, `pulled` (replica not
  allowed) or `ban`. **The software enforces none of these**: nothing
  blocks check-in, registration or login because of an outcome. A person
  decides and is logged for each one.
- A `ban` has an **end date**: 12 months by default, never longer than the
  field keeps chronograph readings. The field tells the person.
- Violations and outcomes **never leave the field** that recorded them.
- The person sees their own readings in their account or app. Readings are
  deleted after the field's retention period (365 days by default).
- The field's limits are its own rules; they are not checked against any
  law.

### 3.2 Legal basis

- **Art. 6(1)(f), legitimate interests**, assessed in section 6.
- **Not Art. 10 data.** A violation is a breach of a private field's rules,
  not a criminal offence; the field establishes no offence and its limits
  are its own.
- **No solely automated decision (Art. 22).** The repeat-offender mark is an
  indicator for staff; every outcome is set by a person.

### 3.3 Necessity and proportionality

- The least data: the per-field player identifier, the replica and the
  signed reading; no name, no date of birth, no photo, no identity document.
- The outcome stays at the field; only the readings may go to other fields
  (section 4), and only with consent.
- Bans end; the "repeat offender" mark ignores plain warnings; retention is
  limited and enforced by a daily purge.

## 4. Sharing chronograph readings between fields (optional)

### 4.1 Description

- Off by default. A field switches it on; a person with accounts at two
  fields links them with a one-time code and gives **consent per field**.
- The hub then keeps, in common tables, a copy of the **signed readings
  only** (not violations, not outcomes, not names) from each field the
  person consented for, and the staff of the other field can read them.
  Withdrawing consent, unlinking or erasing the account removes the copy.
- Purpose: replica safety. A field can see that a replica measured over the
  limit elsewhere before letting it on its own field. Staff measure the
  replica themselves before deciding anything.

### 4.2 Roles (Art. 26 and 28)

- Each field is the **controller** of its own players' data.
- The hub operator is a **processor** for each field (Art. 28), under the
  data processing agreement, and processes the shared tables as the
  processor of the fields jointly.
- **For the sharing step only, the participating fields are joint
  controllers** (Art. 26). The arrangement is a standard set of sharing
  terms that each field accepts in the software when it switches sharing on
  (acceptance, version and date recorded). Its essence, which each field's
  notice repeats (section 2.4): scope only the signed readings of people who
  consented for both fields; purpose replica safety, never marketing,
  scoring, or refusing entry on another field's readings alone; a person may
  go to **any** participating field, which handles the request or forwards
  it within 7 days; a field that finds a breach tells the others and the hub
  operator within 48 hours, and each notifies the authority for its own
  data; a field that switches sharing off stops reading and its published
  copies are deleted.
- **Legal basis for the person's data:** Art. 6(1)(a), their consent, per
  field, withdrawable at any time.

### 4.3 Necessity and proportionality

- Only the signed readings cross; consent per field; no effect on the
  person's access except through the staff's own measurement.
- Hosting is in the EU only; the hub's sub-processors are in the data
  processing agreement's annex.

## 5. Live positions during a game, and a player's own track

### 5.1 Description

- A separate opt-in **at check-in, never ticked for you**, game by game.
  Declining never blocks check-in or play (Art. 7(4)); the player can stop
  at any time.
- While sharing and a game runs, the phone sends its latest GPS fix, or
  which of the field's Bluetooth beacons it hears strongest. The controller
  keeps **only the latest position per player for that game, and deletes it
  when the game ends**. The controller keeps no track.
- **A player's own track (new operation).** A separate switch in the app,
  **off by default, never ticked for the player, asked per session**, works
  with or without sharing. The phone saves its own GPS points (or beacon) into
  the player's game session in the app's private folder (no backups), only
  between the session's start and end and only inside the field's boundary
  when it has one. Nothing is sent to the controller. It leaves the phone
  only when the player exports it (GPX, CSV, share card) or presses "upload to
  my account"; it is never uploaded by itself.
- **The uploaded track (on the site server).** Seen only by the player; no
  staff page shows it; the field's data export includes it like every table.
  Kept until the player deletes it, at most the field's personal retention
  (default 365 days); erased with the account.
- Who sees it: the player; their squad or team, as the game mode allows;
  marshals and the game master; a remote game master **only when the field
  turns that on** (in memory only, nothing stored); staff ATAK devices, if
  the field uses ATAK. Never over the radio, MQTT, to other fields, the
  scoreboard, an event, a log or the server's database (the one exception is
  the track the player uploads, below).

### 5.2 Legal basis

Art. 6(1)(a), consent, as above; for the track, the separate switch is
the consent. Letting staff see positions serves the purpose consented to:
safety and running the game. Staff have no purpose that needs the track, so
they have no access to it.

### 5.3 Necessity and proportionality

- Optional; the game is fully playable without it.
- Latest fix only, deleted at the end of the game; a room, not a metre,
  where beacons are used.
- Remote and ATAK relays are off by default and stored nowhere.
- The track: optional, off by default, kept on the phone, cut to the field's
  boundary, and sent to the site server only by the player's own action,
  with a retention limit.

<!-- BEGIN health data text (RFC 0000 section 8, increment 13, decisions HLT-*). Separate block: keep apart from the kudos and leaderboard operations. -->
## 5A. Health data from a phone or watch (optional)

**[FIELD CHOICE: this operation exists only if the field turns health features on (`[health] enabled = true`). The
default is `false`: each field decides, and adapts its privacy notice (section 2.12), before any player can upload.
If the field leaves it off, delete 5A and its rows in section 7.]** The legal positions below are those the
maintainer's lawyer gave on 2026-12-10; this text is for her review of the wording.

### 5A.1 Description

- **Sources, all optional and read-only:** Health Connect (Android) and HealthKit (iPhone), read after a game; a
  Bluetooth heart-rate strap or watch (the standard Heart Rate Service), live during a game. Atalaia never writes
  into a health store, and does not use the Garmin Health API or any cloud-to-cloud service.
- **Data:** heart rate and active and total calories, **only for the game session's own time window**; an optional
  calorie estimate for the carried weight, worked out on the phone from the player's body weight, which never leaves
  the phone. On the site server, per uploaded session: average, maximum and minimum heart rate, time in five zones,
  calories (source and estimate apart) and a heart-rate value every 30 seconds for the chart. No raw samples.
- **Three separate consents, each unticked, in plain words, withdrawable from the same screen:** (1) read on this
  phone (on the phone only); (2) keep my summaries on my account; (3) show my figures on this field's leaderboards
  (only calories and time in the two highest zones, never heart-rate values, only on boards where staff enabled a
  health measure). None is bundled with the account, check-in, position sharing or another consent.
- **Flows:** sensor or health store to the phone; from the phone to the site server only if the player gave consent 2
  and presses upload; to a leaderboard only with consent 3. **Never to the field controller, the radio, MQTT or another field.**
- **Who sees it:** the player. **No staff page shows it.** The field's dataset export and the hub operator's backups
  hold only the encrypted columns; staff tools never decrypt them. The server decrypts only for the account
  itself, its export and a consented leaderboard measure.
- **Roles:** on a site server the field runs, the field is the controller. On a hosted hub, the hub operator is the
  field's processor, and the data processing agreement lists special-category data with the measures below.

### 5A.2 Legal basis

**Art. 9(2)(a), explicit consent, together with Art. 6(1)(a), for each of the three consents** (confirmed by the
maintainer's lawyer, 2026-12-10). Consent is freely given: nothing depends on it, declining blocks nothing else
(Art. 7(4)), and each consent is separate and withdrawable. A 16+ confirmation is enough for explicit consent (the
lawyer, 2026-12-10); consents 2 and 3 need an account (16+, a tick box) and consent 1 asks the age on its own screen.

### 5A.3 Necessity and proportionality

- Optional: the game, the account, the check-in and every other feature work without it.
- Summaries and a 30-second series rather than raw samples; window limited to the session; no heart-rate values on
  a board; no staff access.
- **Encrypted at rest** in the application with a key derived from the secret `ATALAIA_HEALTH_KEY`, kept outside
  the database and its backups, so a database dump alone does not reveal the values.
- **Off by default for the field** (`health_enabled = false`), so the field adapts its notice before players can upload.
- **Retention:** the 30-second series 90 days after the session; summaries until the player deletes them,
  withdraws consent 2 or erases the account, at most the field's personal retention (365 days by default);
  leaderboard rows until the frozen board's 365 days or withdrawal.
- **Withdrawal deletes** what the consent covered, at once. **Erasure deletes the health rows and does not
  anonymise them:** a heart-rate series is not made anonymous by removing the account.
- Body weight and the calorie estimate stay on the phone and never appear on a board.

### 5A.4 Roles and processors

Health Connect and HealthKit are the phone's own stores (Google's and Apple's terms apply to what the player keeps
there); Garmin Connect, if used, is the player's own relationship with Garmin. The hub operator, on a hosted hub,
has no sub-processor access to the values (the processing agreement, section 3 and 6).

## 6. Legitimate interest assessment (violations register and bans)

| Step | Assessment |
| --- | --- |
| Interest | Physical safety of everyone on the field; enforcing the field's own safety rules; showing, if an injury happens, that replicas were checked. |
| Necessity | A signed record of who brought which replica at what power is the least data that lets staff act on repeated breaches; no name, only the per-field id and the replica. Without history, a person removed one day can return the next with the same replica. |
| Balancing | Data is limited to the field (outcomes) or to fields the person consented for (readings); kept for the retention period; visible only to staff and the person; no profiling beyond the one advisory indicator; no automated consequence; bans end; the person can see, contest and object. Reasonable expectation: players of airsoft fields expect chronograph checks and sanctions for over-powered replicas. |
| Result | The interest is not overridden, **provided** the safeguards are in place: an end date for bans, a contest route, the advisory label, plain warnings not counted, and limited retention. |

[FIELD CHOICE: add anything particular to the field, for example
players under 18.]

## 7. Risks to people and the measures

Rate each risk before and after the measures (low, medium, high).
[FIELD CHOICE: rate for the field.]

| Risk | Operation | Measures | Before | After |
| --- | --- | --- | --- | --- |
| A person is refused play on a wrong or stale record | 3, 4 | Readings are signed; staff measure the replica themselves; outcomes set by a person and logged; bans end; contest through the contact; the repeat-offender mark is advisory and ignores plain warnings | [ ] | [ ] |
| The register is kept too long or used for something else | 3 | Retention enforced by a daily purge; bans never outlive the readings; purpose limited in the notice and, for sharing, in the sharing terms | [ ] | [ ] |
| A person's readings reach a field they did not choose | 4 | Consent per field; linking by one-time code by the person; the copy is deleted on withdrawal, unlinking or erasure; only signed readings cross | [ ] | [ ] |
| A person cannot tell who to ask | 4 | The notice's section 2.4 gives the essence of the terms; any participating field handles a request or forwards it within 7 days | [ ] | [ ] |
| Location is used to follow or expose a player | 5 | Opt-in at check-in; latest fix only, deleted at game end; staff access listed; remote relays off by default and stored nowhere; never over the radio, MQTT or to the scoreboard | [ ] | [ ] |
| A track reveals a player's movements (habits, home, the way to and from the field) | 5 | Off by default and asked per session, never ticked for the player; on the phone only, in the app's private folder with no backups; cut to the field's boundary, so the way to and from the field is never recorded; never uploaded by itself, only by the player's button; player-only access on the server, no staff page shows it; deleted by the player, at most the personal retention, and with the account | [ ] | [ ] |
| A player feels pushed to share position | 5 | Unticked separate opt-in; declining blocks nothing; staff briefed not to ask players to share [FIELD CHOICE] | [ ] | [ ] |
| Data leaks from a phone, the controller or the server | all | HTTPS everywhere; field data separated by row-level security; staff roles need two-factor login; secrets sealed on the device; backups of the hosted server for [PERIOD]; breach routine (section 8) | [ ] | [ ] |
| A younger player is processed without a parent's say | 3, 4, 5 | Accounts from 16, confirmed by a tick box; a younger player plays through check-in without an account, with the field's own parental rules [FIELD CHOICE] | [ ] | [ ] |
| Data goes outside the EU/EEA | hosted | EU data centres only; any CDN under the EU-US Data Privacy Framework or standard clauses; sign-in providers are chosen by the person; map fetching can be turned off | [ ] | [ ] |
| Health data is seen by staff or another player | 5A | No staff page shows it; the player-only API; encrypted columns that staff tools never decrypt; the field's dataset export and the hub's backups hold only the encrypted form; other players see only the board metrics consented to | [ ] | [ ] |
| A health condition is inferred from heart-rate data | 5A | No raw samples, only summaries and a 30-second series; window limited to the session; no heart-rate values on any board (only calories and top-zone time); health data never used to decide on a person | [ ] | [ ] |
| A player feels pushed to consent in a group | 5A | Three separate, unticked consents; nothing depends on them and declining blocks nothing; the field briefed not to ask players to consent [FIELD CHOICE] | [ ] | [ ] |
| A minor's health data is processed | 5A | Account consents need an account (16+, a tick box); the phone's consent asks for a 16+ confirmation on its own screen; younger players play through check-in without health features | [ ] | [ ] |
| The database leaks and reveals health data | 5A | Application-level encryption with `ATALAIA_HEALTH_KEY` kept outside the database and the backups; the controller never holds health data; staff and hub operator cannot read the values | [ ] | [ ] |
| Health data goes outside the EU/EEA | 5A | No Garmin Health API or other cloud-to-cloud service; the hub in the EU only; Health Connect and HealthKit stay on the phone; no health data in cloud backups or iCloud | [ ] | [ ] |
| A health consent is withdrawn but the data stays, or an erased account leaves health data behind | 5A | Withdrawal of consent 2 and 3 deletes at once; erasure deletes the health rows without anonymising; the daily purge applies the retention; the field's switch (`health_enabled = false`) hides the upload and leaderboard options | [ ] | [ ] |

## 8. Breaches

The field tells the CNPD within 72 hours when a breach puts people at risk
and the people without undue delay where the risk is high (Art. 33 and 34).
On a hosted server, the hub operator tells the field within 48 hours. For
shared readings, the field that finds a breach tells the other fields and
the hub operator within 48 hours. [FIELD CHOICE: who at the field does this.]

## 9. Consultation, decision and review

- **Views of the people concerned** (Art. 35(9)): [FIELD CHOICE: for example
  asked at a players' meeting; or why not appropriate].
- **Data protection officer:** none (section 2).
- **Prior consultation of the CNPD (Art. 36):** needed only if a risk stays
  **high** after the measures. [FIELD CHOICE: yes / no, why.]
- **Health data (5A):** [FIELD CHOICE: whether prior consultation of the CNPD is needed if, after the measures
  above, a risk of 5A stays **high**; yes / no, why.]
- **Decision:** [APPROVED / APPROVED WITH CONDITIONS / NOT APPROVED], by
  [NAME, ROLE], on [DATE].
- **Review:** when the software or the field's rules change (new notice
  version, sharing switched on, remote game master or ATAK switched on, new
  retention period) and at least every [12] months. Next review: [DATE].
