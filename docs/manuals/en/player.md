<!--
SPDX-FileCopyrightText: 2026 The Atalaia contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Player manual

For people who play on an Atalaia field. You install the app, check in at the field, take your replicas to the marshals and play. In Portuguese: [Manual de quem joga](../pt/player.md).

> **Not field-ready yet.** Atalaia is pre-alpha. No real phone and no real box has been used on a field so far. Every step below matches what the software shows today. Steps that depend on hardware say **Not yet tested on a field**. Words in *italics* are in the [glossary](https://atalaia-project.link/en/glossary/).

![The app's first screen on a phone: "What will this phone do?" with the cards Game prop, Player, Marshal and Game master](../../../site/img/screens/app-roles-en.png)

## What you need

- An Android phone with Android 8.0 or later, or an iPhone with iOS 15 or later.
- The field's Wi-Fi network. The game does not need the internet. Everything runs on the field.
- Permission for the camera (to read QR codes) and, if you want to share your position, for the location.
- A phone that can vibrate. The player app never makes a sound.

## 1. Install the app

The app is **not in Google Play or the App Store yet**. From v0.9.0 on, every [GitHub release](https://github.com/vakaobr/atalaia-project/releases) has the Android app attached: `atalaia-app-<version>.apk`, with `atalaia-app-<version>.apk.sha256` (its SHA-256 checksum) next to it. The first is [v0.9.0](https://github.com/vakaobr/atalaia-project/releases/tag/v0.9.0) (6 November 2026): `atalaia-app-0.9.0.apk`. The newest is [v0.12.0](https://github.com/vakaobr/atalaia-project/releases/tag/v0.12.0) (12 November 2026): `atalaia-app-0.12.0.apk`, which installs over v0.9.0 or later and keeps your data. The organisers may also give you the file, or you can build it yourself with the [app guide](../../../app/README.md#install-it-on-an-android-phone-from-windows) (a build of your own is debug-signed: see the warning below).

### Android

1. Download `atalaia-app-<version>.apk` from the release page, on the phone or on a computer, and get it onto the phone (USB cable, memory card or a shared folder). It is about 80 MB.
2. Open it in the phone's file manager.
3. If Android asks, allow **Install unknown apps** for that file manager.
4. Tap **Install**, then open **Atalaia**.
5. Allow the permissions the app asks for when you use them: camera, location and notifications.

**Updates.** From v0.9.0 on, the release APKs are all signed with the project's one Android key: download the new release's APK and install it over the old one. Android keeps your settings, your tickets and the fields you trust. The certificate's SHA-256 fingerprint is `9C:35:0D:17:37:D6:C5:35:CD:3E:D1:04:28:8E:65:AD:7D:B4:FA:CE:8E:4E:6F:27:75:3B:7B:7C:38:40:A1:99` (also in [the project's keys](../../community/keys.md#the-android-app)); Android refuses an APK that claims to be Atalaia but is signed with another key.

**Once only: an app from an older file.** Before v0.9.0 the app was given out as `atalaia-debug.apk`, signed with the key of whichever computer built it. Android will not install the release APK over it (*App not installed*, or *conflicts with an existing package*). Uninstall Atalaia once, then install the release APK; after that, updates install in place. Uninstalling deletes what the app keeps: your language and settings, your check-in ticket and the fields you trusted. After installing again, choose your language, scan the field's poster, trust the field and check in again (or ask the marshal for a new ticket). **If this phone is a field's phone controller or a game prop, read the warning in the [Phone controller manual](phone-controller.md#10-updates) or the [Phone prop guide](phone-prop.md#2-set-up-the-phone) first**: those lose more.

### iPhone

The iPhone app has the **Player**, **Marshal** and **Game master** roles only. It differs from Android in these ways:

- It is built on a Mac and installed with a cable. See [the iPhone guide](../../../app/docs/ios-on-a-mac.md). With a free Apple ID the install stops working after **7 days** and must be done again (your settings stay).
- There is **no NFC**. You cannot use or write NFC tags with an iPhone.
- Your position is shared only while Atalaia is open on the screen.
- When you join the field's Wi-Fi, iOS says "no internet". Stay connected. Answer **Allow** when iOS asks about the local network.

Not yet tested on a field: QR scanning, the `atalaia://` links and position sharing on an iPhone.

## 2. Choose your language

The app starts in **Portuguese**, whatever language your phone uses.

1. On the first screen, tap the **gear** icon at the top right. This opens **Settings**.
2. Under **Language**, tap **English** (or **Português**, **Deutsch**, **中文（台灣）**).
3. Under **Look**, you can choose **System**, **Dark** or **Light (sun)**. Light is easier to read in the sun.
4. Go back with the phone's back button.

The boxes on the field show the language the organisers chose for the game, not the one in your app.

## 3. Check in at the field

The organisers put up a **check-in poster** with a QR code. It holds no secret.

1. Join the field's Wi-Fi network. Its name is on the poster. Your phone may say there is no internet. That is fine.
2. Open Atalaia. Tap **Player**.
3. Tap **Check in at the field**.
4. Tap **Scan the poster** and point the camera at the poster's QR code. Without a camera, paste the poster's text (it starts with `atalaia:checkin:`) under **Or paste the poster's text** and tap **Use this text**.
5. The app connects to the field's controller. This takes a few seconds.
6. Read **Your data at** *(the field's name)*. Tap **I have read it, go on**.
7. Fill in the form. At the top it shows the field's name and **Field certificate** with a short code. This is normal.
   - **Game**: pick one if the field has more than one open.
   - **Name or callsign**: up to 32 characters. Only the organisers and marshals see it. Other players do not.
   - **Federation number**: only if the field asks for it. The organisers look at your card at the desk. The app does not check it.
   - **APD membership**: if the field asks for it, pick your APD (or **Not in the list**), type your membership number and its expiry date (YYYY-MM-DD). The app does not check them. **Why the card is checked:** the field has to check your physical membership card at the entrance against what you typed here (a legal duty for fields in Portugal, the field's legitimate interest elsewhere), so your check-in waits until a marshal has compared the two and ticked *card seen*; the number is then erased from the field's controller and only the APD, the expiry, the result and who checked it stay. If it is not valid for the game, the marshal decides. At a field that requires it to register, the registration is refused without a valid membership.
     At a field outside Portugal this reads **Association membership**: pick your association (club, federation or insurance body) instead of an APD; the list is the one for the field's country, and **Not in the list** is always there.
   - **Preferred team**: **Any**, or a team. The organisers decide the final team.
   - **Online registration**: only if you registered on the field's site. See [section 8](#8-your-account-on-the-fields-site).
   - **Replicas you bring**: tick the replicas you saved earlier. You can also do this later ([section 4](#4-declare-your-replicas)).
   - **Share my position with the game during this game**: a separate box, unticked. Tick it only if you want to: your squad or team (as the game allows), the marshals and the game master see your position, and the remote GM only if the field turns that on. If you leave it unticked nothing else changes, and you can stop sharing at any time during the game.
8. Tap **Check in**.

Now you see **My check-in**. It shows:

- the status: **Waiting for confirmation at the organisers' desk.** or **Checked in.** Some fields confirm every check-in by hand. Go to the desk if it stays on "waiting";
- your role (**Player**, **Squad leader**, **VIP**, **Spectator**), your team (and squad) and your player id;
- your replicas and their chrono state.

Later, tap **Player** then **Continue:** *(game name)* to come back to this page.

If the app says something is wrong:

| The app says | What to do |
| --- | --- |
| *The field's controller does not answer. Are you on the field's Wi-Fi?* | Join the Wi-Fi named on the poster. Keep the Wi-Fi on. Try again. |
| *The controller answering is not the poster's …* | **Stop.** Do not go on. Tell the organisers. Someone may be pretending to be the field. |
| *This field was trusted with another certificate …* | Only if the organisers confirm they changed their equipment: tap **Forget this field**, then scan the poster again. |
| *No game is open for check-in at this field.* | The organisers have not created a game yet, or check-in is closed. Ask them. |
| *This check-in is no longer valid: check in again.* | Check in again from **Player › Check in at the field**. |

You do not need a phone to play. Check in at the organisers' desk. They can check you in by hand and give you a player id.

## 4. Declare your replicas

A *chrono* (chronograph) measures how fast your replica shoots. Each field has a limit per replica class. **Declare** the replicas you will use in this game, so the marshals can chrono them.

1. On **My check-in**, tap **Pick the replicas**.
2. Tick each replica you will use. You can pick up to the number the screen says.
3. If your replica is not in the list, tap **Add a replica**. Choose its **Type** (AEG, GBB, HPA, Bolt action, DMR, Sniper, Pistol or Shotgun), its **Class** and, if you want, its **Make and model**. Tap **Save**. The app remembers it for the next games.
4. Tap **Save**. You see **Saved: the organisers and marshals see them now.**
5. Take your replicas to the marshals' chrono point.

The chip next to each replica shows where it is:

| Chip | Meaning |
| --- | --- |
| **not chronographed** | A marshal has not measured it yet. |
| **passed** | It passed. Depending on the field, this counts for the whole day or for this game only. |
| **refused** | It is over the limit. You may not use it. Ask a marshal what to do. |
| **refused today** | It was refused earlier today. |
| **withdrawn** | It was taken out of the list. |

A replica that was already chronographed stays declared. Ask a marshal if you need to change it.

### Put a label on your replica

Once you have saved a replica for a game, two buttons appear under it:

- **Show label**: a big QR code with a code under it (**ATL-** and eight characters). The screen stays on and bright.
- **Share / print label**: a picture for a sticker of 30 × 30 mm. The share sheet opens, where you can pick a printing service or save the picture. **Share / print all labels**, at the bottom of the list, makes A4 sheets with several labels.

Stick the label on the replica. A marshal scans it in the chrono queue to find your replica at once. The label holds only that code, nothing about you. Before you save a replica for a game, the list says the label shows once you have declared it. After a marshal has registered the replica, its label stays the same in the next games at that field.

The class limits in the app come from the project's research. They are **not verified** and they are not the law. The field's organisers and its marshals decide, and a person always decides any penalty. See *[chrono and joules](https://atalaia-project.link/en/glossary/#glossary-chrono)*.

### My replicas: your arsenal on this phone

**Player › My replicas** lists the replicas the app keeps for check-in. Tap one to open its page. You can also add a replica here (**Add a replica**), up to 50.

- **Edit** (the pencil): a **Nickname**, **Notes**, the **Usual BB weight** and the **Weight of the replica** in kg.
- **Take a photo** or **Pick from the gallery**. On Android the phone's camera app opens (the app asks for the camera permission first) or the system's file chooser (no storage permission). The app keeps a smaller copy without the picture's hidden details (such as where it was taken), in its private storage on this phone. **Remove the photo** deletes it.
- **Loadouts**: **Add a loadout** for each way you use the replica, up to 8: a **Name**, what it is **For** (CQB, Outdoor, Milsim or Other), the BB weight, the **Magazines** and the **Gear carried with it** in kg. Tap a loadout to change it; the bin removes it.
- **Energy estimate**: type a **Speed** (fps or m/s), or tap **Use my latest chrono reading** if you are logged in to a field's site (section 8) and a marshal has chronographed this replica there. Pick the **Limits to compare with**. The app shows, for your usual BB and for each loadout, the energy at that speed, and whether it is below, close to or over the limit of the replica's class. **This is an estimate, not a chrono reading: at a field only a marshal's chrono counts.** The speed is kept as measured, so with BBs heavier than the measured ones the figure comes out high. The speed you type is not kept.
- **Remove from my replicas** (the bin at the top) removes the replica, its photo and its loadouts from this phone. What you declared at a field stays there.

The nickname, notes, photo, weights and loadouts stay on this phone. When you declare a replica or register for a game, the field gets only its type, class, and make and model, as before.

## 5. Play

The app **follows** the game. You capture boxes **at the box**, not on the phone.

1. On **My check-in**, tap **Follow the game**. (Without a check-in: **Player**, then **Scan the scoreboard's QR code**, or type the controller's **Address** and **Access code** under **Or type them**, then tap **Connect**. The organisers give you a read-only code. A scoreboard code that names the field's certificate (a phone-controller field) is remembered: next time it is under **Fields remembered**, one tap connects. **Forget this field** removes it, and it goes by itself if the field's certificate changes.)
2. You see:
   - the game's name, its state (**ready**, **running**, **paused**, **ended**) and the time. With a time limit it shows the time **to go**;
   - **You:** your role and team, for example *Player, blue › squad 2*;
   - messages from the organisers (**Game master:** …). They are the last three;
   - **Score**: one card per team. Your team has a thick border. Tap a team card to highlight your team if you have none;
   - **Objectives**: each box and who holds it (**Held by** *(team)* or **Held by nobody**);
   - **Lives**, when the mode counts lives, and eliminated teams;
   - **What happened**: the last 30 events, in words. Boxes and pods coming online, going offline or confirming their setup do not appear, and neither do tag scans, target hits and battery warnings: they mean nothing in the game.
3. If you see **Offline. Reconnecting…**, you are out of Wi-Fi range. The game goes on without you looking. The app reconnects by itself.

![The player's view: the game's name and time to go, two team cards with points, the boxes and who holds them, and what happened](../../../site/img/screens/app-player-en.png)

Points from a box can arrive up to about 15 seconds after they appear on the box's screen.

The app shows **how many positions you can see** but it does not draw a map.

### Capturing a box

A box has big coloured buttons, one per team, a screen and a ring of lights. In *Domination*:

1. Walk up to a box that shows **ZONE · NEUTRAL** or another team's colour.
2. **Hold your team's button.** The screen shows a bar filling. By default you hold for 3 seconds. The organisers can change this. If you let go, the bar empties.
3. When the bar is full, the box shows **ZONE HELD** with your team's name and the ring takes your colour.
4. While your team holds it, your points count up. Another team can take it from you the same way.

![A Field Box playing Domination: a neutral zone, red holds its button and takes it, then blue takes it over, and the final score](../../../site/img/modes/domination-en.gif)

### The Bomb

In *Bomb / Rush* there are attackers and defenders. The organisers say which team is which.

1. Attackers **hold their button** on the bomb box for 5 seconds by default. The bomb is **ARMED** and a countdown starts (5:00 by default).
2. Defenders must **hold their button for 10 seconds** by default before the countdown ends. The box shows **DEFUSED** and the defenders win.
3. If the countdown reaches zero, the box shows **EXPLODED**, the game ends and the attackers win.
4. Some games use **team codes**. Then you type your team's code on the keypad to arm, and another team's code to defuse.

![A Field Box playing Bomb: the bomb ready, red arms it, the countdown runs, blue defuses it](../../../site/img/modes/bomb-en.gif)

### The other modes

Your organisers choose the mode. The [modes page](https://atalaia-project.link/en/modes/) shows each one with an animation. In short:

| Mode | What you do |
| --- | --- |
| Hold-All Domination | Capture boxes as in Domination. A team scores only while it holds **every** box. |
| Last Stand | The defenders start with every box. When they hold only one, a countdown to defeat runs until they retake another. |
| Master and Satellites | Capture satellite boxes. The master box pays more points for every satellite your team holds. |
| Progressive Domination | Only one box can be captured at a time. The app and the boxes tell you which one is **ACTIVE**. Your phone buzzes when a new one starts. |
| Kill Confirmed | Players carry an NFC tag. At a station, your team scans the enemy tags it collected to confirm kills. |
| Respawn and Lives | Hold your tag to the respawn box (or press your team's button) to come back. Each respawn costs a life. |
| Medic Kit | If you are hit, hold your tag to a medic kit and hold its button until you are healed. Each player has a limited number of heals. |
| Hacking Terminal | Solve the puzzle on the terminal's keypad: a code, wires or a sequence. A wrong answer locks it for a short time. |
| Codes | Type a code on a box's keypad to get points, a hint or an unlock. Each code works once. |
| Money Factory | Hold factory boxes. Scan your tag at your team's factory to take money and at a bank box to bank it. |
| VIP / Payload | See [VIP](#vip) below. |

A tag is a sticker, a card or a wristband. A marshal writes yours for each game with your player id (shown on **My check-in**). A tag only works in the game it was written for. Not yet tested on a field.

### Squads and squad leaders

In a big game each team splits into **squads**. The organisers put you in one. You see it as *blue › squad 2*. If you are the **Squad leader**:

- the organisers may send the squad's objectives **to you only**;
- the other members see **Orders for your squad: your squad leader will pass them on**, and their phones buzz twice, briefly;
- if the leader is absent, the organisers can send objectives to every member instead.

### VIP

In *VIP / Payload* one team escorts its **VIP** to an extraction zone. The other teams try to stop them. If you are the VIP:

1. Check in. The organisers set your role to **VIP**.
2. Follow the game and switch on **Share my position** ([section 6](#6-share-your-position-and-the-field-boundary)).
3. Walk to the extraction zone with your team. Your position stays on the controller and your phone. Only "extracted" goes out to everyone.

Not yet tested on a field with real GPS.

### Objectives

In a game with a *scenario*, you see **Scenario objectives**. Each objective says where it is:

- **Starts with the game**, **In progress**;
- **Completed by** *(team)*;
- **Failed**, with the reason: *taken by another team*, *the bomb was defused*, *out of time*, *an earlier objective failed* or *too few lives left*.

An objective can say **For** *(team)* or **For** *(team)***, squad** *(number)*. You only see the objectives meant for you. A hidden objective shows up when the organisers reveal it. Points show as **+10**, for example.

### Deploy: your own notes during a game

When you are checked in at a field and the game is **running**, the app starts your **session** by itself. A **Deploy** card appears in the player view; tap it for the deploy screen. (There is no extra step on game day. Spectators, marshals and the game master get no session.) With no field at all (a game at a field without Atalaia boxes), choose **Player › Deploy with no field**, type a name if you like, and tap **Start the session**.

- **Self-reported entries.** Big buttons for **Hit**, **Respawned** and **Healed**, and smaller ones for **Kill claimed** and **Note** (a line of text, up to 200 characters). Each is saved with the phone's time and the game's time. **Undo the last** works for 10 seconds.
- **Replica and loadout.** Choose one of your replicas from *My replicas*, and one of its loadouts. The names are kept with the session, even if you remove the replica later.
- **What the game recorded.** The game's own events about you (a respawn, a heal, a tag of yours) and your team's, as the boxes and the controller sent them, are saved too, once each, even if the phone loses the Wi-Fi and reconnects. They are drawn differently from your own entries: a **box icon**, a solid bar and the words *Recorded by the game*; your own have a **hand icon**, a dashed frame, italics and the words *Self-reported*.
- **Yours alone.** What you tap **stays on this phone**. It is never sent to the field's controller, never changes the game, and never counts in a score, a ranking or a result. Only what the boxes record counts.
- **The timer.** After you tap **Hit**, a **Timer** card counts down and the phone **vibrates at 10 seconds left and at zero** (when *Vibrate on game events* is on in the settings). It says where its time comes from, and it takes it in this order: the game's own rules (the respawn wait of Respawn and Lives; the Medic Kit's hold time, its wait between heals and the heals you have left; a bleed-out time the game mode sets), then the **field's bleed-out time**, if the organisers set one, then **your own time**, which the card marks as *your setting, not the field's rule*. Tap **Your own time** on the card to change it (1 to 1800 seconds, five minutes to start with). The timer stops by itself when the game records your respawn or your heal, and when you tap **Respawned** or **Healed**; it says which. **It is advice only**: the boxes decide who is out, and the timer sends nothing to the field.
- **The session ends** with the game, or when you tap **End the session**.
- **The phone locked.** On Android the app keeps recording with the screen off, behind a notification (the same one the buzzes and position sharing use). On iPhone the session is recorded **only while the app is on screen** (your own track, below, is the exception, if you switch it on). **Keep the screen on** is a switch you choose; it is off by default.

**Player › My games** lists the games kept on this phone (they are the sessions above): tap one to read it, the bin deletes it. **Keep the sessions** sets how long the phone keeps them: until you delete them (the default), or 30, 90 or 365 days; an older session is deleted from the phone. Nothing is uploaded: sessions are only on this phone.

### Record your own track

Next to **Share my position** there is a separate switch, **Record my track on this phone**. It is **off** unless you turn it on, it is **never ticked for you**, and it is asked **game by game**: it can be turned on only while your session is running, and each new session starts with it off. It works **with or without** sharing your position. (Also with **Deploy with no field**: the switch is on that screen.)

1. Turn the switch on. The app explains what it will do (below) and asks **Start recording**; tap **Cancel** and nothing changes.
2. Allow the **location** when the phone asks. On an iPhone it also asks to keep using the location in the background, and shows its **blue indicator** while it records; **only now**, never before.
3. If the field has Bluetooth beacons and you do not share your position, the app asks, once, whether to listen for them (the same question as for sharing, worded for the track).

What it does:

- Every 10 seconds the phone saves a **point**: the time, the place (latitude, longitude), the accuracy and the altitude from the GPS; indoors, in a field with beacons, **which beacon it hears strongest** and the room, if the field's controller has given it. The floor too, if you said which floor you are on.
- Points are saved **inside the session on your phone**, in the app's private folder, outside any backup. **Nothing is sent to the field's controller, to other players or to the staff.** The track leaves the phone only if **you** press an export or upload button, in the later versions that have them; it is never uploaded by itself.
- Only **between the start and the end of the session**. And only **inside the field's boundary**, when the field has one: a point outside is dropped, so the way to and from the field is never recorded. The app reads the boundary from the controller (a read, nothing written); until it has, it keeps nothing.
- **With the phone locked.** On Android the same notification as for sharing stays on (**Atalaia: recording the track**) and the recording goes on. On an iPhone it goes on in the background, with the blue indicator, **while the switch is on**; without the track switch an iPhone still records only with the app on the screen. Beacons work only with the app on the screen on an iPhone.
- **The field's plan is kept with the game.** When a game starts, and again if the field's plan changes during the game, the phone keeps in the session a copy of the plan you were shown: the floors, the areas, points and the field's boundary that your token could see (for example your team's own areas), without the plan's image and without anyone's position. It is used only to draw your track on it, it is small (usually well under 1 KB, at most about 64 KB), it stays on your phone with the session and it goes with it when you delete it. It is **never** in the GPX or CSV export or in the upload to your account; it appears on the share card only if you tick **Include my track**. A field whose indoor layout is private can ask for this to be turned off in a later version.
- Switch it off at any time: what was recorded stays in the session. **Delete the track** (in the after-action, below) removes it from the session.
- If you leave the screen of a session started with **Deploy with no field**, the recording stops.

### After-action: what the game was like

When a session ends, the deploy screen turns into the **after-action**; later, tap a finished game in **My games** to read it again. It shows:

- **The summary.** The game's name, the field and the mode, **the time you played**, your replica and loadout if you chose one, and **the teams' result**, as the game's final scores (your team in bold). If the game gave no final scores, it says so.
- **Two sets of counts, kept apart.** *Recorded by the game* (respawns, heals received, tags, money: what the boxes and the controller recorded about you and your team) and *Self-reported* (what you tapped: hits, respawns, heals, kills claimed, notes), marked as yours alone. The self-reported counts are never added to the recorded ones.
- **The timeline.** Everything on one time axis, oldest first, the recorded events with the box icon and your own entries with the hand icon, as during the game.
- **Your track**, if you recorded one: the number of points and about how far you went, a **drawing** of the GPS points (north up, start in green, end in red; a pause or a stretch indoors breaks the line), and **Delete the track**, which removes the points from this session on the phone after a confirmation. When the game's session kept the field's plan (see below), the drawing is the track **over that plan**, floor by floor: the areas, the points and the field's boundary as this phone showed them, north up. Without a kept plan (a game recorded before this version, a field with no map, a game started by hand), it is the track alone, and says so. The rooms you passed (by beacon) appear in the timeline. If you recorded and nothing was inside the field's boundary, it says so.
- **A link to your game history**, **only when** a site server you are signed in to already has this game (after the field's controller has synced it). With no site, offline, or a game the server does not have, the link is not shown.

There is no heart rate yet.

### Share and export a game

At the foot of the summary of a **finished** game, **Share and export** has three buttons. Nothing is uploaded: the picture and the files are made on your phone and go only where you send them with the phone's share sheet. The game keeps no copy.

- **Share card** shows a picture (portrait 1080 × 1350, or 1080 × 1920 for stories) with the field's name and logo, the game, the mode, the date, the time you played, the teams' scores and the recorded counts. It never shows a heart rate or anything about another player. The tick **Include my self-reported counts** is off; when you switch it on, they appear apart, in a dashed frame marked *Self-reported*, as your own notes and never as the game's result. The tick **Include my track** (shown only if you recorded one) is **off**; when you switch it on, the card draws the route (over the field's plan kept with the game, when there is one; otherwise on its own), without a map. If you are signed in to a site server and your account has a call sign, the card shows it; the photo is not used. Tap **Share** to choose the app.
- **Export GPX** and **Export CSV** share a file named `atalaia-<date>-<game>.gpx` or `.csv` (the date of the start; nothing that names you). The CSV has one row per timeline entry (`time_utc, game_time_ms, kind, type, team, detail, lat, lon, level, beacon, hr`; `kind` is `recorded` or `self`, so your own entries are never mistaken for the game's); a note you wrote is in `detail`, and a text that a spreadsheet could run as a formula gets a leading apostrophe. The GPX holds the game's name, start and description. If you recorded your track, the GPX has **one track per floor** (indoor beacon points are not GPS and are left out, and the description says so) and the CSV has your positions as `position` rows among the timeline entries, in time order; with no track, the GPX has no route and says so. These buttons and the card's tick below are the only ways the track leaves the phone.

### Upload a game to your account

At the foot of a **finished** game, **My account** can save the game to your account on the field's site server, so that it is there if you change phone. It is optional, and everything else works without it.

- **Upload to my account** sends the summary, the entries you tapped (marked as yours) and the events your phone saw. It works **with no signal**: it says *Waiting to upload* and goes by itself when the site server answers (it tries again after 1, 2, 4 minutes and so on, up to an hour; **Try now** goes at once). If your sign-in ended, it waits until you sign in again. When it is done, the screen says whether the field's own record of the game is already on the site server; if it is not (the controller sends it when it has internet), it says so and the link appears later. Your entries are a private diary: they never count in a score, a statistic or a ranking, and the site's record of the game always comes from the boxes, never from your phone.
- **Upload my track** is a **separate button**, shown only if you recorded a track, and enabled only after the game is on your account. It asks first. Only you see the track on the site server; the field's staff pages never show it, and it stays until you delete it or the field's retention ends (365 days unless the field says otherwise; the screen shows the date). It is the only way a track goes to your account.
- **Remove from my account** deletes the site's copy (and its track) after a confirmation; **Remove my uploaded track** deletes only the track. The copy on your phone is not touched, and deleting a game on the phone does not delete it from your account.
- **Upload my games automatically** (in **My games**) is **off**. If you switch it on, each game that ends is queued for upload by itself; **your track is never sent this way**, only by its own button.

Your account's copy is in your data access and export (a file per track, as GPX and JSON), and is erased with the account.

## 6. Share your position and the field boundary

Sharing your position is optional, and it is the box you ticked or left unticked at check-in (**Share my position with the game during this game**). The switch below is the same choice: switch it on later or off at any time. Your position goes to the field controller only, during the game. The controller decides who may see it: the organisers and marshals, and your squad if the game allows it. If the field has a remote GM signed in on the site server, the remote GM sees it too, while you share it; the site server does not keep it. The organisers see it on their ATAK devices, if they use them. The app draws a map of the field with the positions you may see (see below); the console does not draw players. In *VIP / Payload* the VIP's position is what extracts the team.

1. Check in, then tap **Follow the game**.
2. While the game is **running**, switch on **Share my position**. It says *Only during the game; the controller decides who sees it …*.
3. Allow the location when the phone asks. Choose **While using the app** on an iPhone. On Android 13 or later also allow notifications.
4. A notification **Atalaia: sharing your position** stays on. Switch **Share my position** off to stop. It also stops when the game ends.

While you share, a line under the switch says what is shared: **Sharing by GPS only**, or **Sharing by GPS and beacons** when the field's beacons are in use (below).

**Indoors, if the field has beacons.** Some fields put small Bluetooth beacons in their buildings. If this one does, the app asks first, with **Indoor positions (optional)**: your GPS position is shared either way; the beacons only add the floor and the room indoors. The app listens only for the field's own beacons while you share, and sends only which one is strongest. Tap **Use the beacons** and Android asks for **Bluetooth** (nearby devices) and the **location** (an iPhone asks only for the location). Tap **GPS only** and nothing else changes: the line under the switch says **Sharing by GPS only**. If you refuse the permission, or Bluetooth is off, a note says why, and the line says **Sharing by GPS only** too. Bluetooth has to be switched on.

- Indoors your position becomes the **room**. Under the switch it says **Your position: Lobby (Ground floor)**. The organisers see the room, not a point on the floor.
- The app listens only for the field's beacons and keeps nothing it hears. It listens only while you share, and stops when you stop.
- When you are out of every beacon's range for a few seconds, your GPS position is shared again.
- On an iPhone the beacons work only **while Atalaia is open on the screen**. With the phone locked, or another app in front, your position goes back to GPS and keeps the last floor; open the app again and the beacons go on. The iPhone asks only for the **location** (**While using the app**), not for Bluetooth, and Bluetooth has to be switched on. Not yet tested on a real iPhone.

**Which floor are you on?** If the field has several floors, a row of buttons appears under the switch while you share: the floors' names (for example **Ground**, **Level 1**) and **Not sure**. Your phone cannot tell floors apart, so say it once; it is kept while you play, and it goes with your GPS position so your team sees you on the right floor. Choose **Not sure** if you do not know: nobody guesses it for you. Indoors, the room's beacon gives the floor and the buttons give way to *Your floor comes from the room beacon*.

**The field map.** If the organisers put the field's plan on the controller, a **Field map** card shows it (with their grid over it, if they turned one on: thin lines with letters down the side and numbers along the top, and under the map **Your cell: C4**, so you can say where you are on the radio): the plan, the places the organisers marked for you (safe zones, respawns, car park, first aid, objectives, your team's headquarters), the field's boundary as an outline with the outside dimmed, and the positions you may see: you (a ringed dot), and the others in their team's colour. With several floors, buttons choose the floor shown; it opens on yours. A hollow dot is a player who has not said which floor they are on. Under the map it counts positions that are not on this plan (a beacon the organisers did not place, a position off the plan). A short list under the map names each kind of place. The map shows only what the controller sends you: another team's places and positions are not there. There is no street map, only the plan; a field with no plan shows no card.

If the organisers drew the **field boundary**, the app watches it **on your phone**. Nothing about it is sent to anyone.

- You are warned only if you are a player, a squad leader or a VIP, and only while the game runs.
- Under the switch it says **This phone vibrates if you leave the field's boundary.**
- When you have stayed outside for a moment (more than your GPS accuracy and 10 metres), a red banner shows **Out of bounds. You have left the field's boundary. Go back inside.** The phone gives three long buzzes. It does it again every minute while you stay outside. There is no sound.
- When you are back inside, you get one short buzz.

Not yet tested on a field. GPS can be weak under trees or inside buildings.

## 7. Buzzes on your phone

In **Settings**, **Vibrate on game events** is on by default. The phone buzzes with a pattern, and never with a sound. Your phone's silent settings apply.

On **Android** the buzzes also come **with the app closed or the screen off**, while you have the game open and it is not ended: the app keeps a quiet ongoing notification (**Atalaia: following the game**) so Android lets it run. It goes away when the game ends, when you leave the game page or when you switch **Vibrate on game events** off. It needs no Google services. A spectator has no buzzes, so no notification. On an **iPhone** there is no such notification: the buzzes only play while the game page is open.

| Event | The buzz |
| --- | --- |
| A message from the organisers | One long buzz |
| A box of your team was captured | One short buzz |
| A box of your team was taken, or freed | Two short buzzes |
| The game starts | Three quick ticks |
| The game ends | Two medium buzzes |
| Progressive Domination: a new active box | A long buzz, then a short one |
| New orders for your squad | Two short buzzes |

Several events at once give one buzz. Keep the app open on the game page. Spectators get no buzz. Not yet tested on a field.

## 8. Your account on the field's site

Some fields have a site: a web server where you can have an account. With it you register for a game before the day, see your game history and your chrono checks, and join clubs. All of it is optional: you can always check in at the field without an account.

### Make an account, and the privacy notice

The app can log you in to an account that already exists, or make one with Google, Microsoft or Apple (with the box ticked). With a password, use **Create an account**. The login screen opens from **Player › Online registration** (see [Register for a game in the app](#register-for-a-game-in-the-app)).

On the login screen, **Read the privacy notice** shows the field's notice in the app's language (in another one, and it says which, when the field has no text in yours). On the same screen, **Create an account** (when the field's server takes passwords) asks for a username, an optional email and a password; the social buttons (Google, Microsoft, Apple) make an account on a first login too. Either way you first **open the privacy notice** (the box *I have read the privacy notice* stays closed until you do) and tick it, and tick **I am 16 or older** (no date of birth is asked). The account rests on the contract (you ask for a service: registering for games and keeping your history), not on your consent, so there is nothing to withdraw: you can erase the account whenever you want from the account screen. If you are younger than 16, you do not need an account: you check in at the field without one, under the field's rules for parents or guardians. The app sends the version of the notice it showed you; if the notice changed meanwhile the sign-up is refused and you read the new one first. A server that has not published its privacy notice cannot make accounts yet. After you log in, **Read the privacy notice** is always on the field screen. When the notice changes after the version you were shown (or your account has no record of one), the field screen shows **Read and confirm** at the top: read the text, tick *I have read the privacy notice* and tap **Confirm**. It is information, not a new consent, and nothing is blocked while you have not: you can still use the app, export your data or erase it. If the notice changes while you read, the app shows the new text and asks you to confirm again.

### Register for a game in the app

1. Open the field's game page in a browser. Tap **Register**, then **Open in the Atalaia app**. Or in the app: **Player › Online registration**, paste the page's address and tap **Open**.
2. The app shows the site's name and asks if it is the right one. Tap **This is the site, go on**.
3. Log in with your **Username** and **Password**. If your account has two-step verification, type the 6-digit code. If the site offers them, you can instead tap **Log in with a passkey** (the phone asks for your fingerprint, face or screen lock), or **Log in with Google** (or Microsoft, or Apple): the phone's browser opens, you sign in there and it brings you back to the app. The very first time with Google, Microsoft or Apple, tick the box that agrees to a new account being made; if you forget, the app says so and you try again. Passkeys need Android 14 or newer.
4. Pick the game, fill in the form and tap **Register**.
5. The app keeps your **check-in ticket**. At the field, pick your registration under **Online registration** at **Check in at the field**, or show the ticket's QR code to a marshal with the app or at the check-in desk.

Do not share the ticket, not even a photo of it. Like an NFC tag, it works for whoever holds a copy: they can check in in your place. If someone checked in with your ticket before you arrive, a marshal sees that app check-in when they scan your ticket and can discard it and check you in; your app can then check in with the ticket. If you think a copy got out, tap **Ask for a new ticket** on the registration page: the old one stops working.

From v0.11.0, when you register (or ask for a new ticket) in the app, the app also gives the registration a key that stays on this phone. When you check in with that registration, the app proves to the field controller that it is the phone that registered, and the marshal sees **The app proved it is the phone that registered**; a copy of the ticket on another phone cannot prove it. A ticket you got on the site's web page, or on another phone, has no such key on this phone: the check-in still works, and the marshal sees that the app did not prove it. To give this phone the key, ask for a new ticket in the app. You can change or cancel a registration while it is open: **Change your registration** or **Cancel the registration**. The field erases your registration data 30 days after the game.

### Register in the browser, without the app

On an iPhone without the app, or on a computer, you can do it all on the field's pages:

1. Open the game's page, tap **Register**, then **Register here**.
2. Log in: **Log in with a passkey**, **Continue with Google** (or Microsoft, or Apple), or your username and password if the site takes them (then the 6-digit code, if your account has one). The first time with Google, Microsoft or Apple makes your account: first tap **Read the privacy notice** (the box *I have read the privacy notice* works only after that), tick it, and tick **I am 16 or older**. If one is missing, the page says so next to the boxes and nothing is made. A site that has not published its privacy notice makes no new accounts.
3. Fill in the form: your name or callsign (the name the organisers and marshals see), the team you prefer, your federation or APD membership number if the field asks for it, and the replicas you will use if the game asks (type, class, and make and model if you like). Tap **Register**. The page checks what the app checks, and the field gets the same as from the app.
4. The page shows your **check-in ticket** once: a QR code and its text. Before you leave the page, tap **Print the ticket**, take a screenshot or save the text: the site keeps only a digest and cannot show it again. At the field, show it to a marshal with the app or at the check-in desk: they scan it (or type its text) and the field controller checks you in.

Come back to the same page to see, change or cancel your registration. If you lost the ticket, tap **Ask for a new ticket**: the old one stops working. **Open in the Atalaia app** takes the game to the app if you install it later; the app does not get the page's ticket and asks for a new one, which replaces the page's. After registering, **Add a passkey** lets you log in next time with your face, your fingerprint or the device's PIN (an account with a password adds it on the account page, **Your account**). An account can make only 20 registrations and new tickets an hour. Not yet tested on a real deployment or an iPhone.

### Your login methods

After you log in, tap **Ways to log in to the account** to link or unlink Google, Microsoft or Apple, add, rename or remove passkeys, set, change or remove your password, and turn the authenticator code on or off. The account keeps at least one way to log in, and the app tells you in words when something is refused. An account with a password asks for it at the top of the screen before each change; an account without one asks you to confirm first with an authenticator code, a passkey or the provider, then repeat the action. If a social login opens the phone's browser but never comes back to the app, the site was not set up for the app yet: use the password, and tell the organisers.

### Your player profile: call sign and photo

After you log in, tap **My player profile**. It is optional, and nothing in a game needs it.

- **Call sign**: the name other people see. It is not your username, which stays a private login name. It is 2 to 24 characters (letters and digits of any script, space, `-`, `_` and `.`; no space at the start or the end, no two spaces in a row), and a site server holds only one of each: capitals and small letters count as the same, so *Lobo* and *LOBO* clash. Without a call sign you have no public presence: no kudos received and no leaderboards. If the field's staff removed an offensive call sign, the screen says so until you choose another.
- **Photo**: take one or choose one from the gallery. On an iPhone with iOS 17 or later you can **cut out the background**; it is done on the phone, nothing is sent for it, and if no person is found the photo stays as it is. The photo stays on the phone until you tap **Upload**, after the notice: **a recognisable face is personal data**, and once uploaded the photo is shown to the other accounts on this site server that see your call sign (and to no one else; public pages and leaderboards show call signs, never photos). PNG, JPEG or WebP, up to 1 MiB. You can remove it at any time, and erasing your account deletes it.
- **Kudos and leaderboards**: three switches. Leaderboards need a call sign and are off until you turn them on.

The staff page `/staff/account/profile` (linked from **Account**) does the same in a browser.

### Your stats and achievements

On **My player profile**, two buttons lead to **My stats** and **My achievements**. They are optional too.

- **Stats** are counted by the site server **from what the game recorded**, once a game has ended and the field has synced it: games played, wins, losses and draws, time played, respawns, heals received, tags lost and recovered, VIP extractions, money collected and deposited, chrono passes. **What you note down in a game session on your phone is never counted**, here or in the achievements. The counters keep no game and no event, so they stay until you **reset** them (a button, after a confirmation) or erase your account, longer than the 90 days the game history is kept. A game that ended before a reset is not counted again.
- **Achievements** are earned from those stats by rules written in the open (first game, 10, 50 and 100 games, first win, never respawning in a game that had respawns, and so on). Each shows what is missing and when you earned it. Other signed-in accounts on this site server see the ones you do not **hide**, and only while you have a call sign; they never see your counters.

### Kudos, your inbox and leaderboards

All three are optional, and none of them is needed to play.

- **Kudos**: after a game you played has ended, and once you have uploaded it (**My account** in the after-action view), tap **Give kudos**. You see the players of that game who have a call sign and accept kudos, and tap the thumbs-up next to a name. There is no text to write. You can give one kudos to each player per game, **within 7 days after the game ended**; after that the button says the time is over. Someone who turned kudos off, or has no call sign, is not in the list, and a player without an account never appears. Your **Kudos and leaderboards** switches on **My player profile** turn giving and receiving off. The first kudos you receive earns an achievement.
- **Inbox**: on the field screen, **Inbox** lists kudos you received, achievements you earned and leaderboards you appear on, with a badge for the unread ones; **My kudos** below lists what you gave and received. While the app is open and online it asks the site server **every 15 minutes** and shows a **notification on your phone** for each new item. The first time you open the inbox the phone asks whether the app may show notifications; if you say no, the badge and the inbox still work. There is **no push through Google or Apple**: nothing arrives while the app is closed.
- **Leaderboards**: **Leaderboards** on the field screen lists the boards the field published. A board counts what the field **recorded** in games over a period (never what you noted down) and shows call signs only, never photos. **You appear only if you turned on "Appear on event leaderboards"** on your profile (off by default, and it needs a call sign); the board says how many players chose not to appear. Turn the switch off, or remove your call sign, and your rows disappear at once, even from a board that was frozen. When the games' history is deleted (90 days by default) a board is frozen and kept 365 days.

### Your game history

After you log in, tap **Game history** to see the games you played, newest first. Tap a game for its scores, the winner and your own events. The app keeps nothing: it asks the site each time. The same housekeeping events are left out of a game's list there too.

### Your chrono checks and sharing them

After you log in, **My chrono checks and sharing** (on the field screen) lists every field where your account holds a player id, the field you came from, and any field where you gave a consent. Tap a field to see its records as the marshals signed them, newest first: your replicas, each reading (energy, speed, BB weight, check-in or spot check, passed or failed), any reading over the limit with what the staff decided (a warning, a replica pulled from the game, a ban and until when), and how many readings sent for you the site refused. The app keeps nothing: it asks the site each time. Each field also has a switch, **Share my chrono readings from this field with other fields**. It is off until you turn it on, and turning it on shows the consent text first: tap **I consent** to give it, **Cancel** to leave it off. If two fields both switch sharing on and you consent at each of the two, the other field's staff can see your signed readings (read only). Violations, outcomes and names never cross. Turning the switch off withdraws the consent after a confirmation: this field's readings leave the other fields' view at once, and their controllers drop the copies they took. Each field is a separate consent, and the field's own sharing switch is the organisers'. On a server that hosts several fields, **Chrono sharing between fields** opens the same switch (**Give or withdraw your consent**).

### Chrono sharing between fields

Only on a server that hosts several fields: **Chrono sharing between fields** (on the field screen) links your accounts at two fields, so each field sees the chrono checks you passed at the other (read only). At one field tap **Make a code** (it shows once, works for 15 minutes and once); at the other, type it under **Enter another field's code** and tap **Link**. **Unlink** takes this field's records out of the other fields' view. Sharing also needs your consent at each field and the field's own switch; the screen says whether it is on. A server with a single field does not show this screen. The same is on the site, under **Account**, **Chrono sharing between fields**: it also shows which other fields your account is linked at, and it is where you give or withdraw your consent at this field (tick the box, **Give consent**). If a code is refused, it is wrong, has expired or was already used (or it was made at this same field): make a new one at the other field. If you see "Too many requests", wait the seconds it says: the limit is 10 codes or links an hour.

### Clubs

**Clubs** (on the field screen) lists the clubs your account belongs to. Tap one for its page: its short name, address, colour and description, whether its public page is on, the fields where it plays, and (for members only) its members. **New club** makes one, with a name, a short name (up to 32 characters, how the controllers show its team), an address (lower-case letters, digits and hyphens, fixed once made), an optional description and colour: you become its admin, and its public page stays off until you switch it on. A club's admin can invite an account by its username, as admin or member, change a member's role, remove a member or cancel an invitation, change the club (and its public page) and delete it. **Memberships and invitations** shows your invitations, to **Accept** or **Decline**, and your clubs, to **Leave**. A club always keeps at least one admin: make someone else admin before you leave. The logo and the crest are uploaded on the site's staff pages, not in the app.

## 9. Leave a game and your data

- **Leave the game** in the app (on **My check-in**) erases your name and federation number from this game. Replicas already chronographed stay on record. It is not the **Leave the game** in a box's admin menu, which takes a box out of its game (for box operators).
- The organisers and marshals see your name. It never goes in the game's events, the scoreboard or other players' views.
- The controller erases the APD membership number as soon as a marshal has compared your card (the APD, the expiry and the result stay with the check-in), and the names and federation numbers some days after the game (30 by default).
- Your position is shared only if you ticked the separate box at check-in, and the controller keeps only your latest position, for that game. Your own track, if you record it, is only on your phone, in the session.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| The app is in Portuguese | **Settings** (gear) › **Language** › **English**. |
| **Scan the poster** does nothing, or "There is no camera to read the code." | Allow the camera in the phone's settings, or paste the poster's text. |
| "The access code was refused." | The code is wrong or old. Ask the organisers for the current read-only code. |
| The app says "This is a field's check-in poster. Use it under Player > Check in at the field." | You scanned the poster in the wrong place. Go back and use **Check in at the field**. |
| The game page says **No game is running yet.** | The organisers have not started a game. Wait, or ask. |
| **Offline. Reconnecting…** for a long time | Go back into Wi-Fi range. Keep the field's Wi-Fi on even when it says "no internet". |
| No buzzes | **Settings** › **Vibrate on game events** must be on. On an iPhone keep the app open on the game page; on Android do not leave the game page (the notification says the app is following the game). Check the phone is not on silent. |
| **Share my position** says "No permission for the location." | Allow the location for Atalaia in the phone's settings. |
| **Your position: …** never shows indoors | The field may have no beacons, or you chose **GPS only** (the line under the switch says **Sharing by GPS only**). Check Bluetooth is on and Atalaia may use it (nearby devices and location), then switch **Share my position** off and on. Walk closer to a beacon. |
| My team is not highlighted | You have no team yet, or you are following without a check-in. Tap your team's card. |
| I cannot capture a box with my phone | That is right. You capture boxes at the box, by holding your team's button. |

More help: ask the organisers, or the project's [Discussions](https://github.com/vakaobr/atalaia-project/discussions).
