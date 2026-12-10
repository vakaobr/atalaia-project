<!--
SPDX-FileCopyrightText: 2026 The Atalaia contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Health data texts: a checklist for the lawyer

**What this is.** Atalaia may, if a field turns it on, let a player see their heart rate and calories for a game. That
is data about health. You already answered the legal questions on 2026-12-10. We have now written the texts that
follow from your answers. **Please read the words, not the design.** Nothing is built until you have looked at them.

**What you already confirmed (we only wrote it down):**

1. A tick box saying "I am 16 or older" is enough for explicit consent.
2. The legal condition for each of the three health consents is GDPR Art. 9(2)(a), explicit consent.
3. A leaderboard that shows health figures is acceptable, including under the App Store and Google Play rules.
4. The company that hosts the server for a field only needs the special-category entry back in its agreement.

**Still open, not in these texts:** whether the player's profile, stats, kudos and leaderboard entries rest on contract
(Art. 6(1)(b)) or on a separate consent (Art. 6(1)(a)). The texts say contract for the first three and consent for
leaderboards, as before. That question is separate from health.

## The three consents, in one paragraph

A player can say yes, separately and each time unticked, to: (1) **reading** heart rate and calories **on the phone
only**; (2) **keeping** a summary on the player's account on the server; (3) **showing** calories and time in the
highest heart-rate zones on a field's leaderboard. Saying no to one blocks nothing else. Withdrawing (2) deletes the
server copy at once; withdrawing (3) removes the leaderboard rows at once; withdrawing (1) stops the app reading.

## Where the texts are

| File | What changed |
| --- | --- |
| `docs/templates/privacy-notice-en.md` and `privacy-notice-pt.md` | New section **2.12**. New lines in **3** (who sees it: only the player), **6** (Health Connect, HealthKit and Garmin Connect are the player's own), **7** (how long each piece is kept), **8** (rights: export, withdrawal, erasure), **9** (on the phone), **11** (age 16 or older). In Part D, a new settled item 10 (your answers) and open item 8 (this review). |
| `docs/templates/dpia-template.md` and `dpia-template-pt.md` | New operation **5A. Health data**, a paragraph in section 1 on why a DPIA is needed, seven risk rows at the end of the table in section 7, and a line on the CNPD in section 9. |
| `docs/templates/dpa-template.md` and `dpa-template-pt.md` | In section 2 a paragraph, in section 3 a new bullet **special categories of data: health** and the "Not processed" bullet corrected, in section 6 a paragraph on the encryption key. |

Each added piece sits between `BEGIN` and `END` comments, so it is easy to find. The Portuguese texts say the same as the English.

## What we ask you to confirm

Tick or write a comment next to each.

1. **Notice 2.12, the consents table.** Is it clear and complete that each consent is separate, in plain words,
   unticked, and withdrawable on the same screen? Is what each withdrawal does stated correctly?
2. **Notice 2.12, "Who is responsible".** On a site server the field runs itself, the field is the controller. On a
   hosted hub, the hub company is the processor. Is that said correctly?
3. **Notice 2.12 and 11, age.** The phone's consent (1) is outside any account, so the app asks "I am 16 or older" on that
   screen. The account consents (2 and 3) rely on the 16+ tick box already used for accounts. Is that wording
   enough?
4. **Notice 7, retention.** Heart-rate series: 90 days. Summaries: until the player deletes them, withdraws, or erases the
   account, and at most the field's own period (365 days by default). Leaderboard rows: until the board's 365 days or
   withdrawal. Are these periods acceptable for the stated purpose?
5. **Notice 8, erasure.** Health data is deleted, **not anonymised**, on erasure, because a heart-rate series is not
   anonymous without the account name. Do you agree with that wording?
6. **Notice 3, 6.** Is it enough to say Health Connect, HealthKit and Garmin Connect are on the phone or the player's own
   relationship, and that nothing is sent to them by Atalaia?
7. **DPIA 5A.** Do the necessity, proportionality, risks and measures read correctly? Is the line in section 9
   (prior consultation of the CNPD only if a risk stays high) the right way to put it?
8. **DPA, sections 2, 3 and 6.** Is the special-category entry what you meant? In particular: encrypted values, the
   hosting company and its sub-processors cannot read the values, no anonymisation in place of deletion, and the annex
   line for who holds the encryption key.
9. **Field choice.** Health is off by default for each field, and a field must adapt its own notice before turning it
   on. A field that leaves it off keeps only the paragraph about reading on the phone. Is that approach right?
10. **The marks.** After you have read the wording, we remove `[DRAFT: pending the lawyer's review of this wording]`
    and the open item 8 in Part D of each notice.

**Not in these texts:** the Garmin Health API (not used), a watch app (a later step), the calorie estimate beyond saying
the body weight stays on the phone, and the kudos and leaderboard rows (another increment).
