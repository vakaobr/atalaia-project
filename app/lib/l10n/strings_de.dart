// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// German (strings.dart). Drafted by an AI model on 2026-10-22; to be
/// reviewed by a native-speaking player (docs/translations/status.yaml).
library;

const Map<String, String> deStrings = {
  // Common
  'common.cancel': 'Abbrechen',
  'common.close': 'Schließen',
  'common.clear': 'Text löschen',
  'common.ok': 'OK',
  'common.save': 'Speichern',

  // Home and roles
  'home.choose': 'Was soll dieses Handy machen?',
  'home.no_prop':
      'Dieses Handy kann kein Spielprop sein: Das geht nur mit Android (es '
      'braucht Kiosk-Modus, NFC im Hintergrund und USB).',
  'role.prop': 'Spielprop',
  'role.prop_hint':
      'Dieses Handy arbeitet als Box: Es führt den Spielmodus aus, mit '
      'Team-Tasten auf dem Bildschirm, NFC-Tags und optional einem I/O-Pod.',
  'role.player': 'Spielen',
  'role.player_hint':
      'Das Spiel verfolgen: Zeit, Punkte, Ziele, Leben und Nachrichten der '
      'Spielleitung.',
  'role.marshal': 'Marshal',
  'role.marshal_hint':
      'Chrono beim Check-in und Stichproben, das Replik-Register und die Tags '
      'der Spielenden.',
  'role.gm': 'Spielleitung',
  'role.gm_hint': 'Die GM-Konsole, bereitgestellt vom Feld-Controller.',
  'role.controller': 'Feld-Controller',
  'role.controller_hint':
      'Dieses Handy betreibt das Spiel ohne Raspberry Pi: die Konsole, den '
      'Check-in und die Boxen über einen I/O-Pod.',

  // Settings
  'settings.title': 'Einstellungen',
  'settings.language': 'Sprache',
  'settings.lang_pt': 'Português',
  'settings.lang_en': 'English',
  'settings.lang_de': 'Deutsch',
  'settings.lang_zh-tw': '中文（台灣）',
  'settings.theme': 'Darstellung',
  'settings.theme_system': 'System',
  'settings.theme_dark': 'Dunkel',
  'settings.theme_light': 'Hell (Sonne)',
  'settings.field': 'Spielfeld',
  'settings.join_key': 'Beitrittsschlüssel des Felds',
  'settings.join_key_none':
      'Nicht gesetzt: Ohne ihn kannst du keinem Spiel beitreten.',
  'settings.join_key_set': 'Gesetzt (endet auf …{end})',
  'settings.join_key_hint':
      'Die 64 Hex-Ziffern, die der Feld-Controller mit '
      '"python3 -m atalaia_controller join-key" ausgibt. Sie belegen, dass '
      'eine Beitrittskarte oder ein QR-Code zu diesem Feld gehört.',
  'settings.join_key_bad':
      'Der Beitrittsschlüssel hat 64 Hex-Ziffern (0-9, a-f).',
  'settings.join_key_clear': 'Löschen',
  'settings.pin': 'Admin-PIN',
  'settings.pin_none': 'Keine PIN: Alle können ein Spiel auf diesem Prop pausieren oder beenden.',
  'settings.pin_set':
      'Gesetzt: wird beim Starten, Pausieren, Beenden und Verlassen abgefragt.',
  'settings.pin_hint': '4 bis 8 Ziffern.',
  'settings.pin_remove': 'PIN entfernen',
  'settings.kiosk': 'Kiosk-Modus',
  'settings.kiosk_hint':
      'Während eines Spiels ist das Handy an die App gebunden. Verlässt jemand '
      'sie, warnt die App.',
  'settings.vibrate': 'Bei Spielereignissen vibrieren',
  'settings.vibrate_hint':
      'Ein kurzes Brummen bei einer Nachricht der Spielleitung, wenn eine Box '
      'deines Teams erobert oder verloren wird, wenn das Spiel beginnt oder '
      'endet, wenn bei Progressive Domination die nächste Box aktiv wird und '
      'bei neuen Befehlen (ein Ziel oder die deines Squad-Leads). Kein '
      'Ton. Die Stummschaltung des Handys gilt.',
  'settings.about': 'Über',
  'settings.version': 'Atalaia {version}',
  'settings.core': 'Spielkern {version}',
  'settings.no_core': 'Kein Spielkern auf diesem Handy.',
  'settings.licence': 'Lizenz',
  'settings.licence_text':
      'Freie Software: GPL-3.0 oder neuer, mit der zusätzlichen Erlaubnis für '
      'App-Stores (APP-STORE-PERMISSION.md).',
  'pin.title': 'Admin-PIN',
  'pin.wrong': 'Falsche PIN.',

  // Battery
  'battery.title': 'Akku und Hintergrund',
  'battery.intro':
      'Während eines Spiels kann Android Apps im Hintergrund beenden, um Akku '
      'zu sparen. Damit ein Prop stundenlang durchhält, nimm Atalaia aus der '
      'Akku-Optimierung heraus.',
  'battery.exempt': 'Atalaia ist bereits von der Akku-Optimierung ausgenommen.',
  'battery.not_exempt':
      'Atalaia unterliegt noch der Akku-Optimierung: Android kann die App '
      'während eines Spiels beenden.',
  'battery.request': 'Ausnahme anfordern',
  'battery.open_settings': 'Akku-Einstellungen öffnen',
  'battery.on_samsung_title': 'Samsung',
  'battery.on_samsung':
      'Einstellungen › Akku › Einschränkungen der Hintergrundnutzung: Atalaia '
      'aus den inaktiven Apps nehmen. Dann Einstellungen › Apps › Atalaia › '
      'Akku › Nicht eingeschränkt.',
  'battery.on_xiaomi_title': 'Xiaomi, Redmi, POCO',
  'battery.on_xiaomi':
      'Einstellungen › Akku › App-Akkusparmodus › Atalaia › Keine '
      'Einschränkungen. Unter Sicherheit › Autostart Atalaia einschalten.',
  'battery.on_huawei_title': 'Huawei, Honor',
  'battery.on_huawei':
      'Einstellungen › Akku › App-Start › Atalaia: automatische Verwaltung '
      'ausschalten und die drei Optionen eingeschaltet lassen (automatischer '
      'Start, Start durch andere Apps, Ausführung im Hintergrund).',
  'battery.on_oneplus_title': 'OnePlus, OPPO, realme',
  'battery.on_oneplus':
      'Einstellungen › Akku › Akku-Optimierung › Atalaia › Nicht optimieren. '
      'Bei manchen Modellen auch: Einstellungen › Apps › Atalaia › '
      'Akkunutzung › Hintergrundaktivität zulassen.',
  'battery.on_generic_title': 'Andere Handys',
  'battery.on_generic':
      'Einstellungen › Apps › Atalaia › Akku: „Nicht eingeschränkt" oder '
      '„Nicht optimieren" wählen. Die Namen unterscheiden sich je nach '
      'Hersteller.',

  // Prop
  'prop.intro':
      'Ein neues Spiel nur auf diesem Handy oder eines der Spiele des '
      'Feld-Controllers (mit der Beitrittskarte oder dem QR-Code der '
      'Spielleitung).',
  'prop.new_game': 'Neues Spiel',
  'prop.join': 'Einem Spiel beitreten',
  'prop.capabilities': 'Was dieses Handy hat',
  'prop.start': 'Starten',
  'prop.confirm_start': 'Spiel jetzt starten?',
  'prop.pause': 'Pause',
  'prop.resume': 'Fortsetzen',
  'prop.end': 'Spiel beenden',
  'prop.confirm_end': 'Spiel jetzt beenden?',
  'prop.leave': 'Verlassen',
  'prop.confirm_leave': 'Spiel verlassen?',
  'prop.confirm_leave_body':
      'Das Spiel läuft noch: Dieses Prop zählt dann nicht mehr mit.',
  'prop.log': 'Spielprotokoll',
  'prop.admin': 'Spielleitung',
  'prop.loading': 'Modus wird geladen…',
  'prop.waiting': 'Warten auf den Start',
  'prop.paused': 'PAUSIERT',
  'prop.paused_hint': 'Warte auf die Spielleitung.',
  'prop.ended': 'Spiel vorbei',
  'prop.script_error': 'Der Modus wurde angehalten',
  'prop.tamper':
      'Jemand hat während des Spiels den Kiosk-Modus verlassen. Sag der '
      'Spielleitung Bescheid.',
  'prop.pod_opened':
      'Jemand hat während des Spiels den I/O-Pod geöffnet. Sag der '
      'Spielleitung Bescheid.',
  'prop.pod_reconnecting': 'Die Verbindung zum I/O-Pod ist abgebrochen. Verbinde neu (Versuch {n}) …',
  'prop.pod_refused': 'Ein anderer Pod hat geantwortet, der I/O-Pod ist daher nicht mehr verbunden. Verbinde den Pod im Menü der Spielleitung erneut, oder trenne ihn.',
  'prop.pod_expected':
      'Dieses Spiel erwartet den Pod {name}: Firmware {fw}, {n} Funktionen.',
  'prop.pod_expected_one':
      'Dieses Spiel erwartet den Pod {name}: Firmware {fw}, {n} Funktion.',
  'prop.pod_relink': 'Pod erneut verbinden',
  'prop.pod_unlink': 'I/O-Pod trennen',
  'prop.hold': 'Gedrückt halten\n{team}',
  'prop.nfc_hint': 'Halte den Tag an die Rückseite des Handys.',
  'prop.keypad': 'Tastenfeld',
  'prop.keypad_hide': 'Tastenfeld ausblenden',
  'prop.phase_loading': 'wird geladen',
  'prop.phase_ready': 'startbereit',
  'prop.phase_running': 'läuft',
  'prop.phase_paused': 'pausiert',
  'prop.phase_ended': 'beendet',
  'prop.phase_halted': 'durch einen Fehler angehalten',
  'prop.phase_failed': 'nicht gestartet',
  'prop.notification_title': 'Atalaia: {mode}',
  'prop.notification_running': 'Spiel läuft',
  'prop.notification_left': 'noch {time}',

  // Setup
  'setup.title': 'Neues Spiel',
  'setup.joined': 'Spiel des Controllers',
  'setup.join_info':
      'Spiel {game}, dieses Prop ist Knoten {node}, Kanal {mhz} MHz.',
  'setup.mode': 'Spielmodus',
  'setup.with': 'Mit {mode}',
  'setup.role': 'Rolle im Modus',
  'setup.teams': 'Teams',
  'setup.params': 'Parameter des Modus',
  'setup.any_team': 'Alle Teams',
  'setup.length': 'Dauer',
  'setup.minutes': 'Minuten',
  'setup.minutes_hint': '0 = kein Limit. Danach endet das Spiel von selbst.',
  'setup.prepare': 'Spiel vorbereiten',
  'setup.missing':
      'Diesem Handy fehlt: {caps}. Verbinde einen I/O-Pod, der das hat.',
  'setup.needs_controller':
      'Dieser Modus zählt Punkte über mehrere Boxen mit dem Feld-Controller. '
      'Allein übernimmt dieses Prop nur seinen eigenen Teil.',
  'setup.unknown_mode': 'Dieses Prop hat den Modus dieses Spiels nicht.',
  'setup.unknown_role': 'Der Modus dieses Spiels hat diese Rolle nicht.',

  // Join
  'join.intro':
      'Scanne den Beitritts-QR-Code in der GM-Konsole, halte die '
      'Beitrittskarte an das Handy oder füge den Text atalaia:join:… ein.',
  'join.scan': 'QR-Code scannen',
  'join.scan_hint': 'Richte die Kamera auf den Beitritts-QR-Code.',
  'join.card': 'Beitrittskarte (NFC)',
  'join.card_ready': 'Halte die Karte an die Rückseite des Handys.',
  'join.text': 'Beitrittstext',
  'join.use_text': 'Diesen Text verwenden',
  'join.warning':
      'Karte und Code enthalten den Spielschlüssel: Zeig sie nur den Leuten, '
      'die das Feld aufbauen.',
  'join.no_key':
      'Setze zuerst den Beitrittsschlüssel des Felds in den Einstellungen.',
  'join.no_camera': 'Es gibt keine Kamera, um den Code zu lesen.',
  'join.bad_text': 'Das ist kein gültiger Beitrittscode.',
  'join.not_a_card': 'Diese Karte enthält keine Beitrittsdaten.',
  'join.other_field':
      'Dieser Code gehört zu einem anderen Feld (der Beitrittsschlüssel passt '
      'nicht).',
  'join.bad_body': 'Die Beitrittsdaten sind beschädigt.',
  'join.for_controller':
      'Dieser Code ist für einen Standby-Controller, nicht für ein Prop.',
  'nfc.off': 'NFC ist aus: Schalte es in den Einstellungen des Handys ein.',
  'nfc.none': 'Dieses Handy hat kein NFC.',

  // I/O pod
  'pod.title': 'I/O-Pod',
  'pod.intro':
      'Ein I/O-Pod leiht dem Handy große Tasten, Lichter, eine Sirene, einen '
      'NFC-Leser und LoRa-Funk, über USB (bevorzugt) oder Bluetooth.',
  'pod.none': 'Kein Pod verbunden: Das Spiel nutzt nur das Handy.',
  'pod.link': 'Pod verbinden',
  'pod.find': 'Pods suchen',
  'pod.found_none': 'Kein Pod gefunden.',
  'pod.linked': 'Pod über {kind} verbunden: Firmware {fw}, {n} Funktionen.',
  'pod.linked_one': 'Pod über {kind} verbunden: Firmware {fw}, {n} Funktion.',
  'pod.open_failed': 'Die Verbindung zum Pod ließ sich nicht öffnen.',
  'pod.no_ident': 'Der Pod hat nicht geantwortet.',
  'pod.pair_hint': 'Koppeln: Der Pod zeigt auf seinem Display einen 6-stelligen Code. Gib ihn ein, wenn Android danach fragt.',
  'pod.wrong_passkey': 'Koppeln fehlgeschlagen: Der Code stimmte nicht, oder das Koppeln wurde abgebrochen. Verbinde den Pod erneut und gib die 6 Ziffern von seinem Display ein.',
  'pod.pair_timeout': 'Das Koppeln hat zu lange gedauert. Verbinde den Pod erneut und gib den Code innerhalb von 30 Sekunden ein.',
  'pod.repair': 'Dieser Pod muss neu gekoppelt werden (er wurde ohne Code gekoppelt, oder seine Kopplungen wurden gelöscht). Die App hat die alte Kopplung vergessen: Gib den neuen Code von seinem Display ein.',
  'pod.repair_manual': 'Dieser Pod muss neu gekoppelt werden. Entferne ihn in den Bluetooth-Einstellungen von Android, verbinde ihn dann erneut und gib den Code von seinem Display ein.',
  'pod.reconnecting':
      'Die Verbindung zum Pod ist abgebrochen. Verbinde neu (Versuch {n}) …',
  'pod.refused':
      'Ein anderer Pod hat geantwortet, die Verbindung wurde daher nicht wiederhergestellt. '
      'Verbinde einen Pod erneut.',
  'pod.relink':
      'Die App konnte den Pod nicht von selbst wieder verbinden. {why}',
  'pod.unlink': 'Pod trennen',

  // Capabilities
  'cap.team_input': 'Team-Tasten',
  'cap.keypad': 'Tastenfeld',
  'cap.display': 'Bildschirm',
  'cap.team_display': 'Teamfarbe',
  'cap.led': 'Lichter',
  'cap.audio': 'Ton',
  'cap.haptic': 'Vibration',
  'cap.nfc': 'NFC',
  'cap.gps': 'GPS',
  'cap.imu': 'Beschleunigungssensor',
  'cap.qr_scanner': 'QR-Leser',
  'cap.button': 'Tasten',
  'cap.lora': 'LoRa-Funk',

  // Teams
  'team.red': 'Rot',
  'team.blue': 'Blau',
  'team.green': 'Grün',
  'team.yellow': 'Gelb',
  'team.orange': 'Orange',
  'team.purple': 'Lila',

  // Player
  'player.intro':
      'Verbinde dich mit dem Feld-Controller: Scanne den QR-Code der '
      'Anzeigetafel oder gib die Adresse und den Zugangscode der Spielleitung '
      'ein.',
  'player.scan': 'QR-Code der Anzeigetafel scannen',
  'player.scan_hint': 'Richte die Kamera auf den QR-Code der Anzeigetafel.',
  'player.by_hand': 'Oder eintippen',
  'player.address': 'Adresse des Controllers',
  'player.code': 'Zugangscode',
  'player.connect': 'Verbinden',
  'code.is_poster':
      'Das ist das Check-in-Plakat eines Felds. Nutze es unter Spielen > Am '
      'Feld einchecken.',
  'code.is_join_card':
      'Das ist ein Beitrittscode für ein Spielprop. Nutze ihn unter Spielprop '
      '> Einem Spiel beitreten.',
  'code.is_site_link':
      'Das ist ein Link zur Online-Anmeldung eines Felds. Nutze ihn unter '
      'Spielen > Online-Anmeldung.',
  'code.is_scoreboard':
      'Das ist der Link zur Anzeigetafel eines Spiels. Nutze ihn unter '
      'Spielen > Ein Spiel ohne Check-in verfolgen.',
  'code.is_ticket':
      'Das ist das Check-in-Ticket einer Anmeldung. Zeig es Marshals '
      '(Marshal > Ticket einchecken) oder am Check-in-Tisch; um in der App '
      'einzuchecken, scanne das Plakat des Felds.',
  'player.bad_link': 'Adresse oder Zugangscode fehlt.',
  'player.link_unreachable':
      'Der Controller antwortet nicht. Bist du im WLAN des Felds?',
  'player.link_mismatch': 'Der antwortende Controller ist nicht der, für den dieser Code gemacht wurde. Mach nicht weiter und sag der Orga Bescheid.',
  'player.link_not_controller':
      'Unter dieser Adresse antwortet kein Feld-Controller.',
  'player.connecting': 'Verbindung zum Feld-Controller…',
  'player.offline': 'Offline. Verbindung wird wiederhergestellt…',
  'player.denied': 'Der Zugangscode wurde abgelehnt.',
  'player.no_game': 'Es läuft noch kein Spiel.',
  'player.left': 'verbleibend',
  'player.score': 'Punkte',
  'player.my_team': 'dein Team',
  'player.pick_team': 'Tippe auf dein Team, um es hervorzuheben.',
  'player.eliminated': 'ausgeschieden',
  'player.lives_left': '{n} Leben',
  'player.lives_left_one': '{n} Leben',
  'player.objectives': 'Ziele',
  'player.node': 'Box {n}',
  'player.held_by': 'Gehalten von Team {team}',
  'player.held_by_none': 'Von niemandem gehalten',
  'player.active_box': 'Aktive Box: {zone}',
  'player.active_box_tag': 'AKTIV',
  'player.scenario': 'Szenario-Ziele',
  'player.objective_waiting': 'Beginnt mit dem Spiel',
  'player.objective_active': 'Läuft',
  'player.objective_done': 'Erfüllt von Team {team}',
  'player.objective_done_no_team': 'Erfüllt',
  'player.objective_failed': 'Gescheitert',
  'player.objective_failed_captured':
      'Gescheitert: von einem anderen Team genommen',
  'player.objective_failed_defused': 'Gescheitert: Die Bombe wurde entschärft',
  'player.objective_failed_time': 'Gescheitert: Zeit abgelaufen',
  'player.objective_failed_blocked':
      'Gescheitert: Ein früheres Ziel ist gescheitert',
  'player.objective_failed_lives': 'Gescheitert: zu wenige Leben übrig',
  'player.objective_for_team': 'Für Team {team}',
  'player.objective_for_squad': 'Für Team {team}, Squad {squad}',
  'player.objective_points': '+{n}',
  'player.lives': 'Leben',
  'player.events': 'Was passiert ist',
  'player.no_events': 'Noch nichts.',
  'player.message': 'Spielleitung: {text}',
  'player.ended': 'Das Spiel ist vorbei.',
  'player.tie': 'Unentschieden',
  'player.winner': 'Team {team} gewinnt',
  'state.ready': 'bereit',
  'state.running': 'läuft',
  'state.paused': 'pausiert',
  'state.ended': 'beendet',

  // Events
  'event.game.start': 'Das Spiel hat begonnen',
  'event.game.pause': 'Spiel pausiert',
  'event.game.resume': 'Das Spiel geht weiter',
  'event.game.end': 'Das Spiel ist zu Ende',
  'event.zone.captured': 'Team {team} hat {zone} eingenommen',
  'event.zone.neutralized': '{zone} ist frei',
  'event.bomb.armed': 'Bombe scharf gemacht von Team {team} ({fuse} s)',
  'event.bomb.defused': 'Bombe entschärft von Team {team}',
  'event.bomb.exploded': 'Die Bombe ist hochgegangen',
  'event.bomb.reset': 'Die Bombe wurde zurückgesetzt',
  'event.score.delta': 'Punkte für Team {team}: {amount}',
  'event.code.used': 'Team {team} hat einen Code benutzt',
  'event.player.respawn': '{player} ist wieder drin ({lives} Leben)',
  'event.player.respawn_one': '{player} ist wieder drin ({lives} Leben)',
  'event.player.checkin': '{player} hat eingecheckt',
  'event.kill.confirmed': 'Kill bestätigt von Team {team} ({player})',
  'event.kill.denied': 'Team {team} hat den Tag von {player} zurückgeholt',
  'event.team.eliminated': 'Team {team} hat keine Leben mehr',
  'event.holdall.scoring_start': 'Team {team} hält alle Zonen',
  'event.holdall.scoring_stop': 'Team {team} hat eine Zone verloren',
  'event.laststand.countdown_start': 'Last Stand: Der Countdown läuft',
  'event.laststand.countdown_cancel': 'Last Stand: Countdown abgebrochen',
  'event.laststand.defeated': 'Last Stand: Die Verteidigung ist gefallen',
  'event.gm.message': 'Spielleitung: {text}',
  'event.visibility.granted': 'Team {team} sieht das Spielfeld',
  'event.chrono.violation': 'Eine Replik über dem Limit',
  'event.node.tamper': 'Jemand hat an einer Box manipuliert ({reason})',
  'event.medic.heal':
      '{player} wurde geheilt (Heilungen im Kit übrig: {remaining})',
  'event.medic.empty': 'Ein Medic-Kit ist leer',
  'event.hacking.solved': 'Team {team} hat ein Terminal gehackt',
  'event.hacking.solved.no_team': 'Ein Terminal wurde gehackt',
  'event.vip.extracted': 'Team {team} hat die Extraktionszone erreicht',
  'event.money.collected': '{player} hat {amount} Geld eingesammelt',
  'event.money.deposited': '{player} hat {amount} für Team {team} eingezahlt',
  'event.progressive.activated': 'Box {zone} ist jetzt aktiv (Nr. {step}): nur sie kann eingenommen werden',
  'event.progressive.completed':
      'Team {team} hat Box {zone} abgeschlossen (Nr. {step})',
  'event.scenario.started': 'Das Szenario hat begonnen',
  'event.scenario.objective.completed': 'Team {team} hat ein Ziel erfüllt',
  'event.scenario.objective.completed.no_team': 'Ein Ziel wurde erfüllt',
  'event.scenario.objective.failed':
      'Team {team} ist an einem Ziel gescheitert',
  'event.scenario.objective.failed.no_team': 'Ein Ziel ist gescheitert',
  'event.scenario.objective.revealed': 'Ein neues Ziel für Team {team}',
  'event.scenario.objective.revealed.no_team': 'Ein neues Ziel',
  'event.scenario.objective.completed.named':
      'Team {team} erfüllt: {objective}',
  'event.scenario.objective.completed.named.no_team': 'Erfüllt: {objective}',
  'event.scenario.objective.failed.named':
      'Team {team} gescheitert: {objective}',
  'event.scenario.objective.failed.named.no_team': 'Gescheitert: {objective}',
  'event.scenario.objective.revealed.named':
      'Ein neues Ziel für Team {team}: {objective}',
  'event.scenario.objective.revealed.named.no_team':
      'Ein neues Ziel: {objective}',
  'event.scenario.objective.revealed.leader':
      'Dein Squad-Lead hat neue Befehle',
  'player.leader_orders':
      'Befehle für dein Squad: Dein Squad-Lead gibt sie weiter',

  // GM
  'gm.intro':
      'Die GM-Konsole des Feld-Controllers. Gib die Adresse des Controllers '
      'ein; die Konsole fragt nach dem Zugangscode.',
  'gm.address': 'Adresse der Konsole',
  'gm.open': 'Konsole öffnen',
  'gm.bad_url': 'Diese Adresse funktioniert nicht.',
  'gm.change': 'Adresse ändern',

  // Marshal
  'marshal.no_identity':
      'Um Messwerte aufzuzeichnen, muss der Controller des Felds dich als '
      'Marshal bestätigen: Check-in am Feld mit dem Plakat, dann nimmt die '
      'Orga dich in ihre Liste auf. Name und ID kommen aus dieser Liste, der '
      'Signaturschlüssel wird automatisch erstellt.',
  'marshal.identity': 'Wer du bist',
  'marshal.name': 'Name des Marshals',
  'marshal.id': 'ID des Marshals',
  'marshal.field_id': 'ID des Felds',
  'marshal.chrono_id': 'ID des Chronos',
  'marshal.key': 'Signaturschlüssel',
  'marshal.no_key': 'Noch kein Schlüssel: Messwerte müssen signiert sein.',
  'marshal.key_id': 'Öffentlicher Schlüssel {id}…',
  'marshal.new_key': 'Neuer Schlüssel',
  'marshal.new_key_body':
      'Alte Messwerte bleiben mit dem alten Schlüssel signiert; neue werden '
      'mit dem neuen Schlüssel signiert.',
  'marshal.records': 'Gespeicherte Messwerte',
  'marshal.readings':
      '{n} Messwerte auf diesem Handy. Sie werden 365 Tage aufbewahrt und dann '
      'gelöscht.',
  'marshal.readings_one': '{n} Messwert auf diesem Handy. Er wird 365 Tage aufbewahrt und dann gelöscht.',
  'marshal.erase': 'Messwerte einer Person löschen',
  'marshal.erase_do': 'Löschen',
  'marshal.checking': 'Frage den Feld-Controller …',
  'marshal.you_are': 'Du bist Marshal {id} ({name})',
  'marshal.id_from_gm': 'ID und Name stammen aus der Marshal-Liste der Spielleitung; der Feld-Controller hat sie bestätigt.',
  'marshal.not_listed': 'Der Feld-Controller hat dich nicht auf seiner Marshal-Liste. Bitte die Spielleitung, dich als Marshal einzutragen.',
  'marshal.revoked': 'Die Spielleitung hat dich von der Marshal-Liste genommen; dieses Handy ist hier kein Marshal mehr. Die {n} noch nicht gesendeten Serien bleiben auf diesem Handy und können gesendet werden, wenn die Spielleitung dich wieder einträgt.',
  'marshal.revoked_one': 'Die Spielleitung hat dich von der Marshal-Liste genommen; dieses Handy ist hier kein Marshal mehr. Die {n} noch nicht gesendete Serie bleibt auf diesem Handy und kann gesendet werden, wenn die Spielleitung dich wieder einträgt.',
  'marshal.offline_never': 'Der Feld-Controller ist nicht erreichbar, und dieses Handy wurde hier noch nicht als Marshal bestätigt. Verbinde dich einmal mit dem Netz des Felds und frag erneut.',
  'marshal.offline_expired': 'Der Feld-Controller ist nicht erreichbar, und seine Bestätigung vom {at} ist abgelaufen. Verbinde dich mit dem Netz des Felds und frag erneut.',
  'marshal.offline_ok': 'Offline: Der Feld-Controller hat dich am {at} als Marshal {id} bestätigt. Das gilt bis {until}; danach verbinde dich mit dem Netz des Felds, um erneut zu bestätigen.',
  'marshal.retry': 'Erneut fragen',
  'marshal.expired_now': 'Die Bestätigung des Feld-Controllers ist abgelaufen: Frag erneut, bevor du aufzeichnest.',

  // Chrono
  'chrono.title': 'Chrono',
  'chrono.hint': 'Check-in und Stichproben, gegen das Limit des Felds.',
  'chrono.template': 'Limits des Felds',
  'chrono.template_set': 'Vom Controller des Felds festgelegt.',
  'chrono.template_local':
      'Der Controller des Felds urteilt mit seiner eigenen Liste, und sein '
      'Urteil zählt. Diese Liste dient nur der Vorschau auf diesem Handy.',
  'chrono.template_unknown':
      'Der Controller des Felds nutzt die Limits „{name}", die diese App '
      'nicht hat. Sein Urteil zählt; die Werte hier sind nur ein Anhaltspunkt.',
  'limits.portugal': 'Portugal',
  'limits.uk': 'Vereinigtes Königreich',
  'limits.germany': 'Deutschland',
  'limits.generic_cqb': 'Allgemein CQB',
  'replica.class_rifle': 'Gewehr',
  'replica.class_dmr': 'DMR',
  'replica.class_sniper': 'Sniper',
  'replica.class_cqb': 'CQB',
  'replica.class_semi': 'Halbautomat',
  'chrono.unverified':
      'Die Limits „{name}" sind nicht geprüft: Sie stammen aus der Recherche '
      'des Projekts, nicht aus einer offiziellen Quelle. Prüfe sie vor dem '
      'Einsatz gegen die aktuellen Regeln.',
  'chrono.checkin': 'Check-in',
  'chrono.spotcheck': 'Stichprobe',
  'chrono.replica': 'Replik',
  'chrono.replica_nfc': 'Oder halte den Tag der Replik an das Handy.',
  'chrono.unknown_tag': 'Dieser Tag ist nicht im Replik-Register.',
  'chrono.no_class': 'Die Limits des Felds haben keine Klasse „{class}".',
  'chrono.limit': 'Limit: {j} J ({fps} fps mit 0,20 g)',
  'chrono.bb': 'BB-Gewicht',
  'chrono.velocity': 'Geschwindigkeit',
  'chrono.energy': 'Energie: {j} J',
  'chrono.record': 'Schuss aufzeichnen',
  'chrono.new_series': 'Neue Serie',
  'chrono.pass': 'OK',
  'chrono.warn': 'WARNUNG',
  'chrono.fail': 'DURCHGEFALLEN',
  'chrono.highest': 'Höchstwert: {j} J · Limit {limit} J',
  'chrono.vs_checkin': 'Beim Check-in: {j} J (+{pct} % Toleranz)',

  // Replicas
  'replica.title': 'Replik-Register',
  'replica.add': 'Replik registrieren',
  'replica.none': 'Noch keine Repliken registriert.',
  'replica.count': '{n} Repliken registriert',
  'replica.count_one': '{n} Replik registriert',
  'replica.owner': 'ID der spielenden Person',
  'replica.type': 'Typ',
  'replica.class': 'Klasse',
  'replica.model': 'Hersteller und Modell',
  'replica.tag': 'Tag der Replik',
  'replica.tap_tag':
      'Halte den NFC-Tag der Replik an das Handy oder scanne ihr QR-Etikett.',
  'replica.tag_read': 'Tag: {uid}',
  'replica.scan': 'QR-Etikett scannen',
  'replica.scan_hint': 'Richte die Kamera auf das QR-Etikett der Replik.',
  'replica.needs_tag': 'Klasse oder Tag der Replik fehlt.',
  'replica.type_aeg': 'AEG',
  'replica.type_gbb': 'GBB',
  'replica.type_hpa': 'HPA',
  'replica.type_bolt_action': 'Repetierer',
  'replica.type_dmr': 'DMR',
  'replica.type_sniper': 'Sniper',
  'replica.type_pistol': 'Pistole',
  'replica.type_shotgun': 'Shotgun',

  // Das gedruckte Ticket einer Anmeldung, von Marshals angenommen (TKT-1)
  'ticket.title': 'Ticket einchecken',
  'ticket.hint': 'Scanne oder tippe das Check-in-Ticket einer Anmeldung.',
  'ticket.intro':
      'Wer sich online angemeldet hat, bringt ein Check-in-Ticket mit: einen '
      'QR-Code auf Papier oder auf einem Bildschirm, mit dem Text darunter. '
      'Scanne ihn oder tippe den Text, und der Feldcontroller checkt die '
      'Person ein. Sei im WLAN des Felds.',
  'ticket.for_game': 'Spiel: {game}',
  'ticket.scan': 'Ticket scannen',
  'ticket.scan_hint': 'Richte die Kamera auf den QR-Code des Tickets',
  'ticket.text': 'Der Text des Tickets',
  'ticket.text_hint': 'atalaia:ticket:… wie unter dem QR-Code',
  'ticket.submit': 'Einchecken',
  'ticket.sending': 'Frage den Feldcontroller…',
  'ticket.no_camera':
      'Dieses Handy kann keine QR-Codes scannen: Tippe den Text des Tickets.',
  'ticket.done': '{name} ist eingecheckt.',
  'ticket.pending':
      '{name} steht auf der Liste und wartet auf die Ausweisprüfung: Sieh dir '
      'den Verbandsausweis an und tippe "Ausweis gesehen, stimmt" in Repliken '
      'zum Chronen.',
  'ticket.confirmed':
      '{name} hat auf eine Bestätigung der Orga gewartet: Jetzt bestätigt '
      'und eingecheckt.',
  'ticket.already': '{name} war schon eingecheckt: Nichts geändert.',
  'ticket.already_pending':
      '{name} ist schon da und wartet auf die Ausweisprüfung: Siehe Repliken '
      'zum Chronen.',
  'ticket.not_newest':
      'Das ist nicht das neueste Ticket dieser Anmeldung: Es wurde ein neues '
      'gemacht, und dieses gilt nicht mehr. Frag nach dem neuen Ticket oder '
      'nach dem Namen am Check-in-Tisch.',
  'ticket.not_listed':
      'Die Anmeldung dieses Tickets steht nicht auf der Liste dieses Spiels '
      '(ein anderes Spiel, oder die Liste der Website ist noch nicht da). Frag '
      'die Orga.',
  'ticket.bad': 'Das ist kein Check-in-Ticket, oder es wurde falsch getippt.',
  'ticket.ended':
      'Das Spiel ist beendet: Tickets werden nicht mehr angenommen.',
  'ticket.too_many':
      'Zu viele Tickets in einer Minute: Warte kurz und versuch es nochmal.',
  'ticket.offline':
      'Der Feldcontroller ist nicht erreichbar: Verbinde dich mit dem WLAN '
      'des Felds und versuch es nochmal.',
  'ticket.session': 'Dein Check-in ist abgelaufen: Check erneut ein.',
  'ticket.refused': 'Der Feldcontroller hat das Ticket abgelehnt: {error}',
  'ticket.recent': 'Gerade angenommen',
  'ticket.app_checkin_title': 'Ein App-Check-in wartet auf dieses Ticket',
  'ticket.app_checkin_body':
      'Jemand hat sich um {time} in der App als "{app_name}" eingecheckt und '
      'wartet auf eine Bestätigung der Orga. Das Ticket gehört zu '
      '"{roster_name}" auf der Liste des Spiels. Bestätige nur, wenn die '
      'Person vor dir die ist, die sich mit diesem Handy eingecheckt hat.',
  'ticket.app_bound':
      'Die App hat nachgewiesen, dass es das Handy ist, mit dem die Anmeldung '
      'für dieses Spiel gemacht wurde.',
  'ticket.app_unbound':
      'Die App hat nicht nachgewiesen, dass es das Handy der Anmeldung ist: '
      'es kann eine Kopie des Tickets sein (oder eine ältere App oder eine '
      'Anmeldung im Web).',
  'ticket.app_checkin_confirm': 'Das ist die Person: App-Check-in bestätigen',
  'ticket.app_checkin_discard':
      'Nicht die Person: App-Check-in verwerfen und die Person mit dem Ticket '
      'einchecken',
  'ticket.membership_title': 'Die Mitgliedschaft reicht nicht',
  'ticket.membership_body':
      '{verdict}. Checke trotzdem nur ein, wenn das Feld es erlaubt: Die '
      'Ausnahme wird festgehalten.',
  'ticket.membership_override': 'Trotzdem einchecken (Ausnahme)',
  'ticket.decision_cancelled': 'Nichts geändert.',
  'ticket.unknown_name': '(kein Name)',
  'ticket.discarded':
      'Der App-Check-in wurde verworfen: {name}, die Person mit dem Ticket, '
      'ist eingecheckt. Ihre eigene App kann mit dem Ticket einchecken.',
  'ticket.discarded_pending':
      'Der App-Check-in wurde verworfen: {name}, die Person mit dem Ticket, '
      'wartet auf die Ausweisprüfung: Siehe Repliken zum Chronen.',

  // Tags
  'tags.title': 'Tags der Spielenden',
  'tags.hint': 'Die signierten NFC-Tags für ein Spiel schreiben.',
  'tags.intro':
      'Tags werden vom Feldcontroller signiert, der den Schlüssel des Spiels '
      'verwahrt: Du brauchst nie den Beitrittsschlüssel des Felds. Sei im '
      'WLAN des Felds, tippe eine spielende Person ein und halte einen '
      'leeren Tag ans Handy.',
  'tags.for_game': 'Spiel: {game}',
  'tags.loading': 'Frage den Feldcontroller…',
  'tags.offline':
      'Der Feldcontroller ist nicht erreichbar: Verbinde dich mit dem WLAN '
      'des Felds und versuch es nochmal.',
  'tags.not_marshal':
      'Der Feldcontroller sagt, du bist hier kein Marshal: Frag die '
      'Spielleitung.',
  'tags.session': 'Dein Check-in ist abgelaufen: Check erneut ein.',
  'tags.no_key':
      'Das Spiel läuft nicht auf dem Controller (es ist beendet oder hat '
      'seinen Schlüssel verloren), also kann er keine Tags signieren.',
  'tags.refused': 'Der Feldcontroller hat den Tag abgelehnt: {error}',
  'tags.bad_answer':
      'Die Antwort des Controllers ist kein gültiger Tag für diese Person.',
  'tags.player': 'ID der spielenden Person',
  'tags.player_hint': 'Buchstaben, Ziffern, - _ und . (bis zu 32), z. B. p-17',
  'tags.bad_player': 'Die ID hat 1 bis 32 Buchstaben, Ziffern, -, _ oder .',
  'tags.no_team': 'Kein Team',
  'tags.write': 'Tag schreiben',
  'tags.hold': 'Halte den Tag an die Rückseite des Handys…',
  'tags.written': 'Gerade geschrieben',
  'tags.write_not_ndef': 'Dieser Tag nimmt keine NDEF-Daten an.',
  'tags.write_read_only': 'Dieser Tag ist gesperrt.',
  'tags.write_too_small': 'Der Tag ist zu klein.',
  'tags.write_io':
      'Schreiben fehlgeschlagen: Halte den Tag still und versuch es nochmal.',
  'tags.write_unavailable': 'Dieses Handy kann keine NFC-Tags schreiben.',

  // Field check-in, replicas to chrono, positions (plan phase E)
  'checkin.title': 'Am Feld einchecken',
  'checkin.intro': 'Scanne das Check-in-Plakat des Felds mit der Kamera (oder füge seinen Text ein). Das Handy erreicht den Controller des Felds über das WLAN des Felds; Internet ist nicht nötig.',
  'checkin.scan': 'Plakat scannen',
  'checkin.scan_hint': 'Richte die Kamera auf den QR-Code des Check-in-Plakats',
  'checkin.by_text': 'Oder füge den Text des Plakats ein',
  'checkin.text_hint': 'atalaia:checkin:…',
  'checkin.use_text': 'Diesen Text verwenden',
  'checkin.bad_poster': 'Dieses Check-in-Plakat ist nicht lesbar. Frag die Orga nach einem anderen.',
  'checkin.not_poster': 'Das ist kein Check-in-Plakat von Atalaia.',
  // Why the field controller did not answer (check-R5)
  'diag.title': 'Details',
  'diag.timeout': 'keine Antwort rechtzeitig',
  'diag.refused': 'Verbindung abgelehnt',
  'diag.unreachable': 'keine Route zur Adresse',
  'diag.tls': 'Zertifikat nicht akzeptiert',
  'diag.http': 'HTTP {status}',
  'diag.other': 'Verbindungsfehler',
  'diag.line': '{kind} · {url} · {time}',
  'checkin.unreachable':
      'Der Controller des Felds antwortet nicht. Bist du im WLAN des Felds?',
  'checkin.join_wifi': 'Der Controller des Felds antwortet nicht: Verbinde dich mit dem WLAN „{ssid}" und versuch es nochmal.',
  'checkin.mismatch': 'Der antwortende Controller ist nicht der des Plakats (Plakat {poster}, Controller {got}). Mach nicht weiter und sag der Orga Bescheid.',
  'checkin.not_controller':
      'Unter dieser Adresse antwortet kein Feld-Controller.',
  'checkin.changed': 'Diesem Feld wurde mit einem anderen Zertifikat vertraut ({old}); das Plakat zeigt {new}. Wenn die Orga bestätigt, dass der Controller gewechselt hat, vergiss das Feld und scanne das Plakat erneut.',
  'checkin.forget_field': 'Dieses Feld vergessen',
  'checkin.error': 'Der Controller hat abgelehnt: {error}',
  'checkin.offline': 'Keine Verbindung zum Controller des Felds: Versuch es im Netz des Felds nochmal.',
  'checkin.expired': 'Dieser Check-in gilt nicht mehr: Checke erneut ein.',
  'checkin.connecting': 'Verbindung zum Controller des Felds…',
  'checkin.notice_title': 'Deine Daten bei {field}',
  'checkin.notice_ok': 'Gelesen, weiter',
  'checkin.notice_changed': 'Der Datenschutzhinweis hat sich geändert. Lies ihn und bestätige erneut. Das Teilen deiner Position bleibt aus, bis du es neu ankreuzt.',
  'checkin.trusted': 'Zertifikat des Felds {ca}',
  'checkin.no_games': 'An diesem Feld ist kein Spiel für den Check-in offen.',
  'checkin.game': 'Spiel',
  'checkin.for_game': 'Spiel: {game}',
  'checkin.name': 'Name oder Callsign',
  'checkin.name_hint': 'Orga und Marshals sehen ihn; andere Spielende nicht.',
  'checkin.federation_required': 'Verbandsnummer ({label})',
  'checkin.federation_optional': 'Verbandsnummer ({label}, optional)',
  'checkin.federation_hint':
      'Die Orga sieht sich den Ausweis am Tisch an; die App prüft ihn nicht.',
  'checkin.need_name': 'Gib einen Namen oder ein Callsign ein.',
  'checkin.need_federation':
      'Dieses Feld verlangt deine Verbandsnummer ({label}).',
  'checkin.pick_game': 'Wähle das Spiel.',
  'checkin.team_pref': 'Wunschteam',
  'checkin.any_team': 'Egal',
  'checkin.bring': 'Repliken, die du mitbringst',
  'checkin.submit': 'Einchecken',
  'checkin.status_title': 'Mein Check-in',
  'checkin.status.pending': 'Wartet auf Bestätigung am Orga-Tisch.',
  'checkin.status.checked_in': 'Eingecheckt.',
  'checkin.status.left': 'Du hast dieses Spiel verlassen.',
  'checkin.status.removed': 'Die Orga hat diesen Check-in entfernt.',
  'checkin.role.player': 'Spielen',
  'checkin.role.squad_leader': 'Squad-Lead',
  'checkin.role.vip': 'VIP',
  'checkin.role.marshal': 'Marshal',
  'checkin.role.gm': 'GM',
  'checkin.role.spectator': 'Zuschauen',
  'checkin.my_declaration': 'Meine Repliken in diesem Spiel',
  'checkin.no_replicas': 'Du hast noch keine Replik angemeldet.',
  'checkin.declare': 'Repliken wählen',
  'checkin.follow': 'Spiel verfolgen',
  'checkin.leave': 'Spiel verlassen',
  'checkin.leave_body': 'Dein Name und deine Verbandsnummer werden aus diesem Spiel gelöscht. Bereits gechronte Repliken bleiben gespeichert.',
  'checkin.left': 'Du hast das Spiel verlassen; deine Daten wurden gelöscht.',
  'chrono_state.pending': 'nicht gechront',
  'chrono_state.passed': 'bestanden',
  'chrono_state.refused': 'abgelehnt',
  'chrono_state.withdrawn': 'zurückgezogen',
  'chrono_state.refused_today': 'heute abgelehnt',
  'declare.title': 'Repliken für dieses Spiel',
  'declare.intro': 'Wähle die Repliken, die du in diesem Spiel nutzt (bis zu {max}). Bring sie zu den Marshals zum Chronen.',
  'declare.none': 'Noch keine Repliken: Füge deine hinzu.',
  'declare.add': 'Replik hinzufügen',
  'declare.type': 'Typ',
  'declare.class': 'Klasse',
  'declare.make': 'Hersteller und Modell (optional)',
  'declare.save': 'Speichern',
  'declare.saved': 'Gespeichert: Orga und Marshals sehen sie jetzt.',
  'declare.locked': 'Eine gechronte Replik bleibt angemeldet: Bitte einen Marshal, sie zu ändern.',
  'queue.title': 'Repliken zum Chronen',
  'queue.hint': 'Die Liste des Felds: wer Repliken angemeldet hat, die noch nicht gechront wurden.',
  'queue.check_in_first': 'Checke zuerst mit dem Plakat am Feld ein; danach gibt dir die Orga die Marshal-Rolle.',
  'queue.not_marshal': 'Diese Liste ist nur für Marshals und die Orga.',
  'queue.counts':
      'Zu chronen: {pending} · bestanden: {passed} · abgelehnt: {refused}',
  'queue.scan': 'Etikett einer Replik scannen',
  'queue.scan_hint': 'Richte die Kamera auf das QR-Etikett der Replik',
  'queue.not_found': 'Diese Replik ist in diesem Spiel nicht angemeldet: Wähle die Anmeldung der spielenden Person.',
  'queue.refresh': 'Aktualisieren',
  'queue.empty': 'Noch niemand hat Repliken angemeldet.',
  'queue.manual': 'Von Hand einchecken',
  'queue.manual_do': 'Einchecken',
  'queue.manual_done': 'Eingecheckt: {id}',
  'queue.send_pending': '{n} noch nicht gesendete Serien senden',
  'queue.send_pending_one': '{n} noch nicht gesendete Serie senden',
  'queue.send_failed':
      '{n} Serien wurden nicht angenommen; sie bleiben auf diesem Handy.',
  'queue.send_failed_one':
      '{n} Serie wurde nicht angenommen; sie bleibt auf diesem Handy.',
  'queue.held': '{n} Serien wurden nicht angenommen, weil der Controller dich nicht auf seiner Marshal-Liste hat; sie bleiben auf diesem Handy.',
  'queue.held_one': '{n} Serie wurde nicht angenommen, weil der Controller dich nicht auf seiner Marshal-Liste hat; sie bleibt auf diesem Handy.',
  'queue.waiting_confirmation': 'wartet auf Bestätigung',
  'queue.sticker_title': 'NFC-Aufkleber verwenden?',
  'queue.sticker_body': 'Den NFC-Aufkleber der Replik ans Telefon halten, um sie damit zu registrieren, oder das gedruckte QR-Etikett verwenden.',
  'queue.sticker_qr': 'QR-Etikett verwenden',
  'queue.sticker_taken':
      'Dieser Aufkleber ist schon für eine andere Replik registriert.',
  'queue.unregistered': 'noch nicht registriert',
  'label.title': 'Replik-Etikett',
  'label.show': 'Etikett zeigen',
  'label.share': 'Etikett teilen / drucken',
  'label.share_all': 'Alle Etiketten teilen / drucken',
  'label.share_title': 'Replik-Etiketten',
  'label.hint': 'Klebe dieses Etikett auf die Replik. Der Marshal scannt es, um die Replik in der Chrono-Liste zu finden. Es enthält nur diesen Code, nichts über dich. Gedruckt wird es mit 30 × 30 mm; mehrere Etiketten passen auf ein A4-Blatt.',
  'label.share_unavailable': 'Dieses Telefon kann keine Datei an das Teilen-Menü übergeben. Nutze stattdessen „Etikett zeigen“.',
  'label.share_failed': 'Das Teilen-Menü hat sich nicht geöffnet.',
  'label.none_yet': 'Das Etikett erscheint hier, sobald du diese Replik für ein Spiel angemeldet hast.',
  'chrono.send': 'An den Controller senden',
  'chrono.sent_pass': 'Gesendet: bestanden.',
  'chrono.sent_fail': 'Gesendet: abgelehnt.',
  'chrono.sent_warn': 'Gesendet: Warnung.',
  'chrono.sent_unjudged': 'Gesendet: keine Klasse zum Vergleich.',
  'chrono.sent_null': 'Gesendet.',
  'chrono.send_failed': 'Nicht gesendet: {error}. Bleibt auf diesem Handy und wird später gesendet.',
  'player.checkin': 'Am Feld einchecken',
  'player.watch': 'Ein Spiel ohne Check-in verfolgen',
  'player.continue': 'Weiter: {game}',
  'player.me': 'Du: {role}, {team}',
  'player.no_team': 'noch kein Team',
  'player.positions': 'Sichtbare Positionen: {n}',
  'player.share': 'Meine Position während dieses Spiels mit dem Spiel teilen',
  'player.share_hint': 'Nur während des Spiels; der Controller entscheidet, wer sie sieht. Die Orga und die Marshals sehen sie auf ihren ATAK-Geräten.',
  'player.share_on': 'Wird geteilt: {n} Positionen gesendet',
  'player.share_on_one': 'Wird geteilt: {n} Position gesendet',
  'player.share_mode_gps': 'Wird nur per GPS geteilt',
  'player.share_mode_beacons': 'Wird per GPS und Beacons geteilt',
  'player.share_stopped': 'Teilen beendet: Das Spiel ist vorbei oder der Check-in hat sich geändert.',
  'player.no_location': 'Dieses Handy hat keinen Standort.',
  'player.location_denied': 'Keine Berechtigung für den Standort.',
  'player.location_denied_ios': 'Keine Berechtigung für den Standort. Erlaube ihn unter Einstellungen > Atalaia > Standort (Beim Verwenden der App) und prüfe, ob die Ortungsdienste an sind.',
  'player.share_ios_note': 'Auf dem iPhone wird deine Position nur geteilt, solange Atalaia auf dem Bildschirm offen ist: Sie pausiert, wenn du die App wechselst oder das Handy sperrst, und läuft weiter, wenn du zurückkommst.',
  'player.sharing_title': 'Atalaia: Deine Position wird geteilt',
  'player.sharing_text': 'Während des Spiels',
  // The out-of-bounds warning (decisions MF-31 to MF-40)
  'player.out_title': 'Außerhalb des Felds',
  'player.out_text': 'Du hast die Feldgrenze verlassen. Geh zurück hinein.',
  'player.bounds_watch':
      'Dieses Handy vibriert, wenn du die Feldgrenze verlässt.',
  'prop.link.connecting': 'Verbindung zum Controller…',
  'prop.link.linked': 'Über WLAN mit dem Controller verbunden',
  'prop.link.refused':
      'Der Controller hat dieses Gerät abgelehnt (anderes Spiel?)',
  'prop.link.offline': 'Keine Verbindung zum Controller: neuer Versuch…',
  'prop.link.closed':
      'Ein anderes Gerät hat den Platz dieses Geräts übernommen',
  'prop.radio.configuring': 'Funk des Pods wird eingerichtet…',
  'prop.radio.linked': 'Der Funk des Pods ist auf dem Kanal des Felds',
  'prop.radio.heard': 'Über den Funk des Pods mit dem Controller verbunden',
  'prop.radio.offline': 'Der Funk des Pods antwortet nicht: neuer Versuch…',
  'prop.radio.closed': 'Der Funk des Pods ist aus',
  'prop.gm_message': 'Spielleitung: {text}',
  // Beacons im Gebäude (Entscheidungen BLE-1 bis BLE-9)
  'player.beacons_why_title': 'Positionen im Gebäude (optional)',
  'player.beacons_why': 'Deine GPS-Position wird so oder so geteilt. Dieses Feld hat Bluetooth-Beacons im Gebäude: Mit ihnen zeigt deine Position auch das Stockwerk und den Raum. Atalaia hört nur auf die Beacons des Felds, nur solange du deine Position teilst, und sendet nur, welches am stärksten ist. Android fragt dafür nach den Berechtigungen für Bluetooth und Standort.',
  'player.beacons_allow': 'Beacons nutzen',
  'player.beacons_skip': 'Nur GPS',
  'player.beacons_on':
      'Hört auf die Beacons des Felds: im Gebäude ist deine Position der Raum.',
  'player.beacons_denied':
      'Positionen im Gebäude sind aus: keine Berechtigung für Bluetooth.',
  'player.beacons_off': 'Positionen im Gebäude sind aus: Bluetooth ist ausgeschaltet. Schalte es ein und teile erneut.',
  'player.beacons_unavailable':
      'Dieses Handy kann die Beacons des Felds nicht hören.',
  'player.beacons_why_ios': 'Deine GPS-Position wird so oder so geteilt. Dieses Feld hat Bluetooth-Beacons im Gebäude: Mit ihnen zeigt deine Position auch das Stockwerk und den Raum. Atalaia hört nur auf die Beacons des Felds, nur solange du deine Position teilst, und sendet nur, welches am stärksten ist. Das iPhone fragt dafür nach der Standortberechtigung (Bluetooth nutzen die Beacons, es wird nicht abgefragt).',
  'player.beacons_on_ios': 'Hört auf die Beacons des Felds, nur solange Atalaia auf dem Bildschirm offen ist: im Gebäude ist deine Position der Raum. Bei gesperrtem Telefon oder mit einer anderen App im Vordergrund geht deine Position zurück auf GPS und behält das letzte Stockwerk.',
  'player.my_room': 'Deine Position: {room}',
  'player.map_title': 'Feldplan',
  'player.map_semantics': 'Plan des Felds, {level}: {n} Positionen',
  'player.map_semantics_one': 'Plan des Felds, {level}: {n} Position',
  'player.map_off_plan': '{n} Positionen nicht auf diesem Plan',
  'player.map_off_plan_one': '{n} Position nicht auf diesem Plan',
  'player.map_level_unknown': 'Leere Punkte: Spielende, die noch nicht gesagt haben, auf welchem Stockwerk sie sind.',
  'player.map_level_unknown_short': 'Stockwerk unbekannt',
  'player.map_cell': 'Dein Feld: {cell}',
  'player.map_you': 'Du',
  'player.map_player': 'Eine mitspielende Person',
  'player.map_player_team': 'Mitspielende Person von {team}',
  'player.level_n': 'Ebene {n}',
  'player.level_title': 'Auf welchem Stockwerk bist du?',
  'player.level_unknown': 'Weiß nicht',
  'player.level_hint': 'Dein Team sieht dich auf diesem Stockwerk. Das Handy kann Stockwerke nicht selbst unterscheiden.',
  'player.level_beacon': 'Dein Stockwerk kommt vom Beacon im Raum: {level}.',
  'player.feature.safe_zone': 'Sicherheitszone',
  'player.feature.respawn': 'Respawn',
  'player.feature.hq': 'Hauptquartier',
  'player.feature.parking': 'Parkplatz',
  'player.feature.first_aid': 'Erste Hilfe',
  'player.feature.objective': 'Ziel',
  'player.feature.other': 'Sonstiges',
  'player.feature.boundary': 'Feldgrenze',
  'player.share_hint_squads': 'Nur während des Spiels; der Controller entscheidet, wer sie sieht: dein Squad, wenn das Spiel es erlaubt, und die Orga und die Marshals auf ihren ATAK-Geräten.',
  'checkin.team_squad': '{team} › Squad {squad}',
  'branding.logo': 'Logo von {name}',
  // Online registration on the field's site server (decision S16-13)
  'player.site': 'Online-Anmeldung',
  'site.title': 'Online-Anmeldung',
  'site.intro':
      'Du meldest dich mit einem Konto auf der Website des Felds für ein '
      'Spiel an. Nutze den Button „Anmelden" auf der Seite des Spiels oder '
      'füge hier die Adresse der Seite des Felds oder des Spiels ein.',
  'site.address': 'Adresse der Seite des Felds oder des Spiels',
  'site.open': 'Öffnen',
  'site.bad_address':
      'Das ist nicht die Adresse einer Feld- oder Spielseite (https://…/f/…).',
  'site.confirm_text':
      'Du meldest dich gleich mit deinem Konto bei {host} an. Mach nur weiter, '
      'wenn das die Website des Felds ist, auf dem du spielst: Wer den Link '
      'erstellt hat, könnte eine andere Website angegeben haben.',
  'site.confirm': 'Das ist die Website, weiter',
  'site.login_at': 'Bei {host} anmelden',
  'site.login_hint':
      'Mit dem Konto, das du auf dieser Website erstellt hast. Die App behält '
      'die Sitzung auf diesem Handy; das Passwort wird nicht gespeichert.',
  'site.username': 'Benutzername',
  'site.password': 'Passwort',
  'site.login': 'Anmelden',
  'site.need_login': 'Gib Benutzername und Passwort ein.',
  'site.totp_text':
      'Dieses Konto hat Zwei-Faktor-Authentifizierung: Gib den Code aus deiner '
      'Authenticator-App ein.',
  'site.code': '6-stelliger Code',
  'site.logged_in': 'Mit dem Konto {user} bei {host}',
  'site.logout': 'Abmelden',
  'site.games': 'Spiele',
  'site.no_games':
      'Dieses Feld hat für die nächsten Tage keine Spiele veröffentlicht.',
  'site.game_gone':
      'Dieses Spiel ist nicht mehr veröffentlicht oder schon vorbei.',
  'site.cancelled': 'Abgesagt',
  'site.cancelled_reason': 'Dieses Spiel wurde abgesagt: {reason}',
  'site.open_until': 'Anmeldung offen bis {when}',
  'site.left': '{n} Plätze',
  'site.left_one': '{n} Platz',
  'site.opens': 'Anmeldung öffnet {when}',
  'site.full': 'Ausgebucht',
  'site.closed': 'Anmeldung geschlossen',
  'site.no_online': 'Keine Online-Anmeldung: Frag die Orga des Felds.',
  'site.reg.registered': 'Du bist für dieses Spiel angemeldet.',
  'site.reg.checked_in': 'Du hast für dieses Spiel eingecheckt.',
  'site.reg.no_show': 'Du bist zu diesem Spiel nicht gekommen.',
  'site.reg.cancelled': 'Du hast deine Anmeldung storniert.',
  'site.form': 'Anmeldung',
  'site.form_change': 'Anmeldung ändern',
  'site.name_hint': 'Der Name, den Orga und Marshals in diesem Spiel sehen.',
  'site.replicas': 'Repliken, die du nutzt (bis zu {n})',
  'site.class_not_here': '{class}: Diese Klasse gibt es auf diesem Feld nicht',
  'site.too_many': 'Dieses Feld erlaubt bis zu {n} Repliken pro Person.',
  'site.too_many_one': 'Dieses Feld erlaubt bis zu {n} Replik pro Person.',
  'site.register': 'Anmelden',
  'site.save': 'Änderungen speichern',
  'site.changed': 'Anmeldung geändert.',
  'site.cancel_reg': 'Anmeldung stornieren',
  'site.cancel_title': 'Anmeldung stornieren?',
  'site.cancel_text': 'Du gibst deinen Platz in {game} auf, und das Check-in-Ticket gilt nicht mehr.',
  'site.cancel_yes': 'Anmeldung stornieren',
  'site.data_note':
      'Das Feld erhält den Namen, den du für das Spiel wählst, deinen '
      'Teamwunsch, deine Verbandsnummer (wenn das Spiel danach fragt) und die '
      'angemeldeten Repliken, und löscht sie 30 Tage nach dem Spiel.',
  'site.show_ticket': 'Check-in-Ticket zeigen',
  'site.no_ticket_here':
      'Das Ticket dieser Anmeldung ist nicht auf diesem Handy. Fordere ein '
      'neues an: Das alte gilt dann nicht mehr.',
  'site.new_ticket': 'Neues Ticket anfordern',
  'site.ticket': 'Check-in-Ticket',
  'site.ticket_text':
      'Zeig diesen Code am Feld einem Marshal oder checke in der App mit '
      '„Am Feld einchecken" ein und wähle diese Anmeldung. Der Text des '
      'Tickets:',
  'site.copy': 'Text kopieren',
  'site.copied': 'Kopiert.',
  'site.ticket_secret': 'Wer dieses Ticket hat, kann an deiner Stelle einchecken: Teile es nicht.',
  'site.my_tickets': 'Meine Tickets',
  'site.no_tickets': 'Noch keine Tickets auf diesem Handy.',
  'site.claim': 'ID dieses Handys verwenden',
  'site.claim_text':
      'Wenn du mit diesem Handy bei {field} eingecheckt hast, kann das Konto '
      'dieselbe Spiel-ID übernehmen (deine Repliken und Chrono-Werte). Der '
      'Controller des Felds bestätigt das bei seiner nächsten Synchronisation.',
  'site.claim_pick': 'IDs dieses Handys',
  'site.claim_at': 'Beim Controller {field}',
  'site.claim_none': 'Dieses Handy hat noch an keinem Feld eingecheckt.',
  'site.claim_send': 'Diese ID beanspruchen',
  'site.claim_linked': 'Das Konto hat an diesem Feld schon die ID {id}.',
  'site.claim.pending':
      'Gesendet: wartet auf die Bestätigung durch den Controller des Felds.',
  'site.claim.confirmed': 'Bestätigt.',
  'site.claim.refused':
      'Der Controller des Felds hat diese ID nicht bestätigt (ein anderes '
      'Handy oder ein Check-in von Hand).',
  'site.error': 'Die Website hat abgelehnt: {error}',

  // Spielverlauf
  'history.title': 'Spielverlauf',
  'history.reload': 'Neu laden',
  'history.intro':
      'Die Spiele, an denen du teilgenommen hast, nach den Aufzeichnungen '
      'der Seite von den Feldern, an denen dieses Konto eine Spieler-ID '
      'hat: die Punktestände und deine eigenen Ereignisse.',
  'history.none':
      'Noch keine Spiele. Ein Spiel erscheint hier, sobald das Feld es an '
      'die Seite geschickt hat.',
  'history.unnamed': 'Spiel',
  'history.at': 'Auf dem Feld {field}',
  'history.state.ready': 'Nicht gestartet',
  'history.state.running': 'Läuft',
  'history.state.paused': 'Pausiert',
  'history.state.ended': 'Beendet',
  'history.winner': 'Sieger: {team}',
  'history.no_winner': 'Kein Sieger (Gleichstand oder keine Punkte).',
  'history.scores': 'Punktestände',
  'history.no_scores': 'Die Seite hat keine Punktestände für dieses Spiel.',
  'history.events': 'Deine Ereignisse',
  'history.no_events':
      'Die Seite hat keine Ereignisse von dir in diesem Spiel.',
  'history.registered': 'Du warst in diesem Spiel eingecheckt.',
  'history.you': 'du',
  'site.err.offline':
      'Die Website ist nicht erreichbar. Versuch es später nochmal.',
  'site.err.login_required': 'Die Sitzung ist abgelaufen: Melde dich neu an.',
  'site.err.invalid_credentials':
      'Falscher Benutzername oder falsches Passwort.',
  'site.err.invalid_code': 'Falscher Code. Versuch den nächsten.',
  'site.err.invalid_totp_session':
      'Der Code-Schritt ist abgelaufen: Gib dein Passwort erneut ein.',
  'site.err.too_many_attempts': 'Zu viele Versuche: Warte kurz.',
  'site.err.field_not_found': 'Diese Website hat kein solches Feld.',
  'site.err.http_404':
      'Diese Website hat keine Online-Anmeldung (ein älterer Server?).',
  'site.err.scheduled_game_not_found': 'Dieses Spiel gibt es nicht mehr.',
  'site.err.registration_not_found': 'Diese Anmeldung gibt es nicht mehr.',
  'site.err.registration_closed':
      'Die Anmeldung für dieses Spiel ist geschlossen.',
  'site.err.game_full': 'Dieses Spiel ist ausgebucht.',
  'site.err.already_registered': 'Du bist für dieses Spiel schon angemeldet.',
  'site.err.not_registered': 'Diese Anmeldung ist nicht mehr gültig.',
  'site.err.game_started': 'Das Spiel hat begonnen.',
  'site.err.federation_number_required':
      'Dieses Spiel verlangt eine Verbandsnummer.',
  'site.err.display_name_invalid': 'Der Name muss 1 bis 32 Zeichen lang sein.',
  'site.err.team_preference_invalid':
      'Dieses Team gibt es in diesem Spiel nicht.',
  'site.err.too_many_replicas': 'Zu viele Repliken für dieses Feld.',
  'site.err.replica_class_invalid':
      'Eine der Repliken hat eine Klasse, die es auf diesem Feld nicht gibt.',
  'site.err.replicas_not_asked':
      'Dieses Spiel fragt bei der Anmeldung nicht nach Repliken.',
  'site.err.player_id_exists':
      'Das Konto hat an diesem Feld schon eine Spiel-ID.',
  'site.err.player_id_taken': 'Diese ID gehört zu einem anderen Konto.',
  'site.err.player_secret_invalid': 'Das Geheimnis dieser ID ist ungültig.',
  'checkin.registered': 'Online-Anmeldung',
  'checkin.no_registration': 'Keine (spontan da)',
  'checkin.registered_hint':
      'Wenn du dich auf der Website des Felds angemeldet hast, wähle die '
      'Anmeldung: Ihr Ticket geht mit dem Check-in mit.',
  'checkin.ticket_other_id':
      'Dieses Handy hat an diesem Feld schon eine andere ID. Nutze „ID dieses '
      'Handys verwenden" in der Online-Anmeldung oder checke ohne die '
      'Anmeldung ein.',

  // Field controller (slice S6 of PE24)
  'ctl.intro':
      'Dieses Handy ist der Feld-Controller eines kleinen Spiels, ohne '
      'Raspberry Pi: Es führt das Spiel aus, stellt die GM-Konsole, den '
      'Check-in und die Anzeigetafel im WLAN des Felds bereit und spricht über '
      'einen I/O-Pod mit den Boxen. Es läuft auch bei ausgeschaltetem '
      'Bildschirm weiter.',
  'ctl.refresh': 'Aktualisieren',
  'ctl.phase_stopped': 'Gestoppt',
  'ctl.phase_starting': 'Startet…',
  'ctl.phase_running': 'Läuft',
  'ctl.phase_stopping': 'Stoppt…',
  'ctl.stopped_hint':
      'Spiele bleiben erhalten: Beim nächsten Start geht das laufende Spiel '
      'weiter.',
  'ctl.no_game': 'Kein laufendes Spiel. Erstelle eines in der Konsole.',
  'ctl.game': '{name}: {state}',
  'ctl.game_ready': 'startbereit',
  'ctl.game_running': 'läuft',
  'ctl.game_paused': 'pausiert',
  'ctl.game_ended': 'beendet',
  'ctl.clients':
      'Verbindungen: {stream} zur Konsole oder Anzeigetafel, {mqtt} über MQTT, '
      '{props} von Spielprops im WLAN.',
  'ctl.start': 'Controller starten',
  'ctl.stop': 'Controller stoppen',
  'ctl.error_storage':
      'Dieses Handy hat der App keinen privaten Ordner gegeben: Der '
      'Controller kann seine Spiele nicht speichern.',
  'ctl.error_start': 'Der Controller ist nicht gestartet.',
  'ctl.error_ended': 'Der Controller hat sich von selbst beendet.',
  'ctl.no_foreground':
      'Android hat dem Controller seine Benachrichtigung nicht erlaubt: Bei '
      'ausgeschaltetem Bildschirm kann er stoppen. Lass die App offen oder '
      'erlaube ihre Benachrichtigungen.',
  'ctl.battery':
      'Die Akku-Optimierung kann den Controller mitten im Spiel stoppen.',
  'ctl.battery_ask': 'Ausnahme anfordern',
  'ctl.network': 'Netz des Felds',
  'ctl.open': 'Im WLAN des Felds erreichbar',
  'ctl.open_on':
      'Handys, Computer und Spielprops verbinden sich über HTTPS (Port 8443, '
      'mit der CA des Felds) und MQTT über TLS (Port 8883, dieselbe CA).',
  'ctl.open_off':
      'Nur dieses Handy erreicht den Controller: Im Netz lauscht nichts.',
  'ctl.addresses': 'Die Konsole, auf Computern im Netz des Felds:',
  'ctl.no_address':
      'Dieses Handy ist in keinem WLAN: Schalte seinen Hotspot ein oder '
      'verbinde es mit dem Netz des Felds.',
  'ctl.ca': 'Fingerabdruck der CA des Felds',
  'ctl.ca_hint':
      'Er steht auf dem Check-in-Plakat: Die Handys der Spielenden prüfen ihn.',
  'ctl.wifi': 'WLAN des Felds',
  'ctl.wifi_unavailable': 'Das WLAN dieses Handys lässt sich nicht abfragen.',
  'ctl.wifi_off': 'WLAN aus',
  'ctl.wifi_network': 'Im Netz {ssid}',
  'ctl.wifi_unknown': 'In einem WLAN (für den Namen ist der Standort nötig)',
  'ctl.hotspot_on': 'Hotspot an',
  'ctl.hotspot_off': 'Hotspot aus',
  'ctl.hotspot_unknown': 'Hotspot: Zustand unbekannt',
  'ctl.hotspot_settings': 'Hotspot-Einstellungen',
  'ctl.wifi_settings': 'WLAN-Einstellungen',
  'ctl.local_intro':
      'Kein Router und kein Hotspot? Das Handy kann ein Netz nur für dieses '
      'Spiel aufbauen (Android wählt Name und Passwort und ändert sie jedes '
      'Mal: Schreib sie nicht aufs Plakat).',
  'ctl.local_start': 'Netz für das Spiel aufbauen',
  'ctl.local_stop': 'Netz des Spiels ausschalten',
  'ctl.local_on': 'Netz des Spiels: {ssid}',
  'ctl.local_password': 'Passwort: {password}',
  'ctl.local_qr':
      'QR-Code für das Netz {ssid}: Spielende scannen ihn mit der Kamera.',
  'ctl.local_error_permission':
      'Die Berechtigung für Geräte in der Nähe (oder für den Standort) fehlt.',
  'ctl.local_error_location_off':
      'Schalte den Standort ein und versuch es erneut.',
  'ctl.local_error_incompatible_mode':
      'Dieses Handy kann das Netz nicht aufbauen, solange es in einem anderen '
      'WLAN ist oder sein Hotspot an ist.',
  'ctl.local_error_tethering_disallowed':
      'Dieses Handy erlaubt nicht, seine Verbindung zu teilen.',
  'ctl.local_error_no_channel': 'Kein WLAN-Kanal ist frei.',
  'ctl.local_error_generic': 'Android hat das Netz nicht aufgebaut.',
  'ctl.local_error_unavailable': 'Dieses Handy kann keine Netze aufbauen.',
  'ctl.radio': 'Funk',
  'ctl.radio_none': 'Kein Funk: nur Spielprops im WLAN',
  'ctl.radio_pod': 'I/O-Pod: {name}',
  'ctl.radio_hint':
      'Die Boxen des Felds brauchen einen I/O-Pod, verbunden über USB oder '
      'Bluetooth.',
  'ctl.radio_locked': 'Um den Funk zu ändern, stoppe den Controller.',
  'ctl.radio_up': 'Funk aktiv',
  'ctl.radio_down': 'Funk ausgefallen',
  'ctl.radio_connecting': 'Funk wird verbunden…',
  'ctl.stuck_no_watch_modem': 'Die Firmware dieses USB-Funkmodems kann Boxen in einem beendeten Spiel nicht melden: Aktualisiere sie, damit der Controller sie selbst freigibt. Bis dahin nimm eine solche Box an der Box selbst aus dem Spiel: * 3 s lang halten für „Spiel verlassen“ im Admin-Menü, oder @leave <Admin-PIN> auf ihrer USB-Konsole eingeben.',
  'ctl.stuck_no_watch_pod': 'Ein I/O-Pod kann Boxen in einem beendeten Spiel nicht melden. Damit der Controller sie selbst freigibt, nutze ein USB-Funkmodem mit aktueller Firmware. Bis dahin nimm eine solche Box an der Box selbst aus dem Spiel: * 3 s lang halten für „Spiel verlassen“ im Admin-Menü, oder @leave <Admin-PIN> auf ihrer USB-Konsole eingeben.',
  'ctl.pod_forget': 'Pod entkoppeln',
  'ctl.codes': 'Zugangscodes',
  'ctl.codes_hint':
      'Die Konsole fragt nach einem davon. Der GM-Code steuert das Spiel: '
      'Zeig ihn nicht den Spielenden.',
  'ctl.code_gm': 'GM-Code',
  'ctl.code_read': 'Lese-Code (Anzeigetafel)',
  // Slice S7c: the field card written by this phone's NFC.
  'ctl.card': 'Feldkarte',
  'ctl.card_hint':
      'Neue Boxen kommen mit der Feldkarte in dieses Feld: Schreib sie auf '
      'eine NTAG215- oder NTAG216-Karte und halte sie einmal an jede neue '
      'Box. Boxen mit Display lassen sich auch über den Code koppeln, den '
      'sie zeigen (Reiter „Aufnehmen“ der Konsole).',
  'ctl.card_write': 'Feldkarte schreiben',
  'ctl.card_warn_title': 'Das Hauptgeheimnis des Felds',
  'ctl.card_warn':
      'Diese Karte enthält den Beitrittsschlüssel des Felds: Wer sie hat, '
      'kann Beitrittskarten für die Boxen dieses Felds erstellen und die '
      'Schlüssel späterer Spiele lesen, die per Funk gesendet werden. Schließ '
      'sie weg; geht sie verloren oder wird kopiert, braucht das Feld einen '
      'neuen Schlüssel.',
  'ctl.card_write_go': 'Karte schreiben',
  'ctl.card_done': 'Feldkarte geschrieben (Feld {fingerprint}).',
  'ctl.card_failed':
      'Die Feldkarte konnte nicht erstellt werden: versuch es noch einmal.',
  'ctl.tags': 'Tags der Spielenden',
  'ctl.tags_hint':
      'Schreibe die signierten NFC-Tags des laufenden Spiels mit dem NFC '
      'dieses Handys. Der Spielschlüssel bleibt auf diesem Handy.',
  'ctl.tags_none':
      'Starte zuerst ein Spiel: Tags werden mit dem Schlüssel des laufenden '
      'Spiels signiert.',
  'ctl.tags_open': 'Tags der Spielenden schreiben',
  'ctl.house': 'Regeln für Spielende',
  'ctl.firmware': 'Firmware-Updates',
  'ctl.fw_keys': 'Firmware-Release-Schlüssel',
  'ctl.fw_keys_none':
      'Keine: Dieser Controller nimmt kein Firmware-Release für die Boxen an.',
  'ctl.fw_keys_set':
      '{n} Schlüssel: Releases, die sie signieren, werden angenommen.',
  'ctl.fw_keys_set_one':
      '{n} Schlüssel: Releases, die er signiert, werden angenommen.',
  'ctl.fw_keys_hint':
      'Die öffentlichen Hälften der Release-Schlüssel (Base64, je 44 '
      'Zeichen), einer pro Zeile, wie in [firmware] release_keys des Pi. '
      'Die Boxen prüfen jedes Release noch einmal mit den Schlüsseln in '
      'ihrer eigenen Firmware. Ein laufender Controller startet dafür neu.',
  'ctl.fw_keys_bad':
      'Jeder Schlüssel hat 44 Base64-Zeichen (32 Bytes); höchstens 8.',
  'ctl.bleed': 'Ausblutzeit',
  'ctl.bleed_none': 'Keine: Jede Person nutzt die eigene Einstellung.',
  'ctl.bleed_set':
      '{n} Sekunden, den Timern der Spielenden mitgeteilt (die Zeiten des '
      'Spielmodus gelten zuerst).',
  'ctl.bleed_hint':
      'Sekunden, 1 bis 1800, die eine getroffene Person hat, bevor sie '
      'ausscheidet, wie [checkin] bleed_out_s beim Pi. Die Apps der Spielenden '
      'nutzen es für ihren Timer, wenn der Spielmodus keine eigene Zeit hat. '
      'Nur ein Hinweis: Die Boxen entscheiden. Leer für keine Regel. Ein '
      'laufender Controller startet neu, um es zu übernehmen.',
  'ctl.bleed_bad': 'Eine ganze Zahl von 1 bis 1800 oder leer.',
  'ctl.code_hidden': 'Verborgen',
  'ctl.show_codes': 'Codes zeigen',
  'ctl.hide_codes': 'Codes verbergen',
  'ctl.copy': 'Kopieren: {what}',
  'ctl.copied': 'Kopiert: {what}',
  'ctl.console': 'GM-Konsole',
  'ctl.open_console': 'Konsole öffnen',
  'ctl.console_title': 'Konsole dieses Controllers',
  'ctl.no_console':
      'Diese App wurde ohne die Dateien der Konsole gebaut: Öffne sie von '
      'einem Computer aus.',
  'ctl.poster_hint':
      'Um das Check-in-Plakat zu drucken, öffne {url} auf einem Computer im '
      'Netz des Felds (Tab Check-in).',
  'ctl.poster_hint_closed':
      'Für das Check-in-Plakat muss der Controller im WLAN des Felds '
      'erreichbar sein.',
  'ctl.notif_title': 'Atalaia: Feld-Controller',
  'ctl.notif_starting': 'Startet…',
  'ctl.notif_idle': 'Kein laufendes Spiel',
  'ctl.notif_game': '{name}: {state}',
  // The phone controller's [modes] settings (slice S7b of PE24).
  'ctl_modes.title': 'Moduspakete',
  'ctl_modes.tile': 'Moduspakete (Feld-Controller)',
  'ctl_modes.tile_hint':
      'Vertrauenswürdige Schlüssel: {keys}, Box-Schlüssel: {box}',
  'ctl_modes.intro': 'Die Schlüssel, denen der Feld-Controller dieses Handys bei signierten Moduspaketen vertraut, die Schlüssel in der Firmware der Boxen (der Controller bietet den Boxen nur Pakete an, die sie annehmen), widerrufene Schlüssel und der Index des Registers: der Abschnitt [modes] eines Pi. Sie gelten ab dem nächsten Start des Controllers.',
  'ctl_modes.keys':
      'Vertrauenswürdige Modusschlüssel (einer pro Zeile, Base64)',
  'ctl_modes.box_keys': 'Modusschlüssel der Boxen (einer pro Zeile, Base64)',
  'ctl_modes.revoked':
      'IDs widerrufener Schlüssel (eine pro Zeile, 16 Hexziffern)',
  'ctl_modes.index':
      'Index des Registers (eine https://-Adresse oder eine Datei; optional)',
  'ctl_modes.bad_key':
      'Zeile {line}: kein Modusschlüssel (Base64 von 32 Bytes).',
  'ctl_modes.bad_id': 'Zeile {line}: keine Schlüssel-ID (16 Hexziffern).',
  'ctl_modes.bad_index': 'Der Index ist eine https://-Adresse oder eine Datei.',
  'ctl_modes.min_versions': 'Mindestversion pro Modus (eine pro Zeile, ID=Version, zum Beispiel org.example.mode=1.2.0; optional)',
  'ctl_modes.max_age': 'Tage, die die letzte Widerrufsliste noch gilt, wenn der Index nicht erreichbar ist (0 bis 3650; Standard 30)',
  'ctl_modes.bad_floor': 'Zeile {line}: keine Mindestversion (ID=Version, zum Beispiel org.example.mode=1.2.0).',
  'ctl_modes.bad_age': 'Die Tage sind eine Zahl von 0 bis 3650.',
  'ctl_modes.saved': 'Gespeichert: gilt ab dem nächsten Start des Controllers.',
  // The phone controller's slice S7 settings (PE24-118 onward).
  'ctl_site.tile': 'Site-Server, Ausfallübernahme und ATAK (Feld-Controller)',
  'ctl_site.tile_hint':
      'Ausfallübernahme {mode}; Site-Server {sync}; ATAK {atak}',
  'ctl_site.on': 'an',
  'ctl_site.off': 'aus',
  'ctl_site.title': 'Site-Server, Ausfallübernahme und ATAK',
  'ctl_site.intro': 'Der Feld-Controller dieses Handys so, wie ihn die controller.toml eines Pi festlegt: seine Ausfallübernahme, der Site-Server des Felds (Spiele, Protokolle und Punkte gehen dorthin, sobald Internet da ist; Anmeldelisten, Branding und die Szenariobibliothek kommen von dort) und der ATAK-Feed. Gilt ab dem nächsten Start des Controllers.',
  'ctl_site.failover': 'Ausfallübernahme',
  'ctl_site.failover_auto': 'Automatische Ausfallübernahme',
  'ctl_site.manual': 'Manuell',
  'ctl_site.auto': 'Automatisch',
  'ctl_site.failover_hint': 'Manuell: Die Spielleitung befördert einen Bereitschafts-Controller. Automatisch: Ein Bereitschafts-Controller übernimmt nach drei verpassten Signalen (30 s). Ein Handy im Akkubetrieb gibt einem Pi am Netz den Vortritt, wenn beide kandidieren.',
  'ctl_site.sync': 'Site-Server',
  'ctl_site.sync_hint': 'Offline zuerst: Ein Spiel wartet nie auf das Netz.',
  'ctl_site.url': 'Adresse (https://…)',
  'ctl_site.key': 'API-Schlüssel des Felds (vom Site-Server)',
  'ctl_site.key_set':
      'API-Schlüssel {fp}… (einen neuen eingeben, um ihn zu ersetzen)',
  'ctl_site.branding': 'Branding, gespeicherte Teams und Check-in-Einstellungen des Felds vom Site-Server',
  'ctl_site.library': 'Szenarien und Spielvorlagen des Felds vom Site-Server',
  'ctl_site.remote_gm': 'Remote-Spielleitung',
  'ctl_site.remote_gm_hint': 'Die Spielleitung des Felds auf dem Site-Server darf das laufende Spiel starten, pausieren und beenden. Standardmäßig aus.',
  'ctl_site.push_walkins':
      'Spontanteilnahmen als Gäste an den Site-Server senden',
  'ctl_site.push_walkins_hint': 'Nach einem Spiel aus dem Spielplan gehen Spieler ohne Anmeldung mit ihrem Namen und den Chrono-Ergebnissen ihrer Repliken an den Site-Server; er löscht sie 30 Tage nach dem Spiel. Standardmäßig aus: nur die Anzahl.',
  'ctl_site.atak': 'ATAK-Feed (Cursor on Target)',
  'ctl_site.atak_hint':
      'Die Boxen und Zonen auf ATAK-Karten, über das WLAN des Felds.',
  'ctl_site.multicast': 'Multicast-Adresse (239.2.3.1:6969)',
  'ctl_site.staff': 'ATAK-Geräte der Orga (Host:Port, durch Kommas getrennt)',
  'ctl_site.players':
      'Spielerpositionen an die Geräte der Orga (nie per Multicast)',
  'ctl_site.staff_tls':
      'TLS zu den Orga-Geräten (SSL-Eingang von ATAK, Port 8089)',
  'ctl_site.staff_tls_hint': 'Die Spielerpositionen laufen dann verschlüsselt durchs Netz. Das Zertifikat der Orga-Geräte wird nur gegen die CA unten geprüft, nie gegen die des Systems.',
  'ctl_site.staff_tls_ca':
      'CA-Zertifikat, das die Orga-Geräte vorzeigen (PEM-Text)',
  'ctl_site.staff_tls_cert':
      'Client-Zertifikat dieses Controllers (PEM-Text; optional)',
  'ctl_site.staff_tls_key':
      'Dazu der private Schlüssel (PEM-Text; zusammen mit dem Zertifikat)',
  'ctl_site.staff_tls_name': 'Name in den Zertifikaten der Geräte (nur wenn die Endpunkte Adressen sind; optional)',
  'ctl_site.remote': 'Remote-ATAK über den Site-Server',
  'ctl_site.remote_players': 'Auch Spielerpositionen über den Site-Server',
  'ctl_site.bad_sync': 'Site-Server: {why}',
  'ctl_site.bad_atak': 'ATAK: {why}',
  'apd.section': 'APD-Mitgliedschaft',
  'apd.accepts_any': 'Jede APD wird akzeptiert.',
  'apd.accepts': 'Akzeptierte APDs: {list}',
  'apd.pick': 'Deine APD',
  'apd.unlisted': 'Nicht in der Liste',
  'apd.number': 'Mitgliedsnummer',
  'apd.number_required': 'Mitgliedsnummer (erforderlich)',
  'apd.expires': 'Gültig bis (JJJJ-MM-TT)',
  'apd.expires_required': 'Gültig bis, JJJJ-MM-TT (erforderlich)',
  'apd.date_format': '2027-01-31',
  'apd.hint': 'Die App prüft sie nicht. Am Eingang vergleicht ein Marshal deine Eingabe mit deinem Ausweis, denn das Feld muss ihn prüfen. Sobald der Ausweis bestätigt ist, wird die Nummer im Controller des Feldes gelöscht.',
  'apd.need_number': 'Dieses Feld verlangt deine APD-Mitgliedsnummer.',
  'apd.need_expiry':
      'Dieses Feld verlangt das Ablaufdatum deiner Mitgliedschaft.',
  'apd.bad_date':
      'Das Datum als JJJJ-MM-TT schreiben, zum Beispiel 2027-01-31.',
  'apd.until': 'bis {date}',
  'apd.overridden': 'von einem Marshal zugelassen',
  'apd.status.valid': 'Mitgliedschaft gültig',
  'apd.status.expired': 'Mitgliedschaft abgelaufen',
  'apd.status.not_accepted': 'APD hier nicht akzeptiert',
  'apd.status.missing': 'Mitgliedschaft fehlt',
  'apd.hint_marshal': 'Ein Marshal gleicht deinen Mitgliedsausweis mit deiner Eingabe ab; du wirst zugelassen, sobald er ihn bestätigt.',
  'queue.confirm': 'Zulassen',
  'queue.confirm_no_card': 'Ohne Ausweis zulassen',
  'queue.card_seen': 'Ausweis gesehen, stimmt',
  'apd.verdict_on': '{verdict} am {date}',
  'apd.card_by': 'Ausweis geprüft von {who}',
  'checkin.share_position':
      'Meine Position während dieses Spiels mit dem Spiel teilen',
  'checkin.share_position_hint': 'Freiwillig und aus, solange du nicht ankreuzt. Dein Squad oder dein Team (soweit der Spielmodus es erlaubt), die Marshals und die Spielleitung sehen deine Position auf der Karte; die Remote-Spielleitung nur, wenn das Feld es einschaltet. Wenn du nicht ankreuzt, ändert sich sonst nichts. Du kannst das Teilen jederzeit während des Spiels beenden.',
  'checkin.card_why': 'Warum der Ausweis geprüft wird: Das Feld muss deinen Mitgliedsausweis am Eingang mit den hier eingegebenen Daten abgleichen (in Portugal eine gesetzliche Pflicht der Felder, sonst das berechtigte Interesse des Feldes). Danach bleiben nur der Verband, das Ablaufdatum, das Ergebnis und die prüfende Person gespeichert; die Nummer wird gelöscht.',
  'site.err.membership_missing':
      'Dieses Feld braucht für die Anmeldung deine APD-Mitgliedsnummer.',
  'site.err.apd_not_accepted': 'Dieses Feld akzeptiert diese APD nicht.',
  'site.err.membership_expired':
      'Die Mitgliedschaft ist am Tag dieses Spiels abgelaufen.',
  // The remote GM may see shared positions (PKD-5)
  'player.share_remote_gm': 'Hat das Feld eine Remote-Spielleitung, die im Site-Server angemeldet ist, sieht die Remote-Spielleitung deine Position ebenfalls, solange du sie teilst. Der Site-Server speichert sie nicht.',
  // The account's login methods and the login without a password (PKA-1);
  // the texts are the site server's own (staff_i18n.py) where the same.
  'acct.passkey_cancelled': 'Der Passkey wurde nicht verwendet (Anfrage abgebrochen oder abgelaufen).',
  'acct.passkey_failed': 'Die Anmeldung mit dem Passkey hat nicht geklappt.',
  'acct.passkey_none': 'Dieses Konto hat keine Passkeys.',
  'acct.oidc.state_invalid': 'Diese Anmeldeanfrage ist abgelaufen oder wurde nicht von dieser App gestellt. Versuch es noch einmal.',
  'acct.oidc.denied': 'Die Anmeldung wurde beim Anbieter abgelehnt.',
  'acct.oidc.too_many_attempts':
      'Zu viele neue Konten von dieser Adresse. Versuch es später noch einmal.',
  'acct.oidc.quota_exceeded': 'Dieses Spielfeld hat seine Höchstzahl an Konten erreicht. Wende dich an das Team des Spielfelds.',
  'acct.oidc.id_token_invalid': 'Die Antwort des Anbieters wurde nicht akzeptiert. Versuch es noch einmal.',
  'acct.oidc.token_exchange_failed':
      'Der Anbieter hat die Anfrage abgelehnt. Versuch es noch einmal.',
  'acct.oidc.provider_unreachable':
      'Der Anbieter ist nicht erreichbar. Versuch es gleich noch einmal.',
  'acct.oidc.try_again': 'Versuch es noch einmal.',
  'acct.oidc.other': 'Die Anmeldung beim Anbieter hat nicht geklappt.',
  'acct.title': 'Anmeldemöglichkeiten',
  'acct.intro': 'Die Möglichkeiten, sich bei diesem Konto anzumelden: Passwort, Google, Microsoft oder Apple, Passkeys und der TOTP-Code. Jede Änderung steht im Audit-Protokoll des Servers.',
  'acct.confirm_title': 'Bestätige, dass du es bist',
  'acct.confirm_password': 'Aktuelles Passwort',
  'acct.confirm_password_hint': 'Die Änderungen unten verlangen das aktuelle Passwort. Gib es hier ein, bevor du sie machst.',
  'acct.confirm_recent': 'Dieses Konto hat kein Passwort: Die Änderungen verlangen eine Bestätigung aus den letzten 10 Minuten (auch eine Anmeldung zählt). Bestätige auf einem der Wege unten und wiederhole dann die Aktion.',
  'acct.stepup_needed': 'Dieses Konto hat einen zweiten Faktor (TOTP oder Passkey) oder eine Team-Rolle: Wer die Anmeldung ändern will (Passkeys, TOTP, Passwort, verknüpfte Konten, Konten zusammenführen), muss zuerst den TOTP-Code oder den Passkey angeben. Eine Anmeldung mit Google, Microsoft oder Apple reicht nicht.',
  'acct.confirm_with': 'Mit {provider} bestätigen',
  'acct.confirmed': 'Bestätigt. Wiederhole die Aktion.',
  'acct.reauthed': 'Beim Anbieter bestätigt. Wiederhole die Aktion.',
  'acct.providers_title': 'Google, Microsoft und Apple',
  'acct.providers_none': 'Mit diesem Konto ist kein Login verknüpft.',
  'acct.providers_off': 'Dieser Server bietet keine Anmeldung mit Google, Microsoft oder Apple an.',
  'acct.provider_linked_at': 'verknüpft am {when}',
  'acct.provider_last_login': 'zuletzt angemeldet {when}',
  'acct.link': '{provider} verknüpfen',
  'acct.unlink': 'Verknüpfung lösen',
  'acct.unlink_confirm': 'Die Verknüpfung mit {provider} lösen?',
  'acct.linked': 'Login mit dem Konto verknüpft.',
  'acct.unlinked': 'Verknüpfung gelöst.',
  'acct.passkeys_title': 'Passkeys',
  'acct.passkeys_intro': 'Ein Passkey meldet ohne Passwort und ohne Code an und zählt als zweiter Faktor für die Rollen Admin, GM und Marshal.',
  'acct.passkeys_none': 'Keine Passkeys.',
  'acct.passkey_name': 'Name des neuen Passkeys',
  'acct.passkey_add': 'Passkey hinzufügen',
  'acct.passkey_added': 'Passkey hinzugefügt.',
  'acct.passkey_unsupported': 'Dieses Telefon unterstützt keine Passkeys (es braucht Android 14 oder neuer).',
  'acct.passkey_synced': 'synchronisiert',
  'acct.passkey_device': 'nur dieses Gerät',
  'acct.passkey_created': 'erstellt {when}',
  'acct.passkey_used': 'verwendet {when}',
  'acct.passkey_unused': 'noch nie verwendet',
  'acct.rename': 'Umbenennen',
  'acct.passkey_rename_label': 'Neuer Name des Passkeys',
  'acct.passkey_renamed': 'Name gespeichert.',
  'acct.passkey_remove': 'Entfernen',
  'acct.passkey_remove_confirm': 'Den Passkey {name} entfernen?',
  'acct.passkey_removed': 'Passkey entfernt.',
  'acct.pw_title': 'Passwort',
  'acct.pw_state_set': 'Dieses Konto hat ein Passwort.',
  'acct.pw_state_none': 'Dieses Konto hat kein Passwort.',
  'acct.pw_off': 'Die Anmeldung mit Passwort ist auf diesem Server abgeschaltet: Ein Passwort kann nicht gesetzt oder geändert werden.',
  'acct.pw_new': 'Neues Passwort',
  'acct.pw_set_button': 'Passwort setzen',
  'acct.pw_change_button': 'Passwort ändern',
  'acct.pw_changed':
      'Passwort gespeichert. Die anderen Sitzungen des Kontos sind beendet.',
  'acct.pw_remove': 'Ohne Passwort anmelden',
  'acct.pw_remove_confirm': 'Das Passwort dieses Kontos entfernen?',
  'acct.pw_removed': 'Passwort entfernt.',
  'acct.totp_title': 'TOTP-Code',
  'acct.totp_on': 'TOTP ist für dieses Konto aktiv.',
  'acct.totp_off': 'TOTP ist für dieses Konto nicht aktiv.',
  'acct.totp_enable': 'TOTP aktivieren',
  'acct.totp_enrol_intro': 'Füge dieses Geheimnis deiner Authenticator-App hinzu ({digits} Ziffern, alle {s} s ein neuer Code) und gib unten den Code ein, den die App zeigt.',
  'acct.totp_secret': 'Geheimnis',
  'acct.totp_uri': 'otpauth-Adresse (für Apps, die eine annehmen)',
  'acct.totp_confirm': 'Mit diesem Code aktivieren',
  'acct.totp_enabled': 'TOTP aktiviert.',
  'acct.totp_disable_intro': 'Zum Abschalten: der aktuelle Code der App, dazu das Passwort oben, wenn das Konto eines hat.',
  'acct.totp_disable': 'TOTP abschalten',
  'acct.totp_disabled': 'TOTP abgeschaltet.',
  'acct.oidc.already_linked': 'Dieses Konto hat diesen Login schon verknüpft.',
  'acct.oidc.identity_taken':
      'Dieser Login ist schon mit einem anderen Konto verknüpft.',
  'acct.oidc.provider_already_linked': 'Dieses Konto hat schon einen Login von diesem Anbieter. Löse zuerst die bestehende Verknüpfung.',
  'acct.oidc.identity_mismatch': 'Das ist nicht der mit diesem Konto verknüpfte Login. Nimm dasselbe Anbieterkonto.',
  'acct.e.last_login_method': 'Das ist die letzte Möglichkeit, sich bei diesem Konto anzumelden: Füge zuerst eine andere hinzu.',
  'acct.e.second_factor_required_by_role': 'Eine Rolle dieses Kontos braucht einen zweiten Faktor (TOTP oder Passkey): Behalte mindestens einen.',
  'acct.e.totp_required_by_role': 'Eine Rolle dieses Kontos braucht einen zweiten Faktor: Füge einen Passkey hinzu, bevor du TOTP abschaltest.',
  'acct.e.password_login_disabled': 'Die Anmeldung mit Passwort ist auf diesem Server abgeschaltet, ein Passwort kann nicht gesetzt oder geändert werden.',
  'acct.e.confirmation_required': 'Bestätige zuerst, dass du es bist (siehe Bestätigung oben), und wiederhole dann die Aktion.',
  'acct.e.mfa_required': 'Diese Aktion verlangt einen zweiten Faktor (TOTP oder Passkey): Bestätige im Bestätigungsfeld oben mit dem Code oder dem Passkey und wiederhole sie dann.',
  'acct.e.invalid_password': 'Falsches Passwort.',
  'acct.e.invalid_code': 'Falscher Code.',
  'acct.e.no_password': 'Dieses Konto hat kein Passwort.',
  'acct.e.identity_not_found':
      'Dieser Login ist mit diesem Konto nicht verknüpft.',
  'acct.e.passkey_not_found': 'Diesen Passkey gibt es nicht mehr.',
  'acct.e.too_many_passkeys':
      'Zu viele Passkeys für dieses Konto. Entferne zuerst einen.',
  'acct.e.passkey_exists': 'Dieser Passkey ist schon registriert.',
  'acct.e.passkey_invalid': 'Der Server hat diesen Passkey nicht akzeptiert.',
  'acct.e.invalid_passkey': 'Der Passkey wurde nicht akzeptiert.',
  'acct.e.invalid_challenge':
      'Die Passkey-Anfrage ist abgelaufen. Versuch es noch einmal.',
  'acct.e.name_invalid': 'Dieser Name ist ungültig.',
  'acct.e.totp_already_enabled': 'TOTP ist schon aktiv.',
  'acct.e.totp_not_pending': 'Starte zuerst die Aktivierung von TOTP.',
  'acct.e.totp_not_enabled': 'TOTP ist nicht aktiv.',
  'acct.e.no_passkey': 'Dieses Konto hat keine Passkeys.',
  'acct.e.password_too_short': 'Das Passwort ist zu kurz.',
  'acct.e.password_too_long': 'Das Passwort ist zu lang.',
  'acct.e.password_is_username':
      'Das Passwort darf nicht dem Kontonamen entsprechen.',
  'acct.e.password_breached':
      'Dieses Passwort taucht in bekannten Datenlecks auf. Wähle ein anderes.',
  'acct.e.provider_not_configured':
      'Diesen Login bietet dieser Server nicht an.',
  'acct.browser_unavailable':
      'Der Browser des Telefons konnte nicht geöffnet werden.',
  'acct.oidc.cancelled': 'Die Anmeldung wurde abgebrochen.',
  'acct.oidc.browser_unavailable': 'Der Browser des Telefons konnte nicht geöffnet werden, oder dieser Server nimmt keine Anmeldung über die App an.',
  'acct.waiting': 'Warten auf {provider} im Browser …',
  'acct.waiting_cancel': 'Abbrechen',
  'acct.open': 'Anmeldemöglichkeiten des Kontos',
  'acct.confirm_passkey': 'Mit einem Passkey bestätigen',
  'acct.confirm_code': 'TOTP-Code',
  'acct.confirm_code_button': 'Mit dem Code bestätigen',
  'acct.passkey_name_hint': 'Name des neuen Passkeys (optional)',
  'acct.passkey_here': 'Der Passkey liegt im Passwortmanager des Telefons.',
  'acct.code': 'Code der Authenticator-App',
  'acct.save': 'Speichern',
  'acct.cancel': 'Abbrechen',
  'acct.remove_confirm_yes': 'Entfernen',
  'acct.unlink_yes': 'Verknüpfung lösen',
  'acct.pw_remove_yes': 'Entfernen',
  'acct.copy': 'Kopieren',
  'acct.error_generic': 'Das hat nicht geklappt: {error}',
  'site.login_or': 'oder',
  'site.login_with': 'Mit {provider} anmelden',
  'site.login_passkey': 'Mit einem Passkey anmelden',
  'site.login_waiting': 'Warten auf die Anmeldung im Browser …',
  'site.login_waiting_cancel': 'Abbrechen',
  'site.account': 'Anmeldemöglichkeiten des Kontos',
  // Android props fetch signed mode packages from their controller (PKF-1).
  'propmodes.keys': 'Modus-Schlüssel für geladene Modi',
  'propmodes.keys_none':
      'Keine: Dieses Prop führt nur die in der App eingebauten Modi aus.',
  'propmodes.keys_set': '{n} Schlüssel: Ein Modus, den sie signieren, darf vom Controller geladen werden.',
  'propmodes.keys_set_one': '{n} Schlüssel: Ein Modus, den er signiert, darf vom Controller geladen werden.',
  'propmodes.keys_hint': 'Die öffentlichen Hälften (Base64, je 44 Zeichen) der Modus-Schlüssel, denen dieses Prop vertraut, einer pro Zeile, höchstens 4: wie die in die Firmware einer Feldbox eingebauten Modus-Schlüssel. Ein Spiel, dessen Modus die App nicht hat, wird nur dann vom Controller geladen, wenn ein Schlüssel dieser Liste ihn signiert hat. Füge keinen Schlüssel hinzu, den du nicht vom Projekt oder von deinem Verein bekommen hast.',
  'propmodes.keys_bad':
      'Jeder Schlüssel hat 44 Base64-Zeichen (32 Bytes); höchstens 4.',
  'propmodes.fetching': 'Der Modus des Spiels wird vom Controller geladen und seine Signatur geprüft …',
  'propmodes.err.no_key': 'Dieses Gerät vertraut keinem Modus-Schlüssel und nimmt deshalb keinen Modus vom Controller an. Füge in den Einstellungen den Schlüssel des Projekts oder deines Vereins hinzu.',
  'propmodes.err.unreachable': 'Der Controller war mit dem Zertifikat des Feldes nicht erreichbar. Verbinde dich mit dem WLAN des Feldes und versuche es erneut.',
  'propmodes.err.not_offered': 'Der Controller bietet {mode} nicht an, oder das Spiel hat schon begonnen. Bitte die Orga, ihn signiert zu senden oder eingebaute Modi zu nehmen.',
  'propmodes.err.download': 'Der Download von {mode} ist abgebrochen oder hatte nicht die angekündigte Größe. Versuche es erneut.',
  'propmodes.err.bad_release': 'Abgelehnt: Die signierte Freigabe von {mode} hat nicht die erlaubte Form. Sie wurde nicht ausgeführt.',
  'propmodes.err.bad_signature': 'Abgelehnt: {mode} ist nicht signiert oder nicht von einem Schlüssel, dem dieses Gerät vertraut. Er wurde nicht ausgeführt.',
  'propmodes.err.kind':
      'Abgelehnt: {mode} ist keine Art von Paket, die ein Prop ausführt.',
  'propmodes.err.tier':
      'Abgelehnt: {mode} braucht ein leistungsfähigeres Gerät als dieses.',
  'propmodes.err.builtin': 'Abgelehnt: {mode} hat die Kennung eines in die App eingebauten Modus; diese werden nie ersetzt.',
  'propmodes.err.too_big':
      'Abgelehnt: {mode} ist für ein Prop zu groß (höchstens 256 KiB).',
  'propmodes.err.bad_hash': 'Abgelehnt: {mode} ist nicht die signierte Datei. Sie wurde nicht ausgeführt.',
  'propmodes.err.bad_archive': 'Abgelehnt: Das Paket von {mode} ist beschädigt oder hat nicht die erlaubte Form. Es wurde nicht ausgeführt.',
  'propmodes.err.load': 'Abgelehnt: {mode} lässt sich in der Sandbox nicht laden. Er wurde nicht ausgeführt.',
  'propmodes.err.no_space': 'Kein Platz für {mode}: Das Handy behält höchstens 8 geladene Modi, insgesamt 512 KiB.',
  'propmodes.err.other': 'Der Modus konnte nicht geladen werden ({mode}).',
  // The membership texts of a field outside Portugal (decision MEM-4)
  'apd.section_m': 'Verbandsmitgliedschaft',
  'apd.accepts_any_m': 'Jeder Verband wird akzeptiert.',
  'apd.accepts_m': 'Akzeptierte Verbände: {list}',
  'apd.pick_m': 'Dein Verband',
  'apd.need_number_m': 'Dieses Feld verlangt deine Mitgliedsnummer.',
  'apd.status.not_accepted_m': 'Verband hier nicht akzeptiert',
  'site.err.membership_missing_m':
      'Dieses Feld braucht für die Anmeldung deine Mitgliedsnummer.',
  'site.err.apd_not_accepted_m': 'Dieses Feld akzeptiert diesen Verband nicht.',
  // The registration import on the phone controller's own screen (decision PIM-1);
  // the file and row texts are the console's (checkin_import in its i18n).
  'ctl.import': 'Anmeldeliste',
  'ctl.import_hint': 'Für ein Feld ohne Feldserver: Eine Anmeldeliste (CSV oder JSON) einer anderen Plattform als erwartete Spielende dieses Spiels importieren. Erst prüfen; bis zum Importieren ändert sich nichts.',
  'ctl.import_open': 'Anmeldeliste importieren',
  'ctl.import_none':
      'Starte ein Spiel, um eine Anmeldeliste darin zu importieren.',
  'ctl_import.pick': 'Datei wählen',
  'ctl_import.pick_again': 'Andere Datei wählen',
  'ctl_import.picked': 'Datei: {name}',
  'ctl_import.no_file': 'Noch keine Datei gewählt.',
  'ctl_import.no_picker': 'Dieses Telefon kann hier keine Dateiauswahl öffnen. Importiere die Liste stattdessen in der GM-Konsole in einem Browser.',
  'ctl_import.offline': 'Der Controller hat nicht geantwortet. Läuft er?',
  'ctl_import.failed': 'Der Controller hat die Liste abgelehnt: {detail}',
  'ctl_import.rows_more': '{n} weitere Zeilen werden nicht angezeigt.',
  'ctl_import.rows_more_one': '{n} weitere Zeile wird nicht angezeigt.',
  'ctl_import.title': 'Anmeldeliste importieren',
  'ctl_import.intro': 'Für ein Feld ohne Feldserver: Eine Anmeldeliste einer anderen Plattform (CSV oder JSON, im Importformat des Feldservers) wird zu den erwarteten Spielenden dieses Spiels, und ein Marshal hakt jede Person bei der Ankunft ab. Gelesen werden nur display_name, external_ref, team_preference, federation_number und replicas; jede andere Spalte (eine E-Mail, eine Telefonnummer) wird nur genannt, nie gelesen.',
  'ctl_import.source': 'Quelle',
  'ctl_import.source_hint': 'Der Name der anderen Plattform (a-z, 0-9, Punkt, Bindestrich, Unterstrich). Dieselbe Quelle und dasselbe external_ref aktualisieren dieselbe Person.',
  'ctl_import.basis': 'Das Feld ist für die Liste verantwortlich: Es hat eine eigene Rechtsgrundlage, die Daten dieser Spielenden zu speichern.',
  'ctl_import.check': 'Datei prüfen',
  'ctl_import.run': 'Importieren',
  'ctl_import.order': 'Erst prüfen: Bis zum Importieren ändert sich nichts.',
  'ctl_import.checked': 'Geprüft, noch nichts importiert.',
  'ctl_import.imported': 'Importiert.',
  'ctl_import.counts': '{rows} Zeilen: {created} neu, {updated} geändert, {unchanged} unverändert, {skipped} übersprungen, {refused} abgelehnt.',
  'ctl_import.counts_one': '{rows} Zeile: neu {created}, geändert {updated}, unverändert {unchanged}, übersprungen {skipped}, abgelehnt {refused}.',
  'ctl_import.ignored': 'Nicht gelesene Spalten: {names}',
  'ctl_import.more': 'und {n} weitere',
  'ctl_import.missing': '{n} importierte Spielende, die noch nicht angekommen sind, fehlen in dieser Datei (sie bleiben).',
  'ctl_import.missing_one': '{n} importierte Person, die noch nicht angekommen ist, fehlt in dieser Datei (sie bleibt).',
  'ctl_import.row': 'Zeile',
  'ctl_import.result': 'Ergebnis',
  'ctl_import.line': 'Zeile {n}',
  'ctl_import.done': 'Importiert: {created} neu, {updated} geändert.',
  'ctl_import.results.created': 'neu',
  'ctl_import.results.updated': 'geändert',
  'ctl_import.results.unchanged': 'unverändert',
  'ctl_import.results.skipped': 'übersprungen',
  'ctl_import.results.refused': 'abgelehnt',
  'ctl_import.codes.empty': 'die Datei ist leer',
  'ctl_import.codes.display_name_column_missing':
      'die Spalte display_name fehlt',
  'ctl_import.codes.column_twice': 'eine Spalte doppelt',
  'ctl_import.codes.encoding_invalid': 'die Datei ist kein UTF-8-Text',
  'ctl_import.codes.csv_invalid': 'kein gültiges CSV',
  'ctl_import.codes.json_invalid':
      'kein gültiges JSON (eine Liste von Objekten)',
  'ctl_import.codes.too_large': 'die Datei ist größer als 1 MiB',
  'ctl_import.codes.too_many_rows': 'mehr als 5.000 Zeilen',
  'ctl_import.codes.format_invalid': 'keine CSV- oder JSON-Datei',
  'ctl_import.codes.source_invalid': 'die Quelle ist ungültig (a-z, 0-9, Punkt, Bindestrich, Unterstrich; nicht "site")',
  'ctl_import.codes.basis_not_confirmed':
      'bestätigen, dass das Feld eine eigene Grundlage für die Liste hat',
  'ctl_import.codes.game_ended': 'das Spiel ist beendet',
  'ctl_import.codes.row_length':
      'die Zeile hat nicht so viele Zellen wie die Kopfzeile',
  'ctl_import.codes.row_not_object': 'kein Objekt',
  'ctl_import.codes.display_name_invalid':
      'Name fehlt oder nicht 1 bis 32 Zeichen in einer Zeile',
  'ctl_import.codes.external_ref_invalid': 'external_ref über 128 Zeichen',
  'ctl_import.codes.team_preference_invalid': 'kein Team dieses Spiels',
  'ctl_import.codes.federation_number_invalid': 'Nummer über 32 Zeichen',
  'ctl_import.codes.federation_number_required':
      'dieses Feld verlangt die Nummer',
  'ctl_import.codes.replicas_invalid':
      'Repliken nicht im Format Typ:Klasse[:Marke und Modell]|…',
  'ctl_import.codes.replicas_not_asked':
      'dieses Spiel nimmt keine angegebenen Repliken an',
  'ctl_import.codes.too_many_replicas': 'mehr Repliken, als das Feld erlaubt',
  'ctl_import.codes.replica_type_invalid': 'Replikentyp unbekannt',
  'ctl_import.codes.replica_class_invalid':
      'Replikenklasse nicht in den Grenzwerten des Feldes',
  'ctl_import.codes.make_model_invalid': 'Marke und Modell über 64 Zeichen',
  'ctl_import.codes.external_ref_twice': 'external_ref doppelt in der Datei',
  'ctl_import.codes.already_arrived': 'schon angekommen: nicht geändert',
  'ctl_import.codes.removed': 'entfernt: nicht geändert',
  'ctl_import.codes.no_external_ref':
      'kein external_ref: wird jedes Mal neu hinzugefügt',
  'ctl_import.codes.federation_number_dropped':
      'Nummer nicht gespeichert: dieses Feld verlangt keine',
  'player.buzz_title': 'Atalaia: Spiel wird verfolgt',
  'player.buzz_text':
      'Vibriert bei Spielereignissen, auch wenn die App geschlossen ist',
  'player.saved': 'Gemerkte Felder',
  'player.saved_forget': 'Dieses Feld vergessen',
  'acct.oidc.notice_required': 'Um ein neues Konto anzulegen, setze zuerst das Häkchen, dass du den Datenschutzhinweis gelesen hast (Feld unter den Anbieter-Schaltflächen), und wähle den Anbieter dann noch einmal.',
  'acct.oidc.age_confirmation_required': 'Für ein Konto musst du mindestens 16 Jahre alt sein. Jüngere Spielende checken am Spielfeld ohne Konto ein, nach den Regeln des Spielfelds für Eltern oder Erziehungsberechtigte. Wenn du 16 oder älter bist, setze das Häkchen für das Alter (unter den Anbieter-Schaltflächen) und wähle den Anbieter noch einmal.',
  'site.err.age_confirmation_required': 'Für ein Konto musst du mindestens 16 Jahre alt sein. Jüngere Spielende checken am Spielfeld ohne Konto ein, nach den Regeln des Spielfelds für Eltern oder Erziehungsberechtigte.',
  'site.err.notice_required': 'Öffne und lies den Datenschutzhinweis und setze dann das Häkchen, dass du ihn gelesen hast.',
  'site.err.username_invalid': 'Der Benutzername braucht 3 bis 64 Buchstaben, Ziffern, Punkte, Bindestriche oder Unterstriche und beginnt mit einem Buchstaben oder einer Ziffer.',
  'site.err.username_reserved':
      'Dieser Benutzername ist reserviert: Wähle einen anderen.',
  'site.err.email_invalid': 'Diese E-Mail-Adresse ist ungültig.',
  'site.err.username_or_email_taken':
      'Dieser Benutzername oder diese E-Mail-Adresse ist schon vergeben.',
  'site.err.quota_exceeded': 'Dieses Spielfeld hat sein Limit an Konten erreicht. Sprich mit der Orga des Spielfelds.',
  'site.signup_open': 'Konto anlegen',
  'site.signup_title': 'Konto bei {host} anlegen',
  'site.signup_intro': 'Mit einem Konto meldest du dich zu Spielen an und siehst deinen Verlauf. Öffne zuerst den Datenschutzhinweis und lies ihn, dann bestätige unten. Jünger als 16? Du brauchst kein Konto: Check in am Spielfeld.',
  'site.signup_email': 'E-Mail (optional)',
  'site.signup_create': 'Konto anlegen',
  'site.signup_no_notice': 'Dieser Server hat seinen Datenschutzhinweis noch nicht veröffentlicht, deshalb kann hier noch kein Konto angelegt werden. Frag die Orga des Spielfelds.',
  'site.new_account_hint': 'Neu hier? Um ein Konto anzulegen, lies den Hinweis und setze beide Häkchen.',
  'site.login_notice': 'Ich habe den Datenschutzhinweis gelesen.',
  'site.login_notice_first': 'Öffne zuerst oben den Datenschutzhinweis.',
  'site.login_age': 'Ich bin 16 Jahre alt oder älter. Jüngere Spielende checken am Spielfeld ohne Konto ein, nach den Regeln des Spielfelds für Eltern oder Erziehungsberechtigte.',
  'privacy.title': 'Datenschutzhinweis',
  'privacy.read': 'Datenschutzhinweis lesen',
  'privacy.version': 'Version {version}',
  'privacy.lang_fallback':
      'Diesen Hinweis gibt es nicht auf {requested}: angezeigt auf {shown}.',
  'privacy.none': 'Der Server hat den Text des Datenschutzhinweises noch nicht veröffentlicht. Frag die Orga des Spielfelds.',
  'privacy.intro_outdated': 'Der Datenschutzhinweis hat sich seit der Version geändert, die diesem Konto zuletzt gezeigt wurde (Version {old}, jetzt {version}). Lies den Hinweis und bestätige, dass du ihn gesehen hast. Das Konto funktioniert weiter wie bisher.',
  'privacy.intro_missing': 'Es ist nicht vermerkt, dass dieses Konto den Datenschutzhinweis (Version {version}) gesehen hat. Lies den Hinweis und bestätige, dass du ihn gesehen hast.',
  'privacy.read_and_confirm': 'Lesen und bestätigen',
  'privacy.accept': 'Ich habe den Datenschutzhinweis gelesen.',
  'privacy.confirm': 'Bestätigen',
  'privacy.tick_first':
      'Setze zuerst das Häkchen, dass du den Hinweis gelesen hast.',
  'privacy.done': 'Vermerkt: Der Hinweis wurde gesehen.',
  'privacy.changed': 'Der Hinweis hat sich inzwischen geändert. Lies die neue Version und bestätige erneut.',
  'site.err.notice_version_changed': 'Der Datenschutzhinweis hat sich inzwischen geändert. Öffne ihn, lies die neue Version und versuche es erneut.',
  'acct.oidc.notice_version_changed': 'Der Datenschutzhinweis hat sich inzwischen geändert. Öffne ihn, lies die neue Version und versuche es erneut.',
  'site.err.privacy_notice_unpublished': 'Dieser Server hat seine Datenschutzerklärung noch nicht veröffentlicht und legt deshalb keine neuen Konten an. Bestehende Konten melden sich wie gewohnt an. Sag es den Betreibenden des Servers.',
  'acct.oidc.privacy_notice_unpublished': 'Dieser Server hat seine Datenschutzerklärung noch nicht veröffentlicht und legt deshalb keine neuen Konten an. Bestehende Konten melden sich wie gewohnt an. Sag es den Betreibenden des Servers.',
  'hub.title': 'Chrono-Freigabe',
  'hub.open': 'Chrono-Freigabe zwischen Spielfeldern',
  'hub.intro': 'Wenn du auf mehreren Spielfeldern dieses Servers spielst, kannst du deine Konten verknüpfen, damit jedes Feld die Chrono-Prüfungen sieht, die du auf einem anderen bestanden hast (nur lesend). Jedes Feld braucht weiterhin deine Zustimmung.',
  'hub.not_hosted':
      'Dieser Server hat nur ein Spielfeld: Es gibt nichts zu verknüpfen.',
  'hub.linked': 'Konto verknüpft seit {when}.',
  'hub.unlinked': 'Dieses Konto ist noch nicht mit deinen Konten auf anderen Feldern verknüpft.',
  'hub.sharing_on':
      'Freigabe aktiv: Die anderen Felder sehen deine Chrono-Prüfungen.',
  'hub.sharing_off': 'Noch keine Freigabe: Deine Zustimmung auf diesem Feld fehlt, oder das Feld hat die Freigabe ausgeschaltet.',
  'hub.consent_hint': 'Die Freigabe braucht deine Zustimmung auf jedem Feld und den Schalter des Feldes selbst.',
  'hub.make_title': 'Code erzeugen',
  'hub.make_text': 'Erzeuge einen Code und gib ihn in deinem Konto auf dem anderen Feld ein.',
  'hub.make': 'Code erzeugen',
  'hub.code_note': 'Gilt {minutes} Minuten und kann einmal benutzt werden. Er wird nicht noch einmal angezeigt.',
  'hub.copy': 'Kopieren',
  'hub.enter_title': 'Code eines anderen Feldes eingeben',
  'hub.enter_text': 'Erzeuge einen Code in deinem Konto auf dem anderen Feld und gib ihn hier ein.',
  'hub.enter_label': 'Code vom anderen Feld',
  'hub.link': 'Verknüpfen',
  'hub.code_needed': 'Gib den Code ein.',
  'hub.linked_ok': 'Konten verknüpft.',
  'hub.unlink_title': 'Verknüpfung lösen',
  'hub.unlink_text': 'Beim Lösen sind die Chrono-Daten dieses Feldes für die anderen Felder nicht mehr sichtbar.',
  'hub.unlink': 'Verknüpfung lösen',
  'hub.unlink_confirm': 'Verknüpfung der Konten lösen?',
  'hub.unlink_body':
      'Die anderen Felder sehen die Chrono-Daten dieses Feldes nicht mehr.',
  'hub.unlink_yes': 'Lösen',
  'hub.unlinked_ok': 'Verknüpfung gelöst.',
  'hub.e.invalid_code':
      'Der Code ist ungültig, abgelaufen oder wurde schon benutzt.',
  'hub.e.already_linked': 'Dieses Konto ist schon mit einer anderen Person verknüpft. Löse die Verknüpfung zuerst.',
  'hub.e.person_already_linked_here':
      'Diese Person hat auf diesem Feld schon ein verknüpftes Konto.',
  'hub.e.not_linked': 'Dieses Konto ist nicht verknüpft.',
  'hub.e.too_many_requests': 'Zu viele Versuche: Warte einen Moment.',
  'hub.e.field_not_found': 'Der Server hat das Feld nicht gefunden.',
  'hub.e.not_hosted': 'Dieser Server hat nur ein Spielfeld.',
  'hub.consent_title': 'Deine Zustimmung auf diesem Feld',
  'hub.consent_text': 'Die Verknüpfung allein teilt nichts: Gib deine Zustimmung auf diesem Feld (und auf dem anderen, in dessen Konto) oder widerrufe sie.',
  'hub.consent_open': 'Zustimmung geben oder widerrufen',
  'mychrono.open': 'Meine Chrono-Messungen und die Freigabe',
  'mychrono.title': 'Meine Chrono-Messungen',
  'mychrono.intro': 'Deine Chrono-Aufzeichnungen auf jedem Feld, auf dem dein Konto eine Spiel-ID hat, so wie die Marshals sie signiert haben, und deine Zustimmung, Feld für Feld, sie mit anderen Feldern zu teilen. Die App speichert nichts: Sie fragt jedes Mal die Seite.',
  'mychrono.sharing_title': 'Freigabe an andere Felder',
  'mychrono.sharing_text': 'Freiwillig und aus, bis du sie einschaltest. Wenn zwei Felder die Freigabe eingeschaltet haben und du auf beiden zustimmst, kann die Orga des anderen Feldes deine signierten Chrono-Messungen sehen (nur lesend), um die Geschichte einer Replik zu kennen. Verstöße, Entscheidungen und Namen gehen nie über, und die IDs verschiedener Felder werden nie abgeglichen: Nur dein Konto verbindet sie. Jedes Feld ist eine eigene Zustimmung; du kannst sie jederzeit widerrufen, und die Kopien der anderen Felder verschwinden sofort.',
  'mychrono.fields_title': 'Felder',
  'mychrono.none': 'Dein Konto hat noch auf keinem Feld eine Spiel-ID und keine Zustimmung zur Freigabe.',
  'mychrono.field_unknown': 'Ein anderes Feld',
  'mychrono.no_player_id': 'Hier gibt es keine Chrono-Aufzeichnungen von dir (keine Spiel-ID mit diesem Konto verknüpft).',
  'mychrono.player_id': 'Spiel-ID {id}',
  'mychrono.readings_n': '{n} Messungen',
  'mychrono.readings_n_one': '{n} Messung',
  'mychrono.replicas_n': '{n} Repliken',
  'mychrono.replicas_n_one': '{n} Replik',
  'mychrono.consent_switch':
      'Meine Chrono-Messungen dieses Feldes mit anderen Feldern teilen',
  'mychrono.consent_on': 'Zustimmung gegeben. Geteilt wird nur mit Feldern, auf denen du ebenfalls zugestimmt hast und die Freigabe an ist.',
  'mychrono.consent_off':
      'Keine Zustimmung: Von diesem Feld wird nichts geteilt.',
  'mychrono.give_title': 'Zustimmung auf {field}?',
  'mychrono.give_body': 'Ich stimme zu, dass die signierten Chrono-Messungen, die dieses Feld von mir hat, der Orga der anderen Felder gezeigt werden dürfen, auf denen ich ebenfalls zustimme und die Freigabe an ist, und deren Messungen diesem Feld. Ich kann diese Zustimmung jederzeit widerrufen.',
  'mychrono.give_yes': 'Ich stimme zu',
  'mychrono.withdraw_title': 'Zustimmung auf {field} widerrufen?',
  'mychrono.withdraw_body': 'Die Chrono-Messungen dieses Feldes sind für die anderen Felder sofort nicht mehr sichtbar, und deren Controller löschen die Kopien, die sie geholt haben.',
  'mychrono.withdraw_yes': 'Widerrufen',
  'mychrono.given_ok': 'Zustimmung gespeichert.',
  'mychrono.withdrawn_ok': 'Zustimmung widerrufen.',
  'mychrono.field_intro': 'Jede Messung so, wie der Marshal sie signiert hat. Die Repliken und Grenzwerte sind die des Feldes: Frag die Orga zu allem hier.',
  'mychrono.replicas': 'Repliken',
  'mychrono.no_replicas': 'Das Feld hat keine Replik für dich registriert.',
  'mychrono.readings': 'Messungen',
  'mychrono.no_readings': 'Keine Messungen von dir auf diesem Feld.',
  'mychrono.reading': '{j} J · {mps} m/s · {g} g BB',
  'mychrono.type.checkin': 'Check-in',
  'mychrono.type.spotcheck': 'Stichprobe',
  'mychrono.type.retest': 'Nachmessung',
  'mychrono.outcome.pass': 'Bestanden',
  'mychrono.outcome.fail': 'Nicht bestanden',
  'mychrono.outcome.warn': 'Warnung',
  'mychrono.outcome.unjudged': 'Nicht bewertet',
  'mychrono.replica_unknown': 'Replik nicht erfasst',
  'mychrono.violations': 'Über dem Grenzwert',
  'mychrono.no_violations': 'Keine.',
  'mychrono.violation.over_limit':
      'Über dem Grenzwert: {j} J (Grenzwert {limit} J)',
  'mychrono.violation.over_tolerance':
      'Über der Toleranz: {j} J (Grenzwert {limit} J)',
  'mychrono.staff.none': 'Die Orga hat noch nichts eingetragen',
  'mychrono.staff.warning': 'Verwarnung',
  'mychrono.staff.pulled': 'Replik aus dem Spiel genommen',
  'mychrono.staff.ban': 'Sperre',
  'mychrono.ban_active': 'Sperre aktiv',
  'mychrono.ban_until': 'Sperre bis {when}',
  'mychrono.refused': 'Die Seite hat {n} für dich gesendete Messungen abgelehnt (zum Beispiel, weil sie die Signatur nicht prüfen konnte). Sie zählen nicht.',
  'mychrono.refused_one': 'Die Seite hat {n} für dich gesendete Messung abgelehnt (zum Beispiel, weil sie die Signatur nicht prüfen konnte). Sie zählt nicht.',
  'mychrono.e.field_not_found': 'Die Seite hat dieses Feld nicht mehr.',
  'club.open': 'Clubs',
  'club.title': 'Clubs',
  'club.intro': 'Ein Club ist das Profil eines Teams auf dieser Seite: Name, Farbe, Beschreibung und die Felder, auf denen es spielt. Alle mit einem Konto können einen anlegen. Wer zu einem Club gehört, sehen nur seine Mitglieder.',
  'club.list_title': 'Deine Clubs',
  'club.none': 'Du bist noch in keinem Club.',
  'club.invites_waiting': '{n} Club-Einladungen warten auf dich.',
  'club.invites_waiting_one': '{n} Club-Einladung wartet auf dich.',
  'club.invites_open': 'Ansehen',
  'club.new': 'Neuer Club',
  'club.mine_title': 'Mitgliedschaften und Einladungen',
  'club.mine_intro': 'Die Clubs, zu denen du gehörst, und deine Einladungen. Du trittst einem Club erst bei, wenn du annimmst, und kannst jederzeit austreten.',
  'club.invites_title': 'Einladungen',
  'club.invites_none': 'Keine Einladungen.',
  'club.invited_as': 'Einladung als {role}',
  'club.accept': 'Annehmen',
  'club.decline': 'Ablehnen',
  'club.decline_confirm': 'Einladung von {club} ablehnen?',
  'club.declined_ok': 'Einladung von {club} abgelehnt.',
  'club.joined_ok': 'Du bist {club} beigetreten.',
  'club.memberships_title': 'Deine Mitgliedschaften',
  'club.memberships_none': 'Du bist noch in keinem Club.',
  'club.member_since': 'seit {when}',
  'club.leave': 'Austreten',
  'club.leave_confirm': 'Aus {club} austreten?',
  'club.leave_body': 'Um zurückzukommen, muss dich eine Person aus der Club-Verwaltung neu einladen.',
  'club.left_ok': 'Du bist aus {club} ausgetreten.',
  'club.role.admin': 'Admin',
  'club.role.member': 'Mitglied',
  'club.page_public': 'Öffentliche Seite an',
  'club.page_private': 'Öffentliche Seite aus',
  'club.page_hidden':
      'Öffentliche Seite von der Server-Verwaltung ausgeblendet',
  'club.hidden_note': 'Die Server-Verwaltung hat die öffentliche Seite dieses Clubs von der Seite genommen. Die Felder, die sein Team gespeichert haben, behalten es.',
  'club.hidden_reason': 'Die Server-Verwaltung hat die öffentliche Seite dieses Clubs von der Seite genommen: {reason}',
  'club.fields_title': 'Wo er spielt',
  'club.fields_none': 'Noch kein Feld hat ein Team dieses Clubs gespeichert.',
  'club.field_public': 'Feld mit öffentlicher Seite',
  'club.field_private': 'Feld ohne öffentliche Seite',
  'club.members_title': 'Mitglieder',
  'club.members_hint': 'Nur die Mitglieder des Clubs sehen diese Liste.',
  'club.you': '{user} (du)',
  'club.invited': 'Einladung noch nicht angenommen',
  'club.make_admin': 'Zu Admin machen',
  'club.make_member': 'Zu Mitglied machen',
  'club.remove': 'Entfernen',
  'club.cancel_invite': 'Einladung zurückziehen',
  'club.remove_confirm': '{user} aus dem Club entfernen?',
  'club.removed_ok': '{user} ist nicht mehr im Club.',
  'club.role_ok': '{user} hat jetzt die Rolle {role}.',
  'club.invite_title': 'Jemanden einladen',
  'club.invite_text': 'Gib den Benutzernamen des Kontos dieser Person auf dieser Seite ein. Sie tritt bei, sobald sie annimmt.',
  'club.invite_user': 'Benutzername',
  'club.invite_role': 'Rolle',
  'club.invite': 'Einladen',
  'club.invite_needed': 'Gib einen Benutzernamen ein.',
  'club.invited_ok': '{user} eingeladen.',
  'club.admin_title': 'Der Club',
  'club.images_on_site':
      'Logo und Wappen lädst du auf den Orga-Seiten der Seite hoch (Clubs).',
  'club.edit': 'Club ändern',
  'club.delete': 'Club löschen',
  'club.delete_confirm': '{club} löschen?',
  'club.delete_body': 'Seine Seite, seine Mitglieder und die von Feldern gespeicherten Teams des Clubs werden mit gelöscht. Das lässt sich nicht rückgängig machen.',
  'club.deleted_ok': '{club} gelöscht.',
  'club.saved_ok': 'Gespeichert.',
  'club.new_intro': 'Du wirst Admin des Clubs. Seine öffentliche Seite bleibt aus, bis du sie einschaltest.',
  'club.name': 'Name',
  'club.short_name': 'Kurzname',
  'club.short_name_hint':
      'Bis zu 32 Zeichen: So zeigen die Controller das Team des Clubs.',
  'club.slug': 'Adresse (Slug)',
  'club.slug_hint': 'Kleinbuchstaben, Ziffern und Bindestriche; die öffentliche Seite ist /c/ gefolgt davon. Sie lässt sich später nicht ändern.',
  'club.description': 'Beschreibung',
  'club.colour': 'Farbe',
  'club.colour_hint': '#rrggbb, zum Beispiel #2e7d32 (optional)',
  'club.public_page': 'Öffentliche Seite',
  'club.public_page_hint': 'Zeigt Name, Farbe, Wappen, Logo und Beschreibung des Clubs auf der Seite, nie seine Mitglieder.',
  'club.create': 'Club anlegen',
  'club.form_needed': 'Name, Kurzname und Adresse werden gebraucht.',
  'club.e.club_not_found':
      'Diesen Club gibt es nicht, oder seine Seite ist nicht öffentlich.',
  'club.e.club_admin_required': 'Das kann nur ein Admin des Clubs.',
  'club.e.slug_invalid': 'Diese Adresse ist ungültig: Kleinbuchstaben, Ziffern und Bindestriche, Anfang und Ende ein Buchstabe oder eine Ziffer.',
  'club.e.slug_taken': 'Ein anderer Club hat diese Adresse schon.',
  'club.e.too_many_clubs':
      'Du verwaltest schon 10 Clubs, die du angelegt hast: Das ist die Grenze.',
  'club.e.name_invalid':
      'Der Name ist ungültig (1 bis 128 Zeichen in einer Zeile).',
  'club.e.short_name_invalid':
      'Der Kurzname ist ungültig (1 bis 32 Zeichen in einer Zeile).',
  'club.e.description_invalid':
      'Die Beschreibung ist zu lang oder enthält unzulässige Zeichen.',
  'club.e.colour_invalid': 'Die Farbe muss #rrggbb sein, zum Beispiel #2e7d32.',
  'club.e.role_invalid': 'Diese Rolle gibt es nicht.',
  'club.e.user_not_found': 'Kein Konto hat diesen Benutzernamen.',
  'club.e.last_admin': 'Ein Club behält immer mindestens einen Admin: Mach zuerst eine andere Person zu Admin.',
  'club.e.member_not_found': 'Diese Person ist nicht mehr im Club.',
  'club.e.invitation_not_found': 'Diese Einladung gibt es nicht mehr.',

  // Meine Repliken, das Arsenal (RFC Profil, Schritt 1)
  'arsenal.title': 'Meine Repliken',
  'arsenal.intro': 'Deine Repliken, nur auf diesem Handy gespeichert. Typ, Klasse sowie Hersteller und Modell meldest du auf einem Feld an. Spitzname, Notizen, Foto, Gewichte und Loadouts bleiben auf diesem Handy: Kein Feld und kein Site-Server sieht sie.',
  'arsenal.none': 'Noch keine Repliken.',
  'arsenal.full': 'Dieses Handy speichert bis zu {max} Repliken: Entferne eine, um eine neue hinzuzufügen.',
  'arsenal.loadouts_count': '{n} Loadouts',
  'arsenal.loadouts_count_one': '{n} Loadout',
  'arsenal.edit': 'Bearbeiten',
  'arsenal.details': 'Details',
  'arsenal.declared_as': 'Was ein Feld bei der Anmeldung bekommt',
  'arsenal.nickname': 'Spitzname (optional)',
  'arsenal.notes': 'Notizen (optional)',
  'arsenal.bb_weight': 'Übliches BB-Gewicht',
  'arsenal.bb_none': 'Nicht angegeben',
  'arsenal.bb_value': '{g} g',
  'arsenal.weight': 'Gewicht der Replik, kg (optional)',
  'arsenal.weight_value': '{kg} kg',
  'arsenal.carried_value': '{kg} kg getragen',
  'arsenal.bad_number': 'Eine Zahl von {min} bis {max}.',
  'arsenal.delete': 'Aus meinen Repliken entfernen',
  'arsenal.delete_title': 'Diese Replik entfernen?',
  'arsenal.delete_text': 'Sie verschwindet mit Foto und Loadouts von diesem Handy. Was auf einem Feld angemeldet wurde, bleibt dort.',
  'arsenal.delete_yes': 'Entfernen',
  'arsenal.photo_take': 'Foto aufnehmen',
  'arsenal.photo_pick': 'Aus der Galerie wählen',
  'arsenal.photo_remove': 'Foto entfernen',
  'arsenal.photo_note': 'Das Foto bleibt im privaten Speicher der App auf diesem Handy und wird nirgendwohin gesendet.',
  'arsenal.photo_failed': 'Dieses Foto lässt sich nicht verwenden.',
  'arsenal.photo_unavailable':
      'Dieses Handy bietet der App weder Kamera noch Galerie.',
  'arsenal.loadouts': 'Loadouts',
  'arsenal.loadout_add': 'Loadout hinzufügen',
  'arsenal.loadout_edit': 'Loadout bearbeiten',
  'arsenal.loadout_name': 'Name',
  'arsenal.loadout_context': 'Für',
  'arsenal.context_cqb': 'CQB',
  'arsenal.context_outdoor': 'Outdoor',
  'arsenal.context_milsim': 'Milsim',
  'arsenal.context_other': 'Sonstiges',
  'arsenal.loadout_mags': 'Magazine (optional)',
  'arsenal.loadout_extra': 'Mitgetragene Ausrüstung, kg (optional)',
  'arsenal.loadout_none': 'Noch keine Loadouts.',
  'arsenal.loadout_full': 'Höchstens {max} Loadouts pro Replik.',
  'arsenal.loadout_delete': 'Loadout entfernen',
  'arsenal.mags_value': '{n} Magazine',
  'arsenal.mags_value_one': '{n} Magazin',
  'arsenal.need_name': 'Es braucht einen Namen.',
  // --- Profile on the site server (RFC 0000 increment 9): one contiguous block ---
  'profile.open': 'Mein Spielprofil',
  'profile.title': 'Mein Spielprofil',
  'profile.intro': 'Freiwillig. Nur angemeldete Konten auf diesem Site-Server sehen dein Profil. Öffentliche Seiten und Ranglisten zeigen das Callsign, nie das Foto.',
  'profile.cleared': 'Das Team des Spielfelds hat dein Callsign am {when} entfernt. Wähle ein anderes, wenn du magst.',
  'profile.cs_title': 'Callsign',
  'profile.cs_text': 'Der Name, den andere sehen. Er ist nicht dein Benutzername, der ein privater Anmeldename bleibt. Ohne Callsign gibt es keinen öffentlichen Auftritt: keine erhaltenen Kudos, keine Ranglisten.',
  'profile.cs_label': 'Callsign',
  'profile.cs_rules': '2 bis 24 Zeichen: Buchstaben und Ziffern jeder Schrift, Leerzeichen, - _ und . ; kein Leerzeichen am Anfang oder Ende und keine zwei Leerzeichen hintereinander. Groß- und Kleinschreibung zählen als dasselbe Callsign, und jedes gibt es auf einem Server nur einmal.',
  'profile.cs_current': 'Dein Callsign: {call_sign}',
  'profile.cs_none': 'Noch kein Callsign.',
  'profile.cs_save': 'Callsign speichern',
  'profile.cs_saved': 'Callsign gespeichert.',
  'profile.cs_remove': 'Callsign entfernen',
  'profile.cs_removed': 'Callsign entfernt.',
  'profile.cs_remove_title': 'Callsign entfernen?',
  'profile.cs_remove_text': 'Kudos und Ranglisten zeigen dich dann nicht mehr.',
  'profile.cs_remove_yes': 'Entfernen',
  'profile.photo_title': 'Foto',
  'profile.photo_text': 'Ein Foto, freiwillig. Es bleibt auf diesem Handy, bis du es hochlädst. Ein erkennbares Gesicht sind personenbezogene Daten: Nach dem Hochladen sehen das Foto die anderen Konten auf diesem Site-Server, die dein Callsign sehen (Kudos, Ranglisten), und sonst niemand.',
  'profile.photo_none': 'Kein Foto hochgeladen.',
  'profile.photo_camera': 'Foto aufnehmen',
  'profile.photo_gallery': 'Aus der Galerie wählen',
  'profile.photo_remove': 'Foto entfernen',
  'profile.photo_remove_title': 'Foto entfernen?',
  'profile.photo_remove_yes': 'Entfernen',
  'profile.photo_cutout': 'Hintergrund freistellen',
  'profile.photo_cutout_hint': 'Passiert auf diesem Handy; dafür wird nichts gesendet. Findet es keine Person, bleibt das Foto, wie es ist.',
  'profile.photo_confirm_title': 'Dieses Foto hochladen?',
  'profile.photo_confirm_text': 'Ein erkennbares Gesicht sind personenbezogene Daten. Das Foto wird den anderen Konten auf diesem Site-Server gezeigt, die dein Callsign sehen, und du kannst es jederzeit entfernen.',
  'profile.photo_confirm_yes': 'Hochladen',
  'profile.photo_saved': 'Foto hochgeladen.',
  'profile.photo_removed': 'Foto entfernt.',
  'profile.photo_failed':
      'Das Foto ging nicht. Nimm ein anderes auf oder wähle eines.',
  'profile.e.photo_refused': 'Der Site-Server hat das Foto abgelehnt: PNG, JPEG oder WebP, bis 1 MiB, 64 bis 2048 Pixel pro Seite, höchstens doppelt so lang wie breit.',
  'profile.sw_title': 'Kudos und Ranglisten',
  'profile.sw_kudos_receive':
      'Kudos von Mitspielenden desselben Spiels erhalten',
  'profile.sw_kudos_give': 'Mitspielenden desselben Spiels Kudos geben',
  'profile.sw_board': 'In den Ranglisten von Events erscheinen',
  'profile.sw_board_needs': 'Ranglisten zeigen Callsigns: Wähle zuerst eines.',
  'profile.sw_saved': 'Gespeichert.',
  'profile.e.call_sign_taken': 'Auf diesem Site-Server hat schon jemand dieses Callsign. Wähle ein anderes.',
  'profile.e.bad_call_sign': 'Dieses Callsign geht nicht: 2 bis 24 Zeichen, Buchstaben und Ziffern, Leerzeichen, - _ und . ; kein Leerzeichen am Anfang oder Ende und keine zwei Leerzeichen hintereinander.',
  'profile.e.call_sign_required':
      'Ranglisten zeigen Callsigns: Wähle zuerst eines.',
  // --- end of the profile block ---
  'estimate.title': 'Energie-Schätzung',
  'estimate.label': 'Nur eine Schätzung, keine Chrono-Messung: Auf einem Feld zählt nur das Chrono eines Marshals.',
  'estimate.speed': 'Geschwindigkeit',
  'estimate.fps': 'fps',
  'estimate.mps': 'm/s',
  'estimate.fetch': 'Meine letzte Chrono-Messung verwenden',
  'estimate.fetch_none': 'Keine Chrono-Messung dieser Replik auf den Sites, bei denen dieses Handy angemeldet ist.',
  'estimate.from_field': 'Von einem Marshal auf {field} am {date} gemessen, mit {g}-g-BBs: {mps} m/s.',
  'estimate.typed':
      'Hier eingegebene Geschwindigkeit: Sie wird nicht gespeichert.',
  'estimate.template': 'Limits zum Vergleich',
  'estimate.row': '{name}: {g} g bei {mps} m/s, etwa {j} J',
  'estimate.usual': 'Übliche BB',
  'estimate.limit': 'Limit für {class}: {j} J',
  'estimate.no_limit': 'Diese Limits haben keine Klasse {class}.',
  'estimate.level_below': 'unter dem Limit',
  'estimate.level_near': 'nah am Limit',
  'estimate.level_over': 'über dem Limit',
  'estimate.need_speed': 'Eine Schätzung braucht eine Geschwindigkeit: hier eingegeben oder aus einer Chrono-Messung.',
  'estimate.heavier': 'Die Geschwindigkeit bleibt wie gemessen: Mit schwereren BBs als bei der Messung fällt der Wert zu hoch aus, also auf der sicheren Seite.',
  'deploy.title': 'Einsatz',
  'deploy.card_hint': 'Eigene Treffer und Respawns im Spiel notieren. Bleibt nur auf diesem Telefon.',
  'deploy.card_recording': 'Sitzung läuft: {n} Einträge',
  'deploy.card_recording_one': 'Sitzung läuft: {n} Eintrag',
  'deploy.private': 'Was hier angetippt wird, gehört allein der spielenden Person: Es bleibt auf diesem Telefon, wird nie an den Controller des Feldes gesendet und zählt in keinem Ergebnis und keiner Rangliste.',
  'deploy.waiting': 'Die Sitzung beginnt von selbst, sobald das Spiel läuft.',
  'deploy.waiting_no_team':
      'Eine Sitzung braucht einen Check-in als Spielende am Feld.',
  'deploy.manual_button': 'Einsatz ohne Feld',
  'deploy.manual_intro': 'Für ein Spiel auf einem Feld ohne Atalaia-Boxen: Es wird nur gespeichert, was von Hand notiert wird, mit der Uhrzeit. Nichts verlässt dieses Telefon.',
  'deploy.name': 'Spielname (optional)',
  'deploy.start': 'Sitzung starten',
  'deploy.end': 'Sitzung beenden',
  'deploy.end_title': 'Sitzung beenden?',
  'deploy.end_text': 'Das Spiel läuft noch. Danach wird nichts mehr gespeichert. Was gespeichert wurde, bleibt auf diesem Telefon.',
  'deploy.end_yes': 'Beenden',
  'deploy.ended': 'Sitzung beendet',
  'deploy.open_session': 'Sitzung läuft',
  'deploy.not_ended': 'nicht beendet',
  'deploy.kit': 'Replik und Loadout',
  'deploy.kit_none': 'Keine gewählt',
  'deploy.kit_replica': 'Replik',
  'deploy.kit_loadout': 'Loadout',
  'deploy.kit_no_loadout': 'Kein Loadout',
  'deploy.kit_empty':
      'Unter Meine Repliken Repliken anlegen, um hier eine zu wählen.',
  'deploy.self.hit': 'Getroffen',
  'deploy.self.respawned': 'Respawnt',
  'deploy.self.healed': 'Geheilt',
  'deploy.self.kill': 'Abschuss beansprucht',
  'deploy.self.note': 'Notiz',
  'deploy.undo': 'Letzten rückgängig',
  'deploy.note_title': 'Eine Notiz',
  'deploy.note_hint': 'Bis zu {max} Zeichen',
  'deploy.note_empty': 'Eine Notiz braucht Text.',
  'deploy.timeline': 'Zeitverlauf',
  'deploy.empty': 'Noch nichts.',
  'deploy.kind_recorded': 'Vom Spiel aufgezeichnet',
  'deploy.kind_self': 'Selbst notiert',
  'deploy.counts': '{recorded} vom Spiel aufgezeichnet, {self} selbst notiert',
  'deploy.game_time': 'Spiel {time}',
  'deploy.screen_on': 'Bildschirm anlassen',
  'deploy.background_android': 'Bei gesperrtem Telefon zeichnet die App weiter auf; eine Benachrichtigung zeigt es an.',
  'deploy.background_ios': 'Auf dem iPhone wird die Sitzung nur aufgezeichnet, solange die App auf dem Bildschirm ist.',
  'deploy.team_line': 'Team {team}',
  'deploy.lives_line': 'Verbleibende Leben: {n}',
  'deploy.no_game': 'Noch kein Spiel im Stream.',
  'deploy.elapsed': 'Sitzungszeit',
  'timer.title': 'Timer',
  'timer.idle': 'Der Timer startet mit „Getroffen“.',
  'timer.bleed': 'Ausbluten: vor Ablauf der Zeit behandelt werden.',
  'timer.respawn': 'Zu einem Respawn-Punkt gehen. Respawnen ist nach Ablauf der Zeit möglich.',
  'timer.over_bleed':
      'Zeit abgelaufen: aus dem Spiel. Den Regeln des Spiels folgen.',
  'timer.over_respawn': 'Zeit abgelaufen: Respawnen ist jetzt möglich.',
  'timer.stopped_heal': 'Gestoppt: Das Spiel hat die Heilung erfasst.',
  'timer.stopped_respawn': 'Gestoppt: Das Spiel hat den Respawn erfasst.',
  'timer.self_heal': 'Gestoppt: „Geheilt“ wurde angetippt.',
  'timer.self_respawn': 'Gestoppt: „Respawnt“ wurde angetippt.',
  'timer.from': '{time} · {source}',
  'timer.src_game': 'Regel des Spiels selbst',
  'timer.src_field': 'Regel des Feldes',
  'timer.src_player': 'eigene Einstellung, keine Regel des Feldes',
  'timer.then_respawn':
      'Danach gilt im Spiel eine Respawn-Wartezeit von {time}.',
  'timer.heal_hold':
      'Ein Medic-Kit heilt, wenn sein Knopf {time} lang gehalten wird.',
  'timer.heal_wait': '{time} Wartezeit zwischen zwei Behandlungen.',
  'timer.heals_left': 'Verbleibende Behandlungen: {n}',
  'timer.heals_none': 'Keine Behandlungen mehr: Das Medic-Kit lehnt ab.',
  'timer.advice': 'Nur ein Hinweis: Die Boxen entscheiden, und nichts davon wird an das Feld gesendet.',
  'timer.own': 'Eigene Zeit',
  'timer.own_hint': 'Sekunden, 1 bis 1800, falls weder das Spiel noch das Feld eine Ausblutzeit vorgibt.',
  'timer.own_bad': 'Eine ganze Zahl von 1 bis 1800.',
  'timer.own_set': 'Eigene Zeit: {time}',
  'player.session_title': 'Atalaia: Sitzung wird aufgezeichnet',
  'player.session_text': 'Nur auf diesem Telefon gespeichert',
  'sessions.title': 'Meine Spiele',
  'sessions.intro': 'Die auf diesem Telefon gespeicherten Spielsitzungen: was das Spiel über die spielende Person aufgezeichnet hat und was von Hand notiert wurde. Nichts davon verlässt das Telefon, es sei denn, die spielende Person lädt es hoch, exportiert oder teilt es.',
  'sessions.none': 'Noch keine Sitzungen.',
  'sessions.manual_tag': 'von Hand',
  'sessions.untitled': 'Spiel ohne Namen',
  'sessions.keep': 'Sitzungen aufbewahren',
  'sessions.keep_0': 'Bis zum Löschen',
  'sessions.keep_30': '30 Tage',
  'sessions.keep_90': '90 Tage',
  'sessions.keep_365': '365 Tage',
  'sessions.keep_hint': 'Eine ältere Sitzung wird von diesem Telefon gelöscht.',
  'sessions.delete': 'Sitzung löschen',
  'sessions.delete_title': 'Diese Sitzung löschen?',
  'sessions.delete_text': 'Sie wird endgültig von diesem Telefon gelöscht.',
  'sessions.delete_yes': 'Löschen',
  'aar.title': 'Auswertung',
  'aar.field': 'Feld',
  'aar.mode': 'Modus',
  'aar.played': 'Spielzeit',
  'aar.result': 'Ergebnis der Teams',
  'aar.result_you': 'Dein Team: {team}',
  'aar.no_result': 'Das Spiel hat keine Endstände geliefert.',
  'aar.recorded': 'Vom Spiel aufgezeichnet',
  'aar.self': 'Selbst gemeldet',
  'aar.self_note': 'Allein von der spielenden Person notiert: nicht Teil des Spiels, nie an den Controller gesendet und in keinem Ergebnis des Feldes gezählt, getrennt von dem, was das Spiel aufgezeichnet hat. Es verlässt das Telefon nur, wenn die Person es in ihr eigenes Konto hochlädt.',
  'aar.respawns': 'Respawns',
  'aar.heals': 'Erhaltene Heilungen',
  'aar.tags': 'Abschüsse',
  'aar.money': 'Geld',
  'aar.kit': 'Replik: {name}',
  'aar.timeline_hint': 'Was das Spiel aufgezeichnet hat und was selbst gemeldet wurde, auf einer Zeitachse.',
  'aar.history': 'Dieses Spiel im Kontoverlauf ansehen',
  'share.section': 'Teilen und exportieren',
  'share.privacy': 'Die Karte und die Dateien werden auf diesem Telefon erstellt und gehen nur dorthin, wohin sie mit dem Teilen-Menü geschickt werden. Das Spiel behält keine Kopie.',
  'share.card': 'Teilen-Karte',
  'share.gpx': 'GPX exportieren',
  'share.csv': 'CSV exportieren',
  'share.no_track': 'Für dieses Spiel wurde keine Strecke aufgezeichnet: Die GPX-Datei enthält die Angaben zum Spiel, aber keine Route.',
  'share.card_title': 'Teilen-Karte',
  'share.preview_hint': 'Dies ist das Bild, das geteilt wird. Es zeigt nichts über andere Spielende.',
  'share.size': 'Größe',
  'share.size_portrait': 'Hochformat, 1080 × 1350',
  'share.size_story': 'Story, 1080 × 1920',
  'share.include_self': 'Selbst notierte Zahlen einbeziehen',
  'share.include_self_hint': 'Getrennt und als selbst notiert gekennzeichnet: eigene Notizen, nie das Ergebnis des Spiels.',
  'share.include_track': 'Meine Strecke einbeziehen',
  'share.include_track_hint': 'Zeichnet die gelaufene Strecke über den zum Spiel gespeicherten Feldplan, wenn es einen gibt (sonst allein), ohne Karte. Sie verlässt das Telefon nur, wenn die Karte geteilt wird.',
  'share.send': 'Teilen',
  'share.failed': 'Das Teilen-Menü konnte nicht geöffnet werden.',
  'share.unavailable': 'Dieses Telefon kann aus der App noch nicht teilen.',
  'share.footer': 'Mit Atalaia erstellt',
  'share.self_tag':
      'Selbst notiert: von der spielenden Person eingetragen, kein Ergebnis',
  // The player's own track on the phone (increment 5; PRF-15, TRC-*)
  'track.switch': 'Meine Spur auf diesem Telefon aufzeichnen',
  'track.hint': 'Aus, solange du es nicht einschaltest, Spiel für Spiel. Die Punkte bleiben auf diesem Telefon: nichts geht an den Controller, das Feld oder andere Spielende.',
  'track.needs_session': 'Verfügbar, sobald die Sitzung des Spiels läuft.',
  'track.status':
      'Aufzeichnung läuft: {n} Punkte auf diesem Telefon gespeichert.',
  'track.android_note': 'Eine Benachrichtigung bleibt während der Aufzeichnung, damit ein gesperrtes Telefon weiter aufzeichnet.',
  'track.ios_note': 'Eingeschaltet zeichnet das iPhone auch bei gesperrtem Bildschirm oder einer anderen App im Vordergrund weiter auf und zeigt seine blaue Standortanzeige.',
  'track.why_title': 'Spur aufzeichnen?',
  'track.why_text': 'Das Telefon speichert seine eigenen GPS-Punkte (Zeit, Ort, Genauigkeit, Höhe; im Gebäude das am stärksten empfangene Beacon) in der Sitzung dieses Spiels, nur bis die Sitzung endet und nur innerhalb der Feldgrenze, wenn das Feld eine hat. Es wird nichts gesendet: Die Spur verlässt das Telefon nur, wenn du sie mit der jeweiligen Taste exportierst oder hochlädst. Du kannst sie jederzeit ausschalten und aus der Sitzung löschen.',
  'track.why_ios': 'Das iPhone fragt, ob die Standortnutzung im Hintergrund weiterlaufen darf, und zeigt während der Aufzeichnung eine blaue Anzeige.',
  'track.why_yes': 'Aufzeichnung starten',
  'track.no_location': 'Dieses Telefon hat keine Standortbestimmung, deshalb kann keine Spur aufgezeichnet werden.',
  'track.no_session':
      'Es läuft keine Sitzung, in der aufgezeichnet werden könnte.',
  'track.beacons_why': 'Im Gebäude ist GPS unzuverlässig. Dieses Feld hat Bluetooth-Beacons: mit ihnen notiert die Spur auch, welches am stärksten ist, und damit den Raum. Das Telefon hört nur auf die eigenen Beacons des Felds, nur solange die Spur aufgezeichnet wird, und es wird nichts gesendet. Android fragt dafür die Bluetooth- und Standortberechtigung ab.',
  'track.beacons_why_ios': 'Im Gebäude ist GPS unzuverlässig. Dieses Feld hat Bluetooth-Beacons: mit ihnen notiert die Spur auch, welches am stärksten ist, und damit den Raum. Das Telefon hört nur auf die eigenen Beacons des Felds, nur solange die Spur aufgezeichnet wird, und es wird nichts gesendet. Das iPhone fragt dafür die Standortberechtigung ab (Bluetooth nutzen die Beacons, es wird nicht abgefragt).',
  'player.track_title': 'Atalaia: Spur wird aufgezeichnet',
  'player.track_text': 'Nur auf diesem Telefon gespeichert',
  'aar.track_title': 'Die Spur',
  'aar.track_none': 'Es wurde nichts gespeichert: Kein Punkt innerhalb der Feldgrenze wurde aufgezeichnet. Der Weg zum und vom Feld wird nie aufgezeichnet.',
  'aar.track_summary': '{n} Punkte, etwa {dist}.',
  'aar.track_indoors': '{n} davon im Gebäude, per Beacon.',
  'aar.track_only': 'Zu diesem Spiel ist kein Feldplan gespeichert: Die Zeichnung zeigt nur die Spur, Norden oben.',
  'aar.track_on_plan': 'Die Spur ist über den zu diesem Spiel gespeicherten Feldplan gezeichnet: Flächen, Markierungen und Grenze, wie dieses Telefon sie zeigte, Ebene für Ebene, Norden oben.',
  'aar.track_delete': 'Spur löschen',
  'aar.track_delete_text': 'Die aufgezeichneten Punkte werden aus der Sitzung dieses Spiels auf diesem Telefon entfernt. Der Rest der Sitzung bleibt. Das lässt sich nicht rückgängig machen.',
  'aar.track_delete_yes': 'Löschen',
  'aar.track_room': 'In {room}',
  'aar.track_beacon': 'Beacon {id}',
  'upload.title': 'Mein Konto',
  'upload.intro': 'Dieses Spiel im Konto auf dem Site-Server speichern. Es gehen nur die Zusammenfassung, die selbst notierten Einträge und die Ereignisse, die dieses Telefon gesehen hat; die Aufzeichnung des Feldes wird nie durch sie ersetzt.',
  'upload.button': 'In mein Konto hochladen',
  'upload.waiting': 'Wartet auf das Hochladen. Es geht los, sobald der Site-Server antwortet, und wird von selbst wiederholt.',
  'upload.need_login':
      'Wartet darauf, dass die Anmeldung im Konto erneuert wird.',
  'upload.retry': 'Jetzt versuchen',
  'upload.done': 'Seit {when} im Konto.',
  'upload.matched':
      'Mit der Aufzeichnung des Feldes zu diesem Spiel verknüpft.',
  'upload.not_matched': 'Die Aufzeichnung des Feldes zu diesem Spiel ist noch nicht auf dem Site-Server.',
  'upload.expires': 'Bleibt, bis es gelöscht wird, höchstens bis {when} (Aufbewahrung des Feldes).',
  'upload.failed': 'Nicht hochgeladen: {reason}',
  'upload.e.session_too_old':
      'das Feld bewahrt Spiele kürzer auf, als dieses schon alt ist.',
  'upload.e.too_many_sessions':
      'das Konto hält schon die höchste Zahl an Spielen.',
  'upload.e.body_too_large': 'es ist zu groß.',
  'upload.e.other': 'der Site-Server hat es abgelehnt ({code}).',
  'upload.remove': 'Aus meinem Konto entfernen',
  'upload.remove_title': 'Aus dem Konto entfernen?',
  'upload.remove_text': 'Löscht dieses Spiel aus dem Konto, mit der Spur, falls sie hochgeladen wurde. Die Kopie auf diesem Telefon bleibt.',
  'upload.remove_yes': 'Entfernen',
  'upload.remove_failed': 'Der Site-Server hat nicht geantwortet. Nichts wurde entfernt; mit Verbindung erneut versuchen.',
  'upload.need_account': 'Zuerst im Konto eines Site-Servers anmelden (Konto).',
  'upload.track_button': 'Meine Spur hochladen',
  'upload.track_hint': 'Die Spur ist der persönlichste Teil. Sie geht nur mit diesem Knopf: Nur die Person selbst sieht sie auf dem Site-Server, die Seiten des Feldteams zeigen sie nie, und sie bleibt, bis sie gelöscht wird oder die Aufbewahrung des Feldes endet.',
  'upload.track_after':
      'Zuerst das Spiel hochladen; die Spur wird daran angehängt.',
  'upload.track_done': 'Seit {when} die Spur im Konto.',
  'upload.track_waiting': 'Die Spur wartet auf das Hochladen.',
  'upload.track_confirm_title': 'Meine Spur hochladen?',
  'upload.track_confirm_text': 'Die in diesem Spiel gelaufene Strecke (nicht der Weg zum und vom Feld) wird im Konto gespeichert. Nur die Person selbst sieht sie. Sie lässt sich jederzeit entfernen.',
  'upload.track_confirm_yes': 'Spur hochladen',
  'upload.track_remove': 'Hochgeladene Spur entfernen',
  'sessions.auto_upload': 'Spiele automatisch hochladen',
  'sessions.auto_upload_hint': 'Standardmäßig aus. Eingeschaltet, gehen Zusammenfassung und Einträge jedes beendeten Spiels von selbst ins Konto; die Spur nie: Sie hat einen eigenen Knopf.',
  'sessions.upload_waiting': 'Wartet auf das Hochladen',
  'sessions.uploaded': 'In meinem Konto',
  'stats.open': 'Meine Statistik',
  'stats.title': 'Meine Statistik',
  'stats.intro': 'Von diesem Site-Server aus den erfassten Ereignissen beendeter Spiele gezählt, für die Spieler-IDs, die dein Konto in jedem Spielfeld hat.',
  'stats.self_note': 'Es zählt nur, was das Spiel erfasst hat. Was du in einer Spielsitzung auf diesem Telefon notierst, wird nie gezählt, weder hier noch bei den Erfolgen.',
  'stats.none': 'Noch kein Spiel gezählt. Ein Spiel zählt, sobald es beendet ist und das Spielfeld es mit diesem Site-Server synchronisiert hat.',
  'stats.games_played': 'Gespielte Spiele',
  'stats.wins': 'Siege',
  'stats.losses': 'Niederlagen',
  'stats.draws': 'Unentschieden',
  'stats.time_played_ms': 'Spielzeit',
  'stats.respawns': 'Respawns',
  'stats.heals_received': 'Erhaltene Heilungen',
  'stats.tags_lost': 'Verlorene Tags',
  'stats.tags_recovered': 'Zurückgeholte Tags',
  'stats.vip_extractions': 'VIP-Evakuierungen',
  'stats.money_collected': 'Geld gesammelt',
  'stats.money_deposited': 'Geld eingezahlt',
  'stats.chrono_passes': 'Chrono bestanden',
  'stats.dur_min': '{m} Min.',
  'stats.dur_h_min': '{h} Std. {m} Min.',
  'stats.span': 'Erstes gezähltes Spiel: {first}, letztes: {last}.',
  'stats.reset_at': 'Zähler zurückgesetzt am {when}.',
  'stats.kept': 'Die Zähler enthalten kein Spiel und kein Ereignis, daher bleiben sie, bis du sie zurücksetzt oder dein Konto löschst, länger als die 90 Tage, die der Spielverlauf aufbewahrt wird. Spiele, die vor einem Zurücksetzen endeten, werden nicht erneut gezählt.',
  'stats.reset': 'Statistik zurücksetzen',
  'stats.reset_title': 'Statistik zurücksetzen?',
  'stats.reset_text':
      'Die Zähler gehen auf null zurück. Bereits erworbene Erfolge bleiben.',
  'stats.reset_yes': 'Zurücksetzen',
  'stats.reset_done': 'Statistik zurückgesetzt.',
  'ach.open': 'Meine Erfolge',
  'ach.title': 'Meine Erfolge',
  'ach.intro': 'Aus der Statistik oben nach offen lesbaren Regeln erworben. Andere angemeldete Konten auf diesem Site-Server sehen die, die du nicht ausblendest, und nur solange du ein Callsign hast.',
  'ach.count': '{earned} von {total} erworben',
  'ach.earned_on': 'Erworben {when}',
  'ach.locked': 'Noch nicht erworben',
  'ach.progress': '{have} von {need}',
  'ach.hide': 'Im Profil ausblenden',
  'ach.saved': 'Gespeichert.',
  'ach.tier.bronze': 'Bronze',
  'ach.tier.silver': 'Silber',
  'ach.tier.gold': 'Gold',
  'kudos.open': 'Kudos geben',
  'kudos.title': 'Kudos',
  'kudos.intro': 'Ein Daumen hoch für Mitspielende dieses Spiels. Eines pro Person und Spiel, bis 7 Tage nach dem Spiel, ohne Text.',
  'kudos.privacy': 'Gelistet sind nur Mitspielende mit Callsign, die Kudos annehmen. Sonst wird niemand aus dem Spiel gezeigt.',
  'kudos.window': 'Du kannst bis {when} Kudos geben.',
  'kudos.closed': 'Die 7 Tage nach diesem Spiel sind vorbei: Kudos dafür sind nicht mehr möglich.',
  'kudos.none': 'Aus diesem Spiel kann gerade niemand sonst Kudos bekommen.',
  'kudos.give': 'Kudos an {name} geben',
  'kudos.given': 'Gegeben',
  'kudos.given_ok': 'Kudos an {name} gesendet.',
  'kudos.no_game': 'Der Server hat die Aufzeichnung des Spielfelds für dieses Spiel noch nicht. Sie kommt, sobald der Controller des Spielfelds synchronisiert hat; versuche es später noch einmal.',
  'kudos.not_uploaded':
      'Lade dieses Spiel zuerst in dein Konto hoch (Block "Mein Konto").',
  'kudos.need_login': 'Melde dich am Server an, um Kudos zu geben.',
  'kudos.retry': 'Noch einmal versuchen',
  'kudos.e.not_in_game':
      'Kudos gehen nur an Mitspielende desselben Spiels, die sie annehmen.',
  'kudos.e.kudos_give_off':
      'Du hast das Geben von Kudos in deinem Profil ausgeschaltet.',
  'kudos.e.kudos_disabled': 'Dieses Spielfeld nutzt keine Kudos.',
  'kudos.e.game_not_ended': 'Das Spiel ist noch nicht beendet.',
  'kudos.e.kudos_given':
      'Du hast dieser Person für dieses Spiel schon Kudos gegeben.',
  'kudos.e.kudos_window_closed': 'Die 7 Tage nach diesem Spiel sind vorbei.',
  'kudos.e.kudos_self': 'Kudos gehen an andere Mitspielende.',
  'inbox.open': 'Posteingang',
  'inbox.title': 'Posteingang',
  'inbox.intro': 'Erhaltene Kudos und erreichte Erfolge. Die App sucht alle 15 Minuten nach Neuem, solange sie offen und online ist, und zeigt eine Benachrichtigung auf diesem Telefon. Ein Server schickt keine Push-Nachrichten.',
  'inbox.none': 'Noch nichts Neues.',
  'inbox.unread': '{n} ungelesen',
  'inbox.mark_all': 'Alles als gelesen markieren',
  'inbox.refresh': 'Jetzt prüfen',
  'inbox.kind.kudos_received': '{name} hat dir Kudos gegeben.',
  'inbox.kind.kudos_received_anon':
      'Jemand aus deinem Spiel hat dir Kudos gegeben.',
  'inbox.kind.achievement_earned': 'Erfolg erreicht: {name}',
  'inbox.kind.leaderboard_published': 'Rangliste veröffentlicht: {name}',
  'inbox.kind.other': 'Eine neue Nachricht.',
  'inbox.notify_title': 'Atalaia',
  'inbox.notify_many': '{n} Neues im Posteingang.',
  'inbox.perm_off': 'Benachrichtigungen sind für diese App ausgeschaltet. Der Posteingang zeigt beim Öffnen trotzdem alles.',
  'inbox.kudos_title': 'Meine Kudos',
  'inbox.kudos_received': 'Erhalten: {n}',
  'inbox.kudos_given': 'Gegeben: {n}',
  'inbox.kudos_from': 'Von {name}',
  'inbox.kudos_to': 'An {name}',
  'inbox.kudos_unknown': 'jemand ohne Callsign',
  'inbox.kudos_game': 'in {game}',
  'board.open': 'Ranglisten',
  'board.title': 'Ranglisten',
  'board.intro': 'Ranglisten, die das Team des Spielfelds veröffentlicht hat, nur aus aufgezeichneten Spielen gezählt: nichts, was auf einem Telefon notiert wurde, zählt. Gezeigt werden nur Callsigns, nie Fotos.',
  'board.none': 'Das Spielfeld hat noch keine Rangliste veröffentlicht.',
  'board.period': 'Von {from} bis {to}',
  'board.frozen': 'Endstand: Die Spiele sind aus dem Verlauf gelöscht, diese Rangliste ändert sich nicht mehr.',
  'board.live': 'Wird gezählt: Sie folgt den Aufzeichnungen der Spiele, bis der Verlauf gelöscht wird.',
  'board.public': 'Öffentlich',
  'board.hidden': '{n} Mitspielende wollten nicht erscheinen.',
  'board.hidden_one': '{n} Person wollte nicht erscheinen.',
  'board.empty': 'Noch niemand in dieser Rangliste.',
  'board.you': 'Du',
  'board.rank': 'Platz {n}',
  'board.not_opted': 'Du stehst nicht in den Ranglisten. Schalte in deinem Profil "In den Ranglisten der Events erscheinen" ein; andere sehen dann nur dein Callsign, nie ein Foto.',
  'board.open_profile': 'Mein Profil öffnen',
  'board.metric.kudos_received': 'Erhaltene Kudos',
  'board.e.not_found': 'Diese Rangliste gibt es nicht mehr.',
  'board.frozen_short': 'Endstand',
};
