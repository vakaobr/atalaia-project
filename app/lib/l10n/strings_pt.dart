// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

/// Português europeu, a língua por omissão da app (strings.dart).
library;

const Map<String, String> ptStrings = {
  // Comum
  'common.cancel': 'Cancelar',
  'common.close': 'Fechar',
  'common.clear': 'Apagar o texto',
  'common.ok': 'OK',
  'common.save': 'Guardar',

  // Início e funções
  'home.choose': 'O que vais fazer neste telemóvel?',
  'home.no_prop':
      'Neste telemóvel não há dispositivo de jogo: só o Android pode ser '
      'um dispositivo de jogo (precisa de modo quiosque, NFC em segundo plano '
      'e USB).',
  'role.prop': 'Dispositivo de jogo',
  'role.prop_hint':
      'Este telemóvel faz de caixa: corre o modo de jogo, com botões das '
      'equipas no ecrã, etiquetas NFC e um módulo de E/S opcional.',
  'role.player': 'Participante',
  'role.player_hint':
      'Segue o jogo em curso: tempo, pontuação, objetivos, vidas e '
      'mensagens da organização.',
  'role.marshal': 'Marshal',
  'role.marshal_hint':
      'Cronografagem à entrada e verificações durante o jogo, registo de '
      'réplicas e etiquetas de quem joga.',
  'role.gm': 'Organização',
  'role.gm_hint':
      'A consola da organização, servida pelo controlador de campo.',
  'role.controller': 'Controlador de campo',
  'role.controller_hint':
      'Este telemóvel corre o jogo sem Raspberry Pi: a consola, o check-in e '
      'as caixas através de um módulo de E/S.',

  // Definições
  'settings.title': 'Definições',
  'settings.language': 'Língua',
  'settings.lang_pt': 'Português',
  'settings.lang_en': 'English',
  'settings.lang_de': 'Deutsch',
  'settings.lang_zh-tw': '中文（台灣）',
  'settings.theme': 'Aspeto',
  'settings.theme_system': 'Do sistema',
  'settings.theme_dark': 'Escuro',
  'settings.theme_light': 'Claro (sol)',
  'settings.field': 'Campo',
  'settings.join_key': 'Chave de entrada do campo',
  'settings.join_key_none': 'Por definir: sem ela não dá para entrar em jogos.',
  'settings.join_key_set': 'Definida (termina em …{end})',
  'settings.join_key_hint':
      'Os 64 algarismos hexadecimais que o controlador de campo mostra com '
      '«python3 -m atalaia_controller join-key». Confirmam que um cartão ou '
      'código QR de entrada é deste campo.',
  'settings.join_key_bad':
      'A chave de entrada tem 64 algarismos hexadecimais (0-9, a-f).',
  'settings.join_key_clear': 'Apagar',
  'settings.pin': 'PIN da organização',
  'settings.pin_none':
      'Sem PIN: qualquer pessoa pode pausar ou terminar um jogo neste '
      'dispositivo.',
  'settings.pin_set': 'Definido: pedido para começar, pausar, terminar e sair.',
  'settings.pin_hint': '4 a 8 algarismos.',
  'settings.pin_remove': 'Tirar o PIN',
  'settings.kiosk': 'Modo quiosque',
  'settings.kiosk_hint':
      'Durante um jogo o telemóvel fica preso à app (fixação de ecrã). Se '
      'alguém sair, a app avisa.',
  'settings.vibrate': 'Vibrar nos eventos do jogo',
  'settings.vibrate_hint':
      'Uma vibração curta para uma mensagem da organização, uma caixa da tua '
      'equipa capturada ou perdida, o início ou o fim do jogo, a caixa '
      'seguinte a ficar ativa na Dominação Progressiva e novas ordens (um '
      'objetivo ou as do teu líder de squad). Sem som. Valem as definições '
      'de silêncio do telemóvel.',
  'settings.about': 'Sobre',
  'settings.version': 'Atalaia {version}',
  'settings.core': 'Núcleo de jogo {version}',
  'settings.no_core': 'Sem núcleo de jogo neste telemóvel.',
  'settings.licence': 'Licença',
  'settings.licence_text':
      'Software livre: GPL-3.0 ou posterior, com a permissão adicional para '
      'lojas de aplicações (APP-STORE-PERMISSION.md).',
  'pin.title': 'PIN da organização',
  'pin.wrong': 'PIN errado.',

  // Bateria
  'battery.title': 'Bateria e segundo plano',
  'battery.intro':
      'Durante um jogo, o Android pode parar apps em segundo plano para '
      'poupar bateria. Para um dispositivo de jogo aguentar horas de jogo, '
      'tira a Atalaia da otimização de bateria.',
  'battery.exempt': 'A Atalaia já está fora da otimização de bateria.',
  'battery.not_exempt':
      'A Atalaia ainda está sujeita à otimização de bateria: o Android pode '
      'pará-la a meio de um jogo.',
  'battery.request': 'Pedir a isenção',
  'battery.open_settings': 'Abrir as definições de bateria',
  'battery.on_samsung_title': 'Samsung',
  'battery.on_samsung':
      'Definições › Bateria › Limites de utilização em segundo plano: tira a '
      'Atalaia das apps em suspensão. Depois, Definições › Apps › Atalaia › '
      'Bateria › Sem restrições.',
  'battery.on_xiaomi_title': 'Xiaomi, Redmi, POCO',
  'battery.on_xiaomi':
      'Definições › Bateria › Poupança de bateria das apps › Atalaia › Sem '
      'restrições. Em Segurança › Arranque automático, liga a Atalaia.',
  'battery.on_huawei_title': 'Huawei, Honor',
  'battery.on_huawei':
      'Definições › Bateria › Arranque de apps › Atalaia: desliga a gestão '
      'automática e deixa ligadas as três opções (arranque automático, '
      'secundário e em segundo plano).',
  'battery.on_oneplus_title': 'OnePlus, OPPO, realme',
  'battery.on_oneplus':
      'Definições › Bateria › Otimização da bateria › Atalaia › Não otimizar. '
      'Em alguns modelos também: Definições › Apps › Atalaia › Utilização da '
      'bateria › Permitir em segundo plano.',
  'battery.on_generic_title': 'Outros telemóveis',
  'battery.on_generic':
      'Definições › Apps › Atalaia › Bateria: escolhe «Sem restrições» ou '
      '«Não otimizar». O nome varia de marca para marca.',

  // Dispositivo de jogo
  'prop.intro':
      'Um jogo novo só neste telemóvel, ou um jogo do controlador de campo '
      '(com o cartão ou o código QR de entrada que a organização gera).',
  'prop.new_game': 'Novo jogo',
  'prop.join': 'Entrar num jogo',
  'prop.capabilities': 'O que este telemóvel tem',
  'prop.start': 'Começar',
  'prop.confirm_start': 'Começar o jogo agora?',
  'prop.pause': 'Pausa',
  'prop.resume': 'Retomar',
  'prop.end': 'Terminar o jogo',
  'prop.confirm_end': 'Terminar o jogo agora?',
  'prop.leave': 'Sair',
  'prop.confirm_leave': 'Sair do jogo?',
  'prop.confirm_leave_body':
      'O jogo ainda está a decorrer: este dispositivo deixa de contar.',
  'prop.log': 'Registo do jogo',
  'prop.admin': 'Organização',
  'prop.loading': 'A carregar o modo…',
  'prop.waiting': 'À espera do início',
  'prop.paused': 'PAUSA',
  'prop.paused_hint': 'Aguarda pela organização.',
  'prop.ended': 'Fim do jogo',
  'prop.script_error': 'O modo parou',
  'prop.tamper':
      'Alguém saiu do modo quiosque durante o jogo. Avisa a organização.',
  'prop.pod_opened':
      'Alguém abriu o módulo de E/S durante o jogo. Avisa a organização.',
  'prop.pod_reconnecting':
      'A ligação ao módulo de E/S perdeu-se. A religar (tentativa {n})…',
  'prop.pod_refused': 'Respondeu outro módulo, por isso o módulo de E/S deixou de estar ligado. Liga o módulo outra vez no menu da Organização, ou desliga-o.',
  'prop.pod_expected':
      'Este jogo espera o módulo {name}: firmware {fw}, {n} capacidades.',
  'prop.pod_expected_one':
      'Este jogo espera o módulo {name}: firmware {fw}, {n} capacidade.',
  'prop.pod_relink': 'Ligar o módulo outra vez',
  'prop.pod_unlink': 'Desligar o módulo de E/S',
  'prop.hold': 'Manter premido\n{team}',
  'prop.nfc_hint': 'Encosta a etiqueta às costas do telemóvel.',
  'prop.keypad': 'Teclado',
  'prop.keypad_hide': 'Esconder o teclado',
  'prop.phase_loading': 'a carregar',
  'prop.phase_ready': 'pronto a começar',
  'prop.phase_running': 'a decorrer',
  'prop.phase_paused': 'em pausa',
  'prop.phase_ended': 'terminado',
  'prop.phase_halted': 'parado por erro',
  'prop.phase_failed': 'não arrancou',
  'prop.notification_title': 'Atalaia: {mode}',
  'prop.notification_running': 'Jogo a decorrer',
  'prop.notification_left': 'Faltam {time}',

  // Preparar o jogo
  'setup.title': 'Novo jogo',
  'setup.joined': 'Jogo do controlador',
  'setup.join_info':
      'Jogo {game}, este dispositivo é o n.º {node}, canal {mhz} MHz.',
  'setup.mode': 'Modo de jogo',
  'setup.with': 'Com {mode}',
  'setup.role': 'Papel no modo',
  'setup.teams': 'Equipas',
  'setup.params': 'Parâmetros do modo',
  'setup.any_team': 'Todas as equipas',
  'setup.length': 'Duração',
  'setup.minutes': 'Minutos',
  'setup.minutes_hint': '0 = sem limite. No fim, o jogo termina sozinho.',
  'setup.prepare': 'Preparar o jogo',
  'setup.missing':
      'Falta a este telemóvel: {caps}. Liga um módulo de E/S que o tenha.',
  'setup.needs_controller':
      'Este modo conta pontos com várias caixas através do controlador de '
      'campo. Sozinho, este dispositivo só faz a parte dele.',
  'setup.unknown_mode': 'Este dispositivo não tem o modo deste jogo.',
  'setup.unknown_role': 'O modo deste jogo não tem esse papel.',

  // Entrar num jogo
  'join.intro':
      'Lê o código QR de entrada na consola da organização, encosta o '
      'cartão de entrada, ou cola o texto atalaia:join:….',
  'join.scan': 'Ler o código QR',
  'join.scan_hint': 'Aponta para o código QR de entrada.',
  'join.card': 'Cartão de entrada (NFC)',
  'join.card_ready': 'Encosta o cartão às costas do telemóvel.',
  'join.text': 'Texto de entrada',
  'join.use_text': 'Usar este texto',
  'join.warning':
      'O cartão e o código levam a chave do jogo: mostra-os só a quem monta o '
      'campo.',
  'join.no_key': 'Primeiro define a chave de entrada do campo nas definições.',
  'join.no_camera': 'Não há câmara disponível para ler o código.',
  'join.bad_text': 'Isto não é um código de entrada válido.',
  'join.not_a_card': 'Este cartão não tem dados de entrada.',
  'join.other_field':
      'Este código é de outro campo (a chave de entrada não confere).',
  'join.bad_body': 'Os dados de entrada estão estragados.',
  'join.for_controller':
      'Este código é para um controlador de reserva, não para um dispositivo.',
  'nfc.off': 'O NFC está desligado: liga-o nas definições do telemóvel.',
  'nfc.none': 'Este telemóvel não tem NFC.',

  // Módulo de E/S
  'pod.title': 'Módulo de E/S',
  'pod.intro':
      'Um módulo de E/S empresta botões grandes, luzes, sirene, leitor NFC e '
      'rádio LoRa ao telemóvel, por USB (de preferência) ou Bluetooth.',
  'pod.none': 'Nenhum módulo ligado: o jogo usa só o telemóvel.',
  'pod.link': 'Ligar um módulo',
  'pod.find': 'Procurar módulos',
  'pod.found_none': 'Nenhum módulo encontrado.',
  'pod.linked': 'Módulo ligado por {kind}: firmware {fw}, {n} capacidades.',
  'pod.linked_one': 'Módulo ligado por {kind}: firmware {fw}, {n} capacidade.',
  'pod.open_failed': 'Não foi possível abrir a ligação ao módulo.',
  'pod.no_ident': 'O módulo não respondeu.',
  'pod.pair_hint': 'Emparelhamento: o módulo mostra um código de 6 dígitos no ecrã. Escreve-o quando o Android pedir.',
  'pod.wrong_passkey': 'O emparelhamento falhou: o código não coincidiu ou foi cancelado. Liga o módulo outra vez e escreve os 6 dígitos do ecrã dele.',
  'pod.pair_timeout': 'O emparelhamento demorou demasiado. Liga o módulo outra vez e escreve o código em menos de 30 segundos.',
  'pod.repair': 'Este módulo tem de ser emparelhado outra vez (foi emparelhado sem código, ou os emparelhamentos dele foram apagados). A app esqueceu o emparelhamento antigo: escreve o código novo do ecrã do módulo.',
  'pod.repair_manual': 'Este módulo tem de ser emparelhado outra vez. Esquece-o nas definições de Bluetooth do Android, liga-o de novo e escreve o código do ecrã dele.',
  'pod.reconnecting':
      'A ligação ao módulo perdeu-se. A religar (tentativa {n})…',
  'pod.refused': 'Respondeu outro módulo, por isso a ligação não foi retomada. Liga um módulo outra vez.',
  'pod.relink': 'A app não conseguiu voltar a ligar o módulo sozinha. {why}',
  'pod.unlink': 'Desligar o módulo',

  // Capacidades
  'cap.team_input': 'botões das equipas',
  'cap.keypad': 'teclado',
  'cap.display': 'ecrã',
  'cap.team_display': 'cor da equipa',
  'cap.led': 'luzes',
  'cap.audio': 'som',
  'cap.haptic': 'vibração',
  'cap.nfc': 'NFC',
  'cap.gps': 'GPS',
  'cap.imu': 'acelerómetro',
  'cap.qr_scanner': 'leitor de QR',
  'cap.button': 'botões',
  'cap.lora': 'rádio LoRa',

  // Equipas
  'team.red': 'vermelha',
  'team.blue': 'azul',
  'team.green': 'verde',
  'team.yellow': 'amarela',
  'team.orange': 'laranja',
  'team.purple': 'roxa',

  // Participante
  'player.intro':
      'Liga-te ao controlador de campo: lê o código QR do marcador ou escreve '
      'o endereço e o código de acesso que a organização te deu.',
  'player.scan': 'Ler o código QR do marcador',
  'player.scan_hint': 'Aponta para o código QR do marcador.',
  'player.by_hand': 'Ou escreve',
  'player.address': 'Endereço do controlador',
  'player.code': 'Código de acesso',
  'player.connect': 'Ligar',
  'code.is_poster':
      'Isto é o cartaz de check-in de um campo. Usa-o em Participante > '
      'Check-in no campo.',
  'code.is_join_card':
      'Isto é um código de entrada para um dispositivo de jogo. Usa-o em '
      'Dispositivo de jogo > Entrar num jogo.',
  'code.is_site_link':
      'Isto é uma ligação às inscrições online de um campo. Usa-a em '
      'Participante > Inscrições online.',
  'code.is_scoreboard':
      'Isto é a ligação do marcador de um jogo. Usa-a em Participante > '
      'Seguir um jogo sem check-in.',
  'code.is_ticket':
      'Isto é o bilhete de check-in de uma inscrição. Mostra-o a um marshal '
      '(Marshal > Check-in com bilhete) ou na receção; para fazer o check-in '
      'na app, lê o cartaz do campo.',
  'player.bad_link': 'Falta o endereço ou o código de acesso.',
  'player.link_unreachable':
      'O controlador não responde. Estás ligado à rede Wi-Fi do campo?',
  'player.link_mismatch': 'O controlador que responde não é aquele para o qual este código foi feito. Não continues e avisa a organização.',
  'player.link_not_controller':
      'Quem responde neste endereço não é um controlador de campo.',
  'player.connecting': 'A ligar ao controlador de campo…',
  'player.offline': 'Sem ligação. A voltar a ligar…',
  'player.denied': 'O código de acesso não foi aceite.',
  'player.no_game': 'Ainda não há jogo a decorrer.',
  'player.left': 'para o fim',
  'player.score': 'Pontuação',
  'player.my_team': 'a tua equipa',
  'player.pick_team': 'Toca na tua equipa para a destacar.',
  'player.eliminated': 'eliminada',
  'player.lives_left': '{n} vidas',
  'player.lives_left_one': '{n} vida',
  'player.objectives': 'Objetivos',
  'player.node': 'Caixa {n}',
  'player.held_by': 'Da equipa {team}',
  'player.held_by_none': 'De ninguém',
  'player.active_box': 'Caixa ativa: {zone}',
  'player.active_box_tag': 'ATIVA',
  'player.scenario': 'Objetivos do cenário',
  'player.objective_waiting': 'Começa com o jogo',
  'player.objective_active': 'Em curso',
  'player.objective_done': 'Cumprido pela equipa {team}',
  'player.objective_done_no_team': 'Cumprido',
  'player.objective_failed': 'Falhado',
  'player.objective_failed_captured': 'Falhado: tomado por outra equipa',
  'player.objective_failed_defused': 'Falhado: a bomba foi desarmada',
  'player.objective_failed_time': 'Falhado: o tempo acabou',
  'player.objective_failed_blocked': 'Falhado: um objetivo anterior falhou',
  'player.objective_failed_lives': 'Falhado: sem vidas suficientes',
  'player.objective_for_team': 'Para a equipa {team}',
  'player.objective_for_squad': 'Para a equipa {team}, squad {squad}',
  'player.objective_points': '+{n}',
  'player.lives': 'Vidas',
  'player.events': 'O que aconteceu',
  'player.no_events': 'Ainda nada.',
  'player.message': 'Organização: {text}',
  'player.ended': 'O jogo terminou.',
  'player.tie': 'Empate',
  'player.winner': 'Vence a equipa {team}',
  'state.ready': 'pronto',
  'state.running': 'a decorrer',
  'state.paused': 'em pausa',
  'state.ended': 'terminado',

  // Acontecimentos
  'event.game.start': 'O jogo começou',
  'event.game.pause': 'Jogo em pausa',
  'event.game.resume': 'O jogo recomeçou',
  'event.game.end': 'O jogo terminou',
  'event.zone.captured': 'A equipa {team} capturou {zone}',
  'event.zone.neutralized': '{zone} ficou livre',
  'event.bomb.armed': 'Bomba armada pela equipa {team} ({fuse} s)',
  'event.bomb.defused': 'Bomba desarmada pela equipa {team}',
  'event.bomb.exploded': 'A bomba explodiu',
  'event.bomb.reset': 'A bomba voltou ao início',
  'event.score.delta': 'Pontos para a equipa {team}: {amount}',
  'event.code.used': 'A equipa {team} usou um código',
  'event.player.respawn': '{player} voltou ao jogo ({lives} vidas)',
  'event.player.respawn_one': '{player} voltou ao jogo ({lives} vida)',
  'event.player.checkin': '{player} registou presença',
  'event.kill.confirmed': 'Baixa confirmada pela equipa {team} ({player})',
  'event.kill.denied': 'A equipa {team} recuperou a etiqueta de {player}',
  'event.team.eliminated': 'A equipa {team} ficou sem vidas',
  'event.holdall.scoring_start': 'A equipa {team} tem todas as zonas',
  'event.holdall.scoring_stop': 'A equipa {team} perdeu uma zona',
  'event.laststand.countdown_start': 'Último elemento: começou a contagem',
  'event.laststand.countdown_cancel': 'Último elemento: contagem cancelada',
  'event.laststand.defeated': 'Último elemento: a defesa caiu',
  'event.gm.message': 'Organização: {text}',
  'event.visibility.granted': 'A equipa {team} vê o campo',
  'event.medic.heal':
      '{player} recebeu tratamento (ligaduras no kit: {remaining})',
  'event.medic.empty': 'Um kit de ligaduras ficou vazio',
  'event.hacking.solved': 'A equipa {team} hackeou um terminal',
  'event.hacking.solved.no_team': 'Um terminal foi hackeado',
  'event.vip.extracted': 'A equipa {team} chegou à zona de extração',
  'event.money.collected': '{player} recolheu {amount} de dinheiro',
  'event.money.deposited': '{player} depositou {amount} para a equipa {team}',
  'event.progressive.activated': 'A caixa {zone} está ativa (n.º {step}): é a única que pode ser capturada',
  'event.progressive.completed':
      'A equipa {team} completou a caixa {zone} (n.º {step})',
  'event.scenario.started': 'O cenário começou',
  'event.scenario.objective.completed': 'A equipa {team} cumpriu um objetivo',
  'event.scenario.objective.completed.no_team': 'Um objetivo foi cumprido',
  'event.scenario.objective.failed': 'A equipa {team} falhou um objetivo',
  'event.scenario.objective.failed.no_team': 'Um objetivo falhou',
  'event.scenario.objective.revealed': 'Novo objetivo para a equipa {team}',
  'event.scenario.objective.revealed.no_team': 'Novo objetivo',
  'event.scenario.objective.completed.named':
      'A equipa {team} cumpriu: {objective}',
  'event.scenario.objective.completed.named.no_team': 'Cumprido: {objective}',
  'event.scenario.objective.failed.named':
      'A equipa {team} falhou: {objective}',
  'event.scenario.objective.failed.named.no_team': 'Falhado: {objective}',
  'event.scenario.objective.revealed.named':
      'Novo objetivo para a equipa {team}: {objective}',
  'event.scenario.objective.revealed.named.no_team':
      'Novo objetivo: {objective}',
  'event.scenario.objective.revealed.leader':
      'O teu líder de squad tem novas ordens',
  'player.leader_orders': 'Ordens para o teu squad: o líder de squad passa-as',
  'event.chrono.violation': 'Réplica acima do limite',
  'event.node.tamper': 'Alguém mexeu numa caixa ({reason})',

  // Organização
  'gm.intro':
      'A consola da organização do controlador de campo. Escreve o endereço '
      'do controlador; a consola pede o código de acesso.',
  'gm.address': 'Endereço da consola',
  'gm.open': 'Abrir a consola',
  'gm.bad_url': 'Este endereço não serve.',
  'gm.change': 'Mudar de endereço',

  // Marshal
  'marshal.no_identity':
      'Para registar medições, o controlador do campo tem de te confirmar '
      'como marshal: faz o check-in no campo com o cartaz e a organização '
      'põe-te na lista. O teu nome e identificador vêm dessa lista e a chave '
      'de assinatura é criada automaticamente.',
  'marshal.identity': 'Quem és',
  'marshal.name': 'Nome do marshal',
  'marshal.id': 'Identificador do marshal',
  'marshal.field_id': 'Identificador do campo',
  'marshal.chrono_id': 'Identificador do cronógrafo',
  'marshal.key': 'Chave de assinatura',
  'marshal.no_key': 'Ainda não tens chave: as medições têm de ser assinadas.',
  'marshal.key_id': 'Chave pública {id}…',
  'marshal.new_key': 'Nova chave',
  'marshal.new_key_body':
      'As medições antigas continuam assinadas com a chave antiga; as novas '
      'passam a ser assinadas com a nova.',
  'marshal.records': 'Medições guardadas',
  'marshal.readings':
      '{n} medições neste telemóvel. Guardam-se 365 dias e depois são '
      'apagadas.',
  'marshal.readings_one':
      '{n} medição neste telemóvel. Guarda-se 365 dias e depois é apagada.',
  'marshal.erase': 'Apagar as medições de alguém',
  'marshal.erase_do': 'Apagar',
  'marshal.checking': 'A perguntar ao controlador do campo…',
  'marshal.you_are': 'O teu identificador de marshal é {id} ({name})',
  'marshal.id_from_gm': 'O identificador e o nome vêm da lista de marshals da organização; o controlador do campo confirmou-os.',
  'marshal.not_listed': 'O controlador do campo não te tem na lista de marshals. Pede à organização para te acrescentar como marshal.',
  'marshal.revoked': 'A organização retirou-te da lista de marshals, por isso este telemóvel já não é de marshal neste campo. As {n} séries por enviar ficam neste telemóvel e podem ser enviadas se a organização te voltar a acrescentar.',
  'marshal.revoked_one': 'A organização retirou-te da lista de marshals, por isso este telemóvel já não é de marshal neste campo. A {n} série por enviar fica neste telemóvel e pode ser enviada se a organização te voltar a acrescentar.',
  'marshal.offline_never': 'Sem ligação ao controlador do campo, e este telemóvel ainda não foi confirmado como marshal aqui. Liga-te uma vez à rede do campo e pergunta outra vez.',
  'marshal.offline_expired': 'Sem ligação ao controlador do campo, e a confirmação de {at} caducou. Liga-te à rede do campo e pergunta outra vez.',
  'marshal.offline_ok': 'Sem ligação: o controlador do campo confirmou-te como marshal {id} em {at}. Vale até {until}; depois disso, liga-te à rede do campo para confirmar outra vez.',
  'marshal.retry': 'Perguntar outra vez',
  'marshal.expired_now': 'A confirmação do controlador do campo caducou: pergunta outra vez antes de registar.',

  // Cronógrafo
  'chrono.title': 'Cronógrafo',
  'chrono.hint':
      'Check-in e verificações durante o jogo, com o limite do campo.',
  'chrono.template': 'Limites do campo',
  'chrono.template_set': 'Definidos pelo controlador do campo.',
  'chrono.template_local':
      'O controlador do campo julga com a sua própria lista, e é o veredicto '
      'dele que conta. Esta lista serve só para a pré-visualização neste '
      'telemóvel.',
  'chrono.template_unknown':
      'O controlador do campo usa os limites «{name}», que esta app não tem. '
      'O veredicto dele é o que conta; os valores aqui são só uma indicação.',
  'limits.portugal': 'Portugal',
  'limits.uk': 'Reino Unido',
  'limits.germany': 'Alemanha',
  'limits.generic_cqb': 'CQB genérico',
  'replica.class_rifle': 'Espingarda',
  'replica.class_dmr': 'DMR',
  'replica.class_sniper': 'Sniper',
  'replica.class_cqb': 'CQB',
  'replica.class_semi': 'Semiautomática',
  'chrono.unverified':
      'Os limites «{name}» não estão verificados: vêm da pesquisa do '
      'projeto, não de uma fonte oficial. Confirma-os com as regras atuais '
      'antes de os usares.',
  'chrono.checkin': 'Check-in',
  'chrono.spotcheck': 'Verificação',
  'chrono.replica': 'Réplica',
  'chrono.replica_nfc': 'Ou encosta a etiqueta da réplica.',
  'chrono.unknown_tag': 'Esta etiqueta não está no registo de réplicas.',
  'chrono.no_class': 'Os limites do campo não têm a classe «{class}».',
  'chrono.limit': 'Limite: {j} J ({fps} fps com 0,20 g)',
  'chrono.bb': 'Peso da BB',
  'chrono.velocity': 'Velocidade',
  'chrono.energy': 'Energia: {j} J',
  'chrono.record': 'Registar o disparo',
  'chrono.new_series': 'Nova série',
  'chrono.pass': 'PASSA',
  'chrono.warn': 'ATENÇÃO',
  'chrono.fail': 'CHUMBA',
  'chrono.highest': 'Mais alta: {j} J · limite {limit} J',
  'chrono.vs_checkin': 'Na entrada: {j} J (+{pct}% de tolerância)',

  // Réplicas
  'replica.title': 'Registo de réplicas',
  'replica.add': 'Registar réplica',
  'replica.none': 'Ainda não há réplicas registadas.',
  'replica.count': '{n} réplicas registadas',
  'replica.count_one': '{n} réplica registada',
  'replica.owner': 'Identificador de quem joga',
  'replica.type': 'Tipo',
  'replica.class': 'Classe',
  'replica.model': 'Marca e modelo',
  'replica.tag': 'Etiqueta da réplica',
  'replica.tap_tag': 'Encosta a etiqueta NFC da réplica, ou lê a etiqueta QR.',
  'replica.tag_read': 'Etiqueta: {uid}',
  'replica.scan': 'Ler etiqueta QR',
  'replica.scan_hint': 'Aponta para a etiqueta QR da réplica.',
  'replica.needs_tag': 'Falta a classe ou a etiqueta da réplica.',
  'replica.type_aeg': 'AEG',
  'replica.type_gbb': 'GBB',
  'replica.type_hpa': 'HPA',
  'replica.type_bolt_action': 'Ferrolho',
  'replica.type_dmr': 'DMR',
  'replica.type_sniper': 'Sniper',
  'replica.type_pistol': 'Pistola',
  'replica.type_shotgun': 'Caçadeira',

  // O bilhete impresso de quem se inscreveu, lido por um marshal (TKT-1)
  'ticket.title': 'Check-in com bilhete',
  'ticket.hint': 'Lê ou escreve o bilhete de check-in de quem se inscreveu.',
  'ticket.intro':
      'Quem se inscreveu online traz um bilhete de check-in: um código QR, em '
      'papel ou num ecrã, com o texto por baixo. Lê-o ou escreve o texto e o '
      'controlador do campo faz o check-in dessa pessoa. Liga-te ao Wi-Fi do '
      'campo.',
  'ticket.for_game': 'Jogo: {game}',
  'ticket.scan': 'Ler o bilhete',
  'ticket.scan_hint': 'Aponta a câmara para o código QR do bilhete',
  'ticket.text': 'O texto do bilhete',
  'ticket.text_hint': 'atalaia:ticket:… como está escrito por baixo do QR',
  'ticket.submit': 'Fazer o check-in',
  'ticket.sending': 'A perguntar ao controlador do campo…',
  'ticket.no_camera':
      'Este telemóvel não lê códigos QR: escreve o texto do bilhete.',
  'ticket.done': '{name} tem o check-in feito.',
  'ticket.pending':
      '{name} está na lista e espera pela verificação do cartão: vê o cartão '
      'da federação e marca "Cartão visto, confere" em Réplicas por '
      'cronografar.',
  'ticket.confirmed':
      '{name} esperava por uma confirmação da organização: check-in '
      'confirmado agora.',
  'ticket.already': '{name} já tinha o check-in feito: nada mudou.',
  'ticket.already_pending':
      '{name} já chegou e espera pela verificação do cartão: vê Réplicas por '
      'cronografar.',
  'ticket.not_newest':
      'Este não é o bilhete mais recente desta inscrição: foi feito um novo e '
      'este deixou de valer. Pede o bilhete novo, ou o nome na receção.',
  'ticket.not_listed':
      'A inscrição deste bilhete não está na lista deste jogo (é de outro '
      'jogo, ou a lista do site ainda não chegou). Fala com a organização.',
  'ticket.bad': 'Isto não é um bilhete de check-in, ou foi mal escrito.',
  'ticket.ended': 'O jogo terminou: já não se aceitam bilhetes.',
  'ticket.too_many':
      'Demasiados bilhetes num minuto: espera um pouco e tenta outra vez.',
  'ticket.offline':
      'Não é possível falar com o controlador do campo: liga-te ao Wi-Fi do '
      'campo e tenta outra vez.',
  'ticket.session': 'O teu check-in expirou: faz o check-in outra vez.',
  'ticket.refused': 'O controlador do campo recusou o bilhete: {error}',
  'ticket.recent': 'Lidos agora',
  'ticket.app_checkin_title': 'Há um check-in na app à espera deste bilhete',
  'ticket.app_checkin_body':
      'Alguém fez o check-in na app como "{app_name}" às {time} e espera pela '
      'confirmação da organização. O bilhete é de "{roster_name}", na lista do '
      'jogo. Confirma só se a pessoa à tua frente for quem fez o check-in '
      'nesse telemóvel.',
  'ticket.app_bound':
      'A app provou que é o telemóvel com que foi feita a inscrição neste '
      'jogo.',
  'ticket.app_unbound':
      'A app não provou que é o telemóvel da inscrição: pode ser uma cópia do '
      'bilhete (ou uma app mais antiga, ou uma inscrição feita na web).',
  'ticket.app_checkin_confirm': 'É a mesma pessoa: confirmar o check-in da app',
  'ticket.app_checkin_discard':
      'Não é: anular o check-in da app e fazer o check-in a quem tem o bilhete',
  'ticket.membership_title': 'A filiação não passa',
  'ticket.membership_body':
      '{verdict}. Faz o check-in mesmo assim só se o campo o permitir: a '
      'exceção fica registada.',
  'ticket.membership_override': 'Fazer o check-in mesmo assim (exceção)',
  'ticket.decision_cancelled': 'Nada mudou.',
  'ticket.unknown_name': '(sem nome)',
  'ticket.discarded':
      'O check-in da app foi anulado: {name}, quem tem o bilhete, tem o '
      'check-in feito. A app dessa pessoa pode fazer o check-in com o bilhete.',
  'ticket.discarded_pending':
      'O check-in da app foi anulado: {name}, quem tem o bilhete, espera pela '
      'verificação do cartão: vê Réplicas por cronografar.',

  // Etiquetas
  'tags.title': 'Etiquetas de quem joga',
  'tags.hint': 'Escrever as etiquetas NFC assinadas para um jogo.',
  'tags.intro':
      'As etiquetas são assinadas pelo controlador do campo, que guarda a '
      'chave do jogo: nunca precisas da chave de entrada do campo. Liga-te '
      'ao Wi-Fi do campo, escreve quem joga e encosta uma etiqueta virgem ao '
      'telemóvel.',
  'tags.for_game': 'Jogo: {game}',
  'tags.loading': 'A perguntar ao controlador do campo…',
  'tags.offline':
      'Não é possível falar com o controlador do campo: liga-te ao Wi-Fi do '
      'campo e tenta outra vez.',
  'tags.not_marshal':
      'O controlador do campo diz que não és marshal aqui: fala com a '
      'organização.',
  'tags.session': 'O teu check-in expirou: faz o check-in outra vez.',
  'tags.no_key':
      'O jogo não está a decorrer no controlador (terminou, ou perdeu a chave '
      'do jogo), por isso não pode assinar etiquetas.',
  'tags.refused': 'O controlador do campo recusou a etiqueta: {error}',
  'tags.bad_answer':
      'A resposta do controlador não é uma etiqueta válida para este jogador.',
  'tags.player': 'Identificador de quem joga',
  'tags.player_hint': 'Letras, algarismos, - _ e . (até 32), ex.: p-17',
  'tags.bad_player': 'O identificador tem 1 a 32 letras, algarismos, -, _ ou .',
  'tags.no_team': 'Sem equipa',
  'tags.write': 'Escrever a etiqueta',
  'tags.hold': 'Encosta a etiqueta às costas do telemóvel…',
  'tags.written': 'Escritas agora',
  'tags.write_not_ndef': 'Esta etiqueta não aceita dados NDEF.',
  'tags.write_read_only': 'Esta etiqueta está bloqueada.',
  'tags.write_too_small': 'A etiqueta é pequena demais.',
  'tags.write_io':
      'A escrita falhou: mantém a etiqueta encostada e tenta outra vez.',
  'tags.write_unavailable': 'Este telemóvel não escreve etiquetas NFC.',

  // Check-in no campo, réplicas por cronografar, posições (fase E)
  'checkin.title': 'Check-in no campo',
  'checkin.intro': 'Lê o cartaz de check-in do campo com a câmara (ou cola o texto dele). O telemóvel liga-se ao controlador do campo pela rede Wi-Fi do campo; não precisa de internet.',
  'checkin.scan': 'Ler o cartaz',
  'checkin.scan_hint': 'Aponta para o código QR do cartaz de check-in',
  'checkin.by_text': 'Ou cola o texto do cartaz',
  'checkin.text_hint': 'atalaia:checkin:…',
  'checkin.use_text': 'Usar este texto',
  'checkin.bad_poster':
      'Este cartaz de check-in não se consegue ler. Pede outro à organização.',
  'checkin.not_poster': 'Isto não é um cartaz de check-in do Atalaia.',
  // Why the field controller did not answer (check-R5)
  'diag.title': 'Detalhes',
  'diag.timeout': 'sem resposta a tempo',
  'diag.refused': 'ligação recusada',
  'diag.unreachable': 'sem caminho até ao endereço',
  'diag.tls': 'certificado não aceite',
  'diag.http': 'HTTP {status}',
  'diag.other': 'erro de ligação',
  'diag.line': '{kind} · {url} · {time}',
  'checkin.unreachable': 'O controlador do campo não responde. Estás ligado à rede Wi-Fi do campo?',
  'checkin.join_wifi': 'O controlador do campo não responde: liga-te à rede Wi-Fi «{ssid}» e tenta outra vez.',
  'checkin.mismatch': 'O controlador que responde não é o do cartaz (cartaz {poster}, controlador {got}). Não continues e avisa a organização.',
  'checkin.not_controller':
      'Quem responde neste endereço não é um controlador de campo.',
  'checkin.changed': 'Este campo já foi confiado com outro certificado ({old}); o cartaz mostra {new}. Se a organização confirmar que o controlador mudou, esquece o campo e lê o cartaz outra vez.',
  'checkin.forget_field': 'Esquecer este campo',
  'checkin.error': 'O controlador recusou: {error}',
  'checkin.offline': 'Sem ligação ao controlador do campo: tenta outra vez quando estiveres na rede do campo.',
  'checkin.expired': 'Este check-in já não é válido: faz o check-in outra vez.',
  'checkin.connecting': 'A ligar ao controlador do campo…',
  'checkin.notice_title': 'Os teus dados em {field}',
  'checkin.notice_ok': 'Li e quero continuar',
  'checkin.notice_changed': 'O aviso de privacidade mudou. Lê-o e confirma outra vez. A partilha da tua posição fica desligada até a marcares de novo.',
  'checkin.trusted': 'Certificado do campo {ca}',
  'checkin.no_games': 'Não há nenhum jogo aberto para check-in neste campo.',
  'checkin.game': 'Jogo',
  'checkin.for_game': 'Jogo: {game}',
  'checkin.name': 'Nome ou alcunha',
  'checkin.name_hint':
      'É o que a organização e os marshals veem; quem joga contigo não.',
  'checkin.federation_required': 'Número de federado ({label})',
  'checkin.federation_optional': 'Número de federado ({label}, opcional)',
  'checkin.federation_hint':
      'A organização confere o cartão à entrada; a app não o verifica.',
  'checkin.need_name': 'Escreve um nome ou uma alcunha.',
  'checkin.need_federation': 'Este campo pede o número de federado ({label}).',
  'checkin.pick_game': 'Escolhe o jogo.',
  'checkin.team_pref': 'Equipa preferida',
  'checkin.any_team': 'Qualquer uma',
  'checkin.bring': 'Réplicas que trazes',
  'checkin.submit': 'Fazer o check-in',
  'checkin.status_title': 'O meu check-in',
  'checkin.status.pending': 'À espera de confirmação na mesa da organização.',
  'checkin.status.checked_in': 'Check-in feito.',
  'checkin.status.left': 'Saíste deste jogo.',
  'checkin.status.removed': 'A organização retirou este check-in.',
  'checkin.role.player': 'Jogador/a',
  'checkin.role.squad_leader': 'Líder de squad',
  'checkin.role.vip': 'VIP',
  'checkin.role.marshal': 'Marshal',
  'checkin.role.gm': 'Organização',
  'checkin.role.spectator': 'Espectador/a',
  'checkin.my_declaration': 'As minhas réplicas neste jogo',
  'checkin.no_replicas': 'Ainda não declaraste nenhuma réplica.',
  'checkin.declare': 'Escolher as réplicas',
  'checkin.follow': 'Seguir o jogo',
  'checkin.leave': 'Sair do jogo',
  'checkin.leave_body': 'O teu nome e o número de federado são apagados deste jogo. As réplicas já cronografadas ficam registadas.',
  'checkin.left': 'Saíste do jogo; os teus dados foram apagados.',
  'chrono_state.pending': 'por cronografar',
  'chrono_state.passed': 'aprovada',
  'chrono_state.refused': 'recusada',
  'chrono_state.withdrawn': 'retirada',
  'chrono_state.refused_today': 'recusada hoje',
  'declare.title': 'As réplicas deste jogo',
  'declare.intro': 'Escolhe as réplicas que vais usar neste jogo (até {max}). Leva-as aos marshals para a cronografagem.',
  'declare.none': 'Ainda não tens réplicas: junta as tuas.',
  'declare.add': 'Juntar uma réplica',
  'declare.type': 'Tipo',
  'declare.class': 'Classe',
  'declare.make': 'Marca e modelo (opcional)',
  'declare.save': 'Guardar',
  'declare.saved': 'Guardado: a organização e os marshals já as veem.',
  'declare.locked': 'Uma réplica já cronografada fica declarada: fala com um marshal para a mudar.',
  'queue.title': 'Réplicas por cronografar',
  'queue.hint': 'A lista do campo: quem declarou réplicas que ainda não passaram no cronógrafo.',
  'queue.check_in_first': 'Primeiro faz o check-in no campo com o cartaz; depois a organização dá-te o papel de marshal.',
  'queue.not_marshal': 'Esta lista é só para marshals e para a organização.',
  'queue.counts':
      'Por cronografar: {pending} · aprovadas: {passed} · recusadas: {refused}',
  'queue.scan': 'Ler a etiqueta de uma réplica',
  'queue.scan_hint': 'Aponta para a etiqueta QR da réplica',
  'queue.not_found': 'Esta réplica não está declarada neste jogo: escolhe a declaração do jogador ou da jogadora.',
  'queue.refresh': 'Atualizar',
  'queue.empty': 'Ninguém declarou réplicas ainda.',
  'queue.manual': 'Check-in à mão',
  'queue.manual_do': 'Fazer o check-in',
  'queue.manual_done': 'Check-in feito: {id}',
  'queue.send_pending': 'Enviar {n} séries por enviar',
  'queue.send_pending_one': 'Enviar {n} série por enviar',
  'queue.send_failed': '{n} séries não foram aceites; ficam neste telemóvel.',
  'queue.send_failed_one': '{n} série não foi aceite; fica neste telemóvel.',
  'queue.held': '{n} séries não foram aceites porque o controlador não te tem na lista de marshals; ficam neste telemóvel.',
  'queue.held_one': '{n} série não foi aceite porque o controlador não te tem na lista de marshals; fica neste telemóvel.',
  'queue.waiting_confirmation': 'à espera de confirmação',
  'queue.sticker_title': 'Usar um autocolante NFC?',
  'queue.sticker_body': 'Encostar o autocolante NFC da réplica ao telemóvel para a registar por ele, ou usar a etiqueta QR impressa.',
  'queue.sticker_qr': 'Usar a etiqueta QR',
  'queue.sticker_taken': 'Este autocolante já está registado noutra réplica.',
  'queue.unregistered': 'ainda sem registo',
  'label.title': 'Etiqueta da réplica',
  'label.show': 'Mostrar etiqueta',
  'label.share': 'Partilhar / imprimir etiqueta',
  'label.share_all': 'Partilhar / imprimir todas as etiquetas',
  'label.share_title': 'Etiquetas de réplicas',
  'label.hint': 'Cola esta etiqueta na réplica. O marshal lê-a para encontrar a réplica na lista do cronógrafo. Só tem este código, nada sobre ti. Imprime-se a 30 × 30 mm; várias etiquetas cabem numa folha A4.',
  'label.share_unavailable': 'Este telemóvel não consegue passar um ficheiro à partilha. Usa antes Mostrar etiqueta.',
  'label.share_failed': 'A partilha não abriu.',
  'label.none_yet':
      'A etiqueta aparece aqui depois de declarares esta réplica num jogo.',
  'chrono.send': 'Enviar ao controlador',
  'chrono.sent_pass': 'Enviado: aprovada.',
  'chrono.sent_fail': 'Enviado: recusada.',
  'chrono.sent_warn': 'Enviado: aviso.',
  'chrono.sent_unjudged': 'Enviado: sem classe para comparar.',
  'chrono.sent_null': 'Enviado.',
  'chrono.send_failed':
      'Não foi enviado: {error}. Fica neste telemóvel para enviar depois.',
  'player.checkin': 'Check-in no campo',
  'player.watch': 'Seguir um jogo sem check-in',
  'player.continue': 'Continuar: {game}',
  'player.me': 'Tu: {role}, {team}',
  'player.no_team': 'ainda sem equipa',
  'player.positions': 'Posições que vês: {n}',
  'player.share': 'Partilhar a minha posição com o jogo durante este jogo',
  'player.share_hint': 'Só durante o jogo; o controlador decide quem a vê. A organização e os marshals veem-na nos seus dispositivos ATAK.',
  'player.share_on': 'A partilhar: {n} posições enviadas',
  'player.share_on_one': 'A partilhar: {n} posição enviada',
  'player.share_mode_gps': 'A partilhar só por GPS',
  'player.share_mode_beacons': 'A partilhar por GPS e balizas',
  'player.share_stopped':
      'A partilha parou: o jogo terminou ou o check-in mudou.',
  'player.no_location': 'Este telemóvel não tem localização.',
  'player.location_denied': 'Sem autorização para a localização.',
  'player.location_denied_ios': 'Sem autorização para a localização. Permite-a em Definições > Atalaia > Localização (Ao Usar a Aplicação) e confirma que os Serviços de Localização estão ligados.',
  'player.share_ios_note': 'No iPhone a posição só é partilhada enquanto o Atalaia está aberto no ecrã: pára se mudares de aplicação ou bloqueares o telemóvel, e continua quando voltas.',
  'player.sharing_title': 'Atalaia: a partilhar a posição',
  'player.sharing_text': 'Durante o jogo',
  // O aviso de fora do campo (decisões MF-31 a MF-40)
  'player.out_title': 'Fora do campo',
  'player.out_text': 'Saíste do limite do campo. Volta para dentro.',
  'player.bounds_watch': 'Este telemóvel vibra se saíres do limite do campo.',
  'prop.link.connecting': 'A ligar ao controlador…',
  'prop.link.linked': 'Ligado ao controlador pela rede Wi-Fi',
  'prop.link.refused': 'O controlador recusou este dispositivo (outro jogo?)',
  'prop.link.offline': 'Sem ligação ao controlador: a tentar outra vez…',
  'prop.link.closed': 'Outro dispositivo tomou o lugar deste',
  'prop.radio.configuring': 'A preparar o rádio do módulo…',
  'prop.radio.linked': 'O rádio do módulo está no canal do campo',
  'prop.radio.heard': 'Ligado ao controlador pelo rádio do módulo',
  'prop.radio.offline': 'O rádio do módulo não responde: a tentar outra vez…',
  'prop.radio.closed': 'O rádio do módulo está desligado',
  'prop.gm_message': 'Organização: {text}',
  // Balizas interiores (decisões BLE-1 a BLE-9)
  'player.beacons_why_title': 'Posições no interior (opcional)',
  'player.beacons_why': 'A posição por GPS é partilhada de qualquer forma. Este campo tem balizas Bluetooth no interior: com elas, a posição indica também o piso e a divisão. O Atalaia ouve só as balizas do campo, só enquanto a posição é partilhada, e envia apenas qual é a mais forte. O Android pede para isso as autorizações de Bluetooth e de localização.',
  'player.beacons_allow': 'Usar as balizas',
  'player.beacons_skip': 'Só GPS',
  'player.beacons_on':
      'A ouvir as balizas do campo: no interior a tua posição é a divisão.',
  'player.beacons_denied': 'As posições no interior estão desligadas: sem autorização para o Bluetooth.',
  'player.beacons_off': 'As posições no interior estão desligadas: o Bluetooth está desligado. Liga-o e partilha outra vez.',
  'player.beacons_unavailable':
      'Este telemóvel não consegue ouvir as balizas do campo.',
  'player.beacons_why_ios': 'A posição por GPS é partilhada de qualquer forma. Este campo tem balizas Bluetooth no interior: com elas, a posição indica também o piso e a divisão. O Atalaia ouve só as balizas do campo, só enquanto a posição é partilhada, e envia apenas qual é a mais forte. O iPhone pede para isso a autorização de localização (o Bluetooth é usado pelas balizas, não é pedido).',
  'player.beacons_on_ios': 'A ouvir as balizas do campo, só enquanto o Atalaia está aberto no ecrã: no interior a tua posição é a divisão. Com o telemóvel bloqueado ou outra aplicação à frente, a posição volta ao GPS e mantém o último piso.',
  'player.my_room': 'A tua posição: {room}',
  'player.map_title': 'Mapa do campo',
  'player.map_semantics': 'Mapa do campo, {level}: {n} posições',
  'player.map_semantics_one': 'Mapa do campo, {level}: {n} posição',
  'player.map_off_plan': '{n} posições fora desta planta',
  'player.map_off_plan_one': '{n} posição fora desta planta',
  'player.map_level_unknown':
      'Pontos vazios: quem ainda não disse em que piso está.',
  'player.map_level_unknown_short': 'piso desconhecido',
  'player.map_cell': 'A tua quadrícula: {cell}',
  'player.map_you': 'Tu',
  'player.map_player': 'Participante',
  'player.map_player_team': 'Participante de {team}',
  'player.level_n': 'Piso {n}',
  'player.level_title': 'Em que piso estás?',
  'player.level_unknown': 'Não sei',
  'player.level_hint': 'A tua equipa vê-te nesse piso. O telemóvel não distingue os pisos sozinho.',
  'player.level_beacon': 'O teu piso vem da baliza da sala: {level}.',
  'player.feature.safe_zone': 'Zona segura',
  'player.feature.respawn': 'Respawn',
  'player.feature.hq': 'Quartel-general',
  'player.feature.parking': 'Estacionamento',
  'player.feature.first_aid': 'Primeiros socorros',
  'player.feature.objective': 'Objetivo',
  'player.feature.other': 'Outro',
  'player.feature.boundary': 'Limite do campo',
  'player.share_hint_squads': 'Só durante o jogo; o controlador decide quem a vê: o teu squad, se o jogo o permitir, e a organização e os marshals nos seus dispositivos ATAK.',
  'checkin.team_squad': '{team} › squad {squad}',
  'branding.logo': 'Logótipo de {name}',
  // Inscrições online no servidor do campo (decisão S16-13)
  'player.site': 'Inscrições online',
  'site.title': 'Inscrições online',
  'site.intro':
      'As inscrições num jogo fazem-se com uma conta no site do campo. '
      'Abre o botão «Fazer a inscrição» da página do jogo, ou cola aqui o '
      'endereço da página do campo ou do jogo.',
  'site.address': 'Endereço da página do campo ou do jogo',
  'site.open': 'Abrir',
  'site.bad_address': 'Isto não é o endereço de uma página de campo ou de jogo (https://…/f/…).',
  'site.confirm_text':
      'Vais entrar com a tua conta em {host}. Só continues se for o site do '
      'campo onde vais jogar: quem fez a ligação pode ter escrito outro site.',
  'site.confirm': 'É este o site, continuar',
  'site.login_at': 'Entrar em {host}',
  'site.login_hint':
      'Com a conta que criaste neste site. A app guarda a sessão neste '
      'telemóvel; a palavra-passe não fica guardada.',
  'site.username': 'Nome de utilizador',
  'site.password': 'Palavra-passe',
  'site.login': 'Entrar',
  'site.need_login': 'Escreve o nome de utilizador e a palavra-passe.',
  'site.totp_text':
      'Esta conta tem verificação em dois passos: escreve o código da tua '
      'app de autenticação.',
  'site.code': 'Código de 6 algarismos',
  'site.logged_in': 'Com a conta {user} em {host}',
  'site.logout': 'Sair da conta',
  'site.games': 'Jogos',
  'site.no_games': 'Este campo não tem jogos publicados para os próximos dias.',
  'site.game_gone': 'Esse jogo já não está publicado ou já terminou.',
  'site.cancelled': 'Cancelado',
  'site.cancelled_reason': 'Este jogo foi cancelado: {reason}',
  'site.open_until': 'Inscrições abertas até {when}',
  'site.left': '{n} lugares',
  'site.left_one': '{n} lugar',
  'site.opens': 'As inscrições abrem a {when}',
  'site.full': 'Esgotado',
  'site.closed': 'Inscrições fechadas',
  'site.no_online': 'Sem inscrição online: fala com a organização do campo.',
  'site.reg.registered': 'Tens inscrição neste jogo.',
  'site.reg.checked_in': 'Fizeste o check-in neste jogo.',
  'site.reg.no_show': 'Não compareceste a este jogo.',
  'site.reg.cancelled': 'Cancelaste a inscrição.',
  'site.form': 'Inscrição',
  'site.form_change': 'Alterar a inscrição',
  'site.name_hint': 'O nome que a organização e os marshals veem neste jogo.',
  'site.replicas': 'Réplicas que vais usar (até {n})',
  'site.class_not_here': '{class}: este campo não tem esta classe',
  'site.too_many': 'Este campo aceita até {n} réplicas por pessoa.',
  'site.too_many_one': 'Este campo aceita até {n} réplica por pessoa.',
  'site.register': 'Fazer a inscrição',
  'site.save': 'Guardar as alterações',
  'site.changed': 'Inscrição alterada.',
  'site.cancel_reg': 'Cancelar a inscrição',
  'site.cancel_title': 'Cancelar a inscrição?',
  'site.cancel_text':
      'Deixas de ter lugar em {game} e o bilhete de check-in deixa de valer.',
  'site.cancel_yes': 'Cancelar a inscrição',
  'site.data_note':
      'O campo recebe o nome escolhido para o jogo, a preferência de equipa, '
      'o número de federado (se o jogo o pedir) e as réplicas declaradas, e '
      'apaga-os 30 dias depois do jogo.',
  'site.show_ticket': 'Mostrar o bilhete de check-in',
  'site.no_ticket_here':
      'O bilhete desta inscrição não está neste telemóvel. Pede um novo: o '
      'antigo deixa de valer.',
  'site.new_ticket': 'Pedir um bilhete novo',
  'site.ticket': 'Bilhete de check-in',
  'site.ticket_text':
      'No campo, mostra este código a um marshal, ou faz o check-in na app '
      'com «Check-in no campo» e escolhe esta inscrição. O texto do bilhete:',
  'site.copy': 'Copiar o texto',
  'site.copied': 'Copiado.',
  'site.ticket_secret':
      'Quem tiver este bilhete pode fazer o check-in no teu lugar: não o '
      'partilhes.',
  'site.my_tickets': 'Os meus bilhetes',
  'site.no_tickets': 'Ainda não há bilhetes neste telemóvel.',
  'site.claim': 'Usar o meu ID deste telemóvel',
  'site.claim_text':
      'Se já fizeste check-in em {field} com este telemóvel, a conta pode '
      'ficar com o mesmo ID de participante (as tuas réplicas e '
      'cronografagens). O controlador do campo confirma-o na próxima '
      'sincronização.',
  'site.claim_pick': 'Os IDs deste telemóvel',
  'site.claim_at': 'No controlador {field}',
  'site.claim_none': 'Este telemóvel ainda não fez check-in em nenhum campo.',
  'site.claim_send': 'Pedir este ID',
  'site.claim_linked': 'A conta já tem o ID {id} neste campo.',
  'site.claim.pending':
      'Pedido enviado: à espera da confirmação do controlador do campo.',
  'site.claim.confirmed': 'Confirmado.',
  'site.claim.refused':
      'O controlador do campo não confirmou esse ID (outro telemóvel, ou um '
      'check-in feito à mão).',
  'site.error': 'O site recusou: {error}',

  // Histórico de jogos
  'history.title': 'Histórico de jogos',
  'history.reload': 'Atualizar',
  'history.intro':
      'Os jogos em que participaste, segundo os registos do site dos campos '
      'onde esta conta tem um ID de jogador: as pontuações e os teus '
      'próprios eventos.',
  'history.none':
      'Ainda não há jogos. Um jogo aparece aqui quando o campo o envia para '
      'o site.',
  'history.unnamed': 'Jogo',
  'history.at': 'No campo {field}',
  'history.state.ready': 'Por começar',
  'history.state.running': 'A decorrer',
  'history.state.paused': 'Em pausa',
  'history.state.ended': 'Terminado',
  'history.winner': 'Vencedora: {team}',
  'history.no_winner': 'Sem vencedora (empate, ou sem pontos).',
  'history.scores': 'Pontuações',
  'history.no_scores': 'O site não tem pontuações deste jogo.',
  'history.events': 'Os teus eventos',
  'history.no_events': 'O site não tem eventos teus neste jogo.',
  'history.registered': 'Fizeste o check-in neste jogo.',
  'history.you': 'tu',
  'site.err.offline': 'Sem ligação ao site. Tenta outra vez daqui a pouco.',
  'site.err.login_required': 'A sessão terminou: entra outra vez.',
  'site.err.invalid_credentials':
      'Nome de utilizador ou palavra-passe errados.',
  'site.err.invalid_code': 'Código errado. Tenta o código seguinte.',
  'site.err.invalid_totp_session':
      'O passo do código expirou: escreve outra vez a palavra-passe.',
  'site.err.too_many_attempts': 'Demasiadas tentativas: espera um pouco.',
  'site.err.field_not_found': 'Este site não tem esse campo.',
  'site.err.http_404':
      'Este site não tem inscrições online (versão antiga do servidor?).',
  'site.err.scheduled_game_not_found': 'Esse jogo já não existe.',
  'site.err.registration_not_found': 'Essa inscrição já não existe.',
  'site.err.registration_closed': 'As inscrições deste jogo estão fechadas.',
  'site.err.game_full': 'Este jogo está esgotado.',
  'site.err.already_registered': 'Já tens inscrição neste jogo.',
  'site.err.not_registered': 'Esta inscrição já não está ativa.',
  'site.err.game_started': 'O jogo já começou.',
  'site.err.federation_number_required': 'Este jogo pede o número de federado.',
  'site.err.display_name_invalid': 'O nome tem de ter 1 a 32 caracteres.',
  'site.err.team_preference_invalid': 'Essa equipa não está neste jogo.',
  'site.err.too_many_replicas': 'Réplicas a mais para este campo.',
  'site.err.replica_class_invalid':
      'Uma das réplicas tem uma classe que este campo não tem.',
  'site.err.replicas_not_asked': 'Este jogo não pede réplicas na inscrição.',
  'site.err.player_id_exists':
      'A conta já tem um ID de participante neste campo.',
  'site.err.player_id_taken': 'Esse ID já é de outra conta.',
  'site.err.player_secret_invalid': 'O segredo deste ID não é válido.',
  'checkin.registered': 'Inscrição online',
  'checkin.no_registration': 'Sem inscrição (entrada no dia)',
  'checkin.registered_hint':
      'Se te inscreveste no site do campo, escolhe a inscrição: o bilhete vai '
      'com o check-in.',
  'checkin.ticket_other_id':
      'Este telemóvel já tem outro ID neste campo. Usa «Usar o meu ID deste '
      'telemóvel» nas inscrições online, ou faz o check-in sem a inscrição.',

  // Controlador de campo (fatia S6 da PE24)
  'ctl.intro':
      'Este telemóvel faz de controlador de campo de um jogo pequeno, sem '
      'Raspberry Pi: corre o jogo, serve a consola da organização, o '
      'check-in e o marcador na rede Wi-Fi do campo, e fala com as caixas '
      'através de um módulo de E/S. Continua a correr com o ecrã apagado.',
  'ctl.refresh': 'Atualizar',
  'ctl.phase_stopped': 'Parado',
  'ctl.phase_starting': 'A arrancar…',
  'ctl.phase_running': 'A funcionar',
  'ctl.phase_stopping': 'A parar…',
  'ctl.stopped_hint':
      'Os jogos ficam guardados: ao arrancar outra vez, o jogo em curso '
      'continua.',
  'ctl.no_game': 'Sem jogo em curso. Cria um na consola.',
  'ctl.game': '{name}: {state}',
  'ctl.game_ready': 'pronto a começar',
  'ctl.game_running': 'a decorrer',
  'ctl.game_paused': 'em pausa',
  'ctl.game_ended': 'terminado',
  'ctl.clients':
      'Ligações: {stream} à consola ou ao marcador, {mqtt} por MQTT, {props} '
      'de dispositivos de jogo por Wi-Fi.',
  'ctl.start': 'Arrancar o controlador',
  'ctl.stop': 'Parar o controlador',
  'ctl.error_storage':
      'Este telemóvel não deu uma pasta privada à app: o controlador não '
      'pode guardar os jogos.',
  'ctl.error_start': 'O controlador não arrancou.',
  'ctl.error_ended': 'O controlador parou sozinho.',
  'ctl.no_foreground':
      'O Android não deixou abrir a notificação do controlador: com o ecrã '
      'apagado, pode parar. Deixa a app aberta ou dá-lhe a permissão de '
      'notificações.',
  'ctl.battery':
      'A otimização da bateria pode parar o controlador a meio de um jogo.',
  'ctl.battery_ask': 'Pedir a exceção',
  'ctl.network': 'Rede do campo',
  'ctl.open': 'Aberto na rede Wi-Fi do campo',
  'ctl.open_on':
      'Telemóveis, computadores e dispositivos de jogo ligam-se por HTTPS '
      '(porta 8443, com a CA do campo) e por MQTT sobre TLS (porta 8883, a mesma CA).',
  'ctl.open_off':
      'Só este telemóvel chega ao controlador: nada fica à escuta na rede.',
  'ctl.addresses': 'A consola, nos computadores da rede do campo:',
  'ctl.no_address':
      'Este telemóvel não está em nenhuma rede Wi-Fi: liga o hotspot ou '
      'junta-te à rede do campo.',
  'ctl.ca': 'Impressão digital da CA do campo',
  'ctl.ca_hint':
      'Vai no cartaz de check-in: os telemóveis de quem joga confirmam-na.',
  'ctl.wifi': 'Wi-Fi do campo',
  'ctl.wifi_unavailable': 'Não é possível ver o Wi-Fi neste telemóvel.',
  'ctl.wifi_off': 'Wi-Fi desligado',
  'ctl.wifi_network': 'Na rede {ssid}',
  'ctl.wifi_unknown': 'Numa rede Wi-Fi (o nome precisa da localização)',
  'ctl.hotspot_on': 'Hotspot ligado',
  'ctl.hotspot_off': 'Hotspot desligado',
  'ctl.hotspot_unknown': 'Hotspot: estado desconhecido',
  'ctl.hotspot_settings': 'Definições do hotspot',
  'ctl.wifi_settings': 'Definições de Wi-Fi',
  'ctl.local_intro':
      'Sem router nem hotspot? O telemóvel pode criar uma rede só para este '
      'jogo (o Android escolhe o nome e a palavra-passe e muda-os de cada '
      'vez: não os ponhas no cartaz).',
  'ctl.local_start': 'Criar uma rede para o jogo',
  'ctl.local_stop': 'Desligar a rede do jogo',
  'ctl.local_on': 'Rede do jogo: {ssid}',
  'ctl.local_password': 'Palavra-passe: {password}',
  'ctl.local_qr':
      'Código QR para entrar na rede {ssid}: quem joga lê-o com a câmara.',
  'ctl.local_error_permission':
      'Falta a permissão de dispositivos próximos (ou de localização).',
  'ctl.local_error_location_off': 'Liga a localização e tenta outra vez.',
  'ctl.local_error_incompatible_mode':
      'Este telemóvel não cria a rede enquanto está noutra rede Wi-Fi ou com '
      'o hotspot ligado.',
  'ctl.local_error_tethering_disallowed':
      'Este telemóvel não deixa partilhar a ligação.',
  'ctl.local_error_no_channel': 'Não há um canal Wi-Fi livre.',
  'ctl.local_error_generic': 'O Android não criou a rede.',
  'ctl.local_error_unavailable': 'Não é possível criar redes neste telemóvel.',
  'ctl.radio': 'Rádio',
  'ctl.radio_none': 'Sem rádio: só dispositivos de jogo por Wi-Fi',
  'ctl.radio_pod': 'Módulo de E/S: {name}',
  'ctl.radio_hint':
      'As caixas do campo precisam de um módulo de E/S ligado por USB ou '
      'Bluetooth.',
  'ctl.radio_locked': 'Para mudar o rádio, para o controlador.',
  'ctl.radio_up': 'Rádio ligado',
  'ctl.radio_down': 'Rádio em baixo',
  'ctl.radio_connecting': 'A ligar ao rádio…',
  'ctl.stuck_no_watch_modem': 'O firmware deste modem de rádio USB não consegue dizer que caixas ficaram num jogo terminado: atualiza-o, para que o controlador as liberte sozinho. Até lá, tira a caixa do jogo na própria caixa: mantém * premido 3 s para o menu de administração, “Sair do jogo”, ou escreve @leave <PIN de administração> na sua consola USB.',
  'ctl.stuck_no_watch_pod': 'Um módulo de E/S não consegue dizer que caixas ficaram num jogo terminado. Para que o controlador as liberte sozinho, usa um modem de rádio USB com o firmware atualizado. Até lá, tira a caixa do jogo na própria caixa: mantém * premido 3 s para o menu de administração, “Sair do jogo”, ou escreve @leave <PIN de administração> na sua consola USB.',
  'ctl.pod_forget': 'Desligar o módulo',
  'ctl.codes': 'Códigos de acesso',
  'ctl.codes_hint':
      'A consola pede um destes. O da organização manda no jogo: não o '
      'mostres a quem joga.',
  'ctl.code_gm': 'Código da organização',
  'ctl.code_read': 'Código só de leitura (marcador)',
  // Slice S7c: the field card written by this phone's NFC.
  'ctl.card': 'Cartão de campo',
  'ctl.card_hint':
      'As caixas novas entram neste campo com o cartão de campo: escreve-o '
      'num cartão NTAG215 ou NTAG216 e encosta-o uma vez a cada caixa nova. '
      'As caixas com ecrã também podem ser emparelhadas pelo código que '
      'mostram (separador Adotar da consola).',
  'ctl.card_write': 'Escrever o cartão de campo',
  'ctl.card_warn_title': 'O segredo-mestre do campo',
  'ctl.card_warn':
      'Este cartão leva a chave de entrada do campo: quem o tiver pode '
      'fazer cartões de entrada para as caixas deste campo e ler as chaves '
      'dos jogos seguintes enviadas por rádio. Guarda-o fechado à chave; se '
      'se perder ou for copiado, o campo precisa de uma chave nova.',
  'ctl.card_write_go': 'Escrever o cartão',
  'ctl.card_done': 'Cartão de campo escrito (campo {fingerprint}).',
  'ctl.card_failed': 'Não foi possível fazer o cartão de campo: tenta de novo.',
  'ctl.tags': 'Etiquetas de quem joga',
  'ctl.tags_hint':
      'Escreve as etiquetas NFC assinadas do jogo em curso com o NFC deste '
      'telemóvel. A chave do jogo fica neste telemóvel.',
  'ctl.tags_none':
      'Começa primeiro um jogo: as etiquetas são assinadas com a chave do '
      'jogo em curso.',
  'ctl.tags_open': 'Escrever etiquetas de quem joga',
  'ctl.house': 'Regras para quem joga',
  'ctl.firmware': 'Atualizações de firmware',
  'ctl.fw_keys': 'Chaves das versões de firmware',
  'ctl.fw_keys_none':
      'Nenhuma: este controlador não aceita versões de firmware para as '
      'caixas.',
  'ctl.fw_keys_set': '{n} chaves: aceita as versões que assinam.',
  'ctl.fw_keys_set_one': '{n} chave: aceita as versões que assina.',
  'ctl.fw_keys_hint':
      'As metades públicas das chaves de versão (base64, 44 caracteres '
      'cada), uma por linha, como em [firmware] release_keys do Pi. As '
      'caixas voltam a verificar cada versão com as chaves do seu próprio '
      'firmware. Um controlador ligado reinicia para as usar.',
  'ctl.fw_keys_bad':
      'Cada chave tem 44 caracteres base64 (32 bytes); no máximo 8.',
  'ctl.bleed': 'Tempo de sangramento',
  'ctl.bleed_none': 'Nenhum: cada pessoa usa a sua definição.',
  'ctl.bleed_set':
      '{n} segundos, comunicados aos temporizadores (os tempos do modo de jogo '
      'têm prioridade).',
  'ctl.bleed_hint':
      'Segundos, de 1 a 1800, que uma pessoa atingida tem antes de sair, como '
      'em [checkin] bleed_out_s do Pi. As aplicações usam-no no temporizador '
      'quando o modo de jogo não tem tempo próprio. É apenas um aviso: quem '
      'decide são as caixas. Vazio para não haver regra. Um controlador ligado '
      'reinicia para o usar.',
  'ctl.bleed_bad': 'Um número inteiro de 1 a 1800, ou vazio.',
  'ctl.code_hidden': 'Escondido',
  'ctl.show_codes': 'Mostrar os códigos',
  'ctl.hide_codes': 'Esconder os códigos',
  'ctl.copy': 'Copiar: {what}',
  'ctl.copied': 'Copiado: {what}',
  'ctl.console': 'Consola da organização',
  'ctl.open_console': 'Abrir a consola',
  'ctl.console_title': 'Consola deste controlador',
  'ctl.no_console':
      'Esta app foi feita sem os ficheiros da consola: abre-a a partir de um '
      'computador.',
  'ctl.poster_hint':
      'Para imprimir o cartaz de check-in, abre {url} num computador da rede '
      'do campo (separador Check-in).',
  'ctl.poster_hint_closed':
      'O cartaz de check-in precisa do controlador aberto na rede Wi-Fi do '
      'campo.',
  'ctl.notif_title': 'Atalaia: controlador de campo',
  'ctl.notif_starting': 'A arrancar…',
  'ctl.notif_idle': 'Sem jogo em curso',
  'ctl.notif_game': '{name}: {state}',
  // The phone controller's [modes] settings (slice S7b of PE24).
  'ctl_modes.title': 'Pacotes de modos',
  'ctl_modes.tile': 'Pacotes de modos (controlador de campo)',
  'ctl_modes.tile_hint':
      'Chaves de confiança: {keys}, chaves das caixas: {box}',
  'ctl_modes.intro': 'As chaves em que o controlador de campo deste telemóvel confia para pacotes de modos assinados, as chaves gravadas no firmware das caixas (o controlador só lhes oferece pacotes que aceitam), as chaves revogadas e o índice do registo: a secção [modes] de um Pi. Aplicam-se quando o controlador voltar a arrancar.',
  'ctl_modes.keys': 'Chaves de modos de confiança (uma por linha, base64)',
  'ctl_modes.box_keys': 'Chaves de modos das caixas (uma por linha, base64)',
  'ctl_modes.revoked':
      'Ids de chaves revogadas (um por linha, 16 dígitos hexadecimais)',
  'ctl_modes.index':
      'Índice do registo (um endereço https:// ou um ficheiro; opcional)',
  'ctl_modes.bad_key':
      'Linha {line}: não é uma chave de modos (base64 de 32 bytes).',
  'ctl_modes.bad_id':
      'Linha {line}: não é um id de chave (16 dígitos hexadecimais).',
  'ctl_modes.bad_index': 'O índice é um endereço https:// ou um ficheiro.',
  'ctl_modes.min_versions': 'Versão mínima por modo (uma por linha, id=versão, por exemplo org.exemplo.modo=1.2.0; opcional)',
  'ctl_modes.max_age': 'Dias em que a última lista de revogações ainda vale quando o índice não responde (0 a 3650; 30 por omissão)',
  'ctl_modes.bad_floor': 'Linha {line}: não é uma versão mínima (id=versão, por exemplo org.exemplo.modo=1.2.0).',
  'ctl_modes.bad_age': 'Os dias são um número de 0 a 3650.',
  'ctl_modes.saved':
      'Guardado: aplica-se quando o controlador voltar a arrancar.',
  // The phone controller's slice S7 settings (PE24-118 onward).
  'ctl_site.tile':
      'Servidor do site, substituição e ATAK (controlador de campo)',
  'ctl_site.tile_hint':
      'Substituição {mode}; servidor do site {sync}; ATAK {atak}',
  'ctl_site.on': 'ligado',
  'ctl_site.off': 'desligado',
  'ctl_site.title': 'Servidor do site, substituição e ATAK',
  'ctl_site.intro': 'O controlador de campo deste telemóvel como o controller.toml de um Pi o define: a substituição, o servidor do site do campo (os jogos, os registos e as pontuações vão para lá quando há internet; listas de inscritos, imagem do campo e biblioteca de cenários vêm de lá) e o feed para o ATAK. Aplica-se quando o controlador voltar a arrancar.',
  'ctl_site.failover': 'Substituição',
  'ctl_site.failover_auto': 'Substituição automática',
  'ctl_site.manual': 'Manual',
  'ctl_site.auto': 'Automático',
  'ctl_site.failover_hint': 'Manual: o GM promove um controlador de reserva. Automático: um controlador de reserva assume depois de três sinais em falta (30 s). Um telemóvel a bateria cede a um Pi ligado à corrente quando ambos se candidatam.',
  'ctl_site.sync': 'Servidor do site',
  'ctl_site.sync_hint': 'Primeiro offline: um jogo nunca espera pela rede.',
  'ctl_site.url': 'Endereço (https://…)',
  'ctl_site.key': 'Chave de API do campo (do servidor do site)',
  'ctl_site.key_set': 'Chave de API {fp}… (escreve outra para a substituir)',
  'ctl_site.branding': 'Imagem do campo, equipas guardadas e definições do check-in do servidor do site',
  'ctl_site.library':
      'Cenários e predefinições de jogo do campo do servidor do site',
  'ctl_site.remote_gm': 'GM remoto',
  'ctl_site.remote_gm_hint': 'Os GM do campo no servidor do site podem iniciar, pausar e terminar o jogo em curso. Desligado por omissão.',
  'ctl_site.push_walkins':
      'Enviar as chegadas sem inscrição ao servidor do site como convidados',
  'ctl_site.push_walkins_hint': 'Depois de um jogo da agenda, quem jogou sem inscrição vai para o servidor do site com o nome e os resultados de cronógrafo das réplicas; o servidor apaga-os 30 dias depois do jogo. Desligado por omissão: só o número.',
  'ctl_site.atak': 'Feed ATAK (Cursor on Target)',
  'ctl_site.atak_hint':
      'As caixas e as zonas nos mapas do ATAK, pelo Wi-Fi do campo.',
  'ctl_site.multicast': 'Endereço multicast (239.2.3.1:6969)',
  'ctl_site.staff': 'Dispositivos ATAK da organização (anfitrião:porta, separados por vírgulas)',
  'ctl_site.players': 'Posições dos jogadores para os dispositivos da organização (nunca para multicast)',
  'ctl_site.staff_tls': 'TLS para os dispositivos da organização (entrada SSL do ATAK, porta 8089)',
  'ctl_site.staff_tls_hint': 'As posições dos jogadores passam então cifradas pela rede. O certificado dos dispositivos da organização é verificado só com a AC abaixo, nunca com a do sistema.',
  'ctl_site.staff_tls_ca': 'Certificado da AC que os dispositivos da organização apresentam (texto PEM)',
  'ctl_site.staff_tls_cert':
      'Certificado de cliente deste controlador (texto PEM; opcional)',
  'ctl_site.staff_tls_key':
      'A sua chave privada (texto PEM; junto com o certificado)',
  'ctl_site.staff_tls_name': 'Nome nos certificados dos dispositivos (só quando os endereços são IP; opcional)',
  'ctl_site.remote': 'ATAK remoto através do servidor do site',
  'ctl_site.remote_players':
      'Também as posições dos jogadores através do servidor do site',
  'ctl_site.bad_sync': 'Servidor do site: {why}',
  'ctl_site.bad_atak': 'ATAK: {why}',
  'apd.section': 'Filiação numa APD',
  'apd.accepts_any': 'Qualquer APD é aceite.',
  'apd.accepts': 'APD aceites: {list}',
  'apd.pick': 'A APD',
  'apd.unlisted': 'Não consta da lista',
  'apd.number': 'Número de associado',
  'apd.number_required': 'Número de associado (obrigatório)',
  'apd.expires': 'Válido até (AAAA-MM-DD)',
  'apd.expires_required': 'Válido até, AAAA-MM-DD (obrigatório)',
  'apd.date_format': '2027-01-31',
  'apd.hint': 'A app não o verifica. À entrada, um marshal compara o que escreveste com o teu cartão físico, porque o campo tem de o verificar. Depois de o cartão ser confirmado, o número é apagado do controlador do campo.',
  'apd.need_number': 'Este campo pede o número de associado da APD.',
  'apd.need_expiry': 'Este campo pede a data de validade da filiação.',
  'apd.bad_date': 'Escreve-se a data como AAAA-MM-DD, por exemplo 2027-01-31.',
  'apd.until': 'até {date}',
  'apd.overridden': 'admitido por um marshal',
  'apd.status.valid': 'Filiação válida',
  'apd.status.expired': 'Filiação caducada',
  'apd.status.not_accepted': 'APD não aceite aqui',
  'apd.status.missing': 'Filiação em falta',
  'apd.hint_marshal': 'Um marshal vai conferir o cartão de associado com o que escreveste, e és admitido quando o confirmar.',
  'queue.confirm': 'Admitir',
  'queue.confirm_no_card': 'Admitir sem o cartão',
  'queue.card_seen': 'Cartão visto, confere',
  'apd.verdict_on': '{verdict} em {date}',
  'apd.card_by': 'cartão verificado por {who}',
  'checkin.share_position':
      'Partilhar a minha posição com o jogo durante este jogo',
  'checkin.share_position_hint': 'Opcional, e desligado se não marcares. A tua equipa ou squad (conforme o modo de jogo permitir), os marshals e a organização veem a tua posição no mapa; o GM remoto só a vê se o campo o ativar. Se não marcares, nada mais muda. Podes deixar de partilhar a qualquer momento durante o jogo.',
  'checkin.card_why': 'Porque se verifica o cartão: o campo tem de conferir o teu cartão de associado à entrada com os dados que escreveste aqui (uma obrigação legal nos campos em Portugal, o interesse legítimo do campo nos outros). Depois só ficam a associação, a data de validade, o resultado e quem verificou; o número é apagado.',
  'site.err.membership_missing':
      'Este campo exige o número de associado da APD para a inscrição.',
  'site.err.apd_not_accepted': 'Este campo não aceita essa APD.',
  'site.err.membership_expired':
      'A filiação já terá caducado no dia deste jogo.',
  // The remote GM may see shared positions (PKD-5)
  'player.share_remote_gm': 'Se o campo tiver um GM remoto com sessão iniciada no servidor do site, o GM remoto também vê a tua posição enquanto a partilhares. O servidor do site não a guarda.',
  // The account's login methods and the login without a password (PKA-1);
  // the texts are the site server's own (staff_i18n.py) where the same.
  'acct.passkey_cancelled':
      'A chave de acesso não foi usada (pedido cancelado ou expirado).',
  'acct.passkey_failed': 'Não foi possível entrar com a chave de acesso.',
  'acct.passkey_none': 'Esta conta não tem chaves de acesso.',
  'acct.oidc.state_invalid': 'Este pedido de entrada expirou ou não foi feito por esta app. Tentar de novo.',
  'acct.oidc.denied': 'A entrada foi recusada no fornecedor.',
  'acct.oidc.too_many_attempts':
      'Demasiadas contas novas a partir deste endereço. Tentar mais tarde.',
  'acct.oidc.quota_exceeded': 'Este campo chegou ao limite de contas. Falar com a organização do campo.',
  'acct.oidc.id_token_invalid':
      'A resposta do fornecedor não foi aceite. Tentar de novo.',
  'acct.oidc.token_exchange_failed':
      'O fornecedor recusou o pedido. Tentar de novo.',
  'acct.oidc.provider_unreachable':
      'Sem ligação ao fornecedor. Tentar de novo dentro de momentos.',
  'acct.oidc.try_again': 'Tentar de novo.',
  'acct.oidc.other': 'Não foi possível entrar com o fornecedor.',
  'acct.title': 'Formas de entrar',
  'acct.intro': 'As formas de entrar nesta conta: palavra-passe, Google, Microsoft ou Apple, chaves de acesso e o código TOTP. Cada alteração fica no registo de auditoria do servidor.',
  'acct.confirm_title': 'Confirmar que é esta conta',
  'acct.confirm_password': 'Palavra-passe atual',
  'acct.confirm_password_hint': 'As alterações abaixo pedem a palavra-passe atual. Escrevê-la aqui antes de as fazer.',
  'acct.confirm_recent': 'Esta conta não tem palavra-passe: as alterações pedem uma confirmação feita nos últimos 10 minutos (entrar também conta). Confirmar com uma das formas abaixo e repetir a ação.',
  'acct.stepup_needed': 'Esta conta tem um segundo fator (TOTP ou chave de acesso) ou uma função de equipa: mudar a forma de entrar (chaves de acesso, TOTP, palavra-passe, contas ligadas, junção de contas) pede primeiro o código TOTP ou a chave de acesso. Um início de sessão com Google, Microsoft ou Apple não basta.',
  'acct.confirm_with': 'Confirmar com {provider}',
  'acct.confirmed': 'Confirmado. Repetir a ação.',
  'acct.reauthed': 'Confirmado com o fornecedor. Repetir a ação.',
  'acct.providers_title': 'Google, Microsoft e Apple',
  'acct.providers_none': 'Nenhum login ligado a esta conta.',
  'acct.providers_off':
      'Este servidor não tem entrada com Google, Microsoft ou Apple.',
  'acct.provider_linked_at': 'ligado em {when}',
  'acct.provider_last_login': 'última entrada {when}',
  'acct.link': 'Ligar {provider}',
  'acct.unlink': 'Desligar',
  'acct.unlink_confirm': 'Desligar {provider} desta conta?',
  'acct.linked': 'Login ligado à conta.',
  'acct.unlinked': 'Login desligado.',
  'acct.passkeys_title': 'Chaves de acesso',
  'acct.passkeys_intro': 'Uma chave de acesso entra sem palavra-passe nem código e conta como segundo fator para as funções de administração, GM e marshal.',
  'acct.passkeys_none': 'Sem chaves de acesso.',
  'acct.passkey_name': 'Nome da nova chave de acesso',
  'acct.passkey_add': 'Adicionar chave de acesso',
  'acct.passkey_added': 'Chave de acesso adicionada.',
  'acct.passkey_unsupported': 'Este telemóvel não suporta chaves de acesso (precisa do Android 14 ou mais recente).',
  'acct.passkey_synced': 'sincronizada',
  'acct.passkey_device': 'só neste dispositivo',
  'acct.passkey_created': 'criada {when}',
  'acct.passkey_used': 'usada {when}',
  'acct.passkey_unused': 'nunca usada',
  'acct.rename': 'Mudar o nome',
  'acct.passkey_rename_label': 'Novo nome da chave de acesso',
  'acct.passkey_renamed': 'Nome guardado.',
  'acct.passkey_remove': 'Remover',
  'acct.passkey_remove_confirm': 'Remover a chave de acesso {name}?',
  'acct.passkey_removed': 'Chave de acesso removida.',
  'acct.pw_title': 'Palavra-passe',
  'acct.pw_state_set': 'Esta conta tem palavra-passe.',
  'acct.pw_state_none': 'Esta conta não tem palavra-passe.',
  'acct.pw_off': 'Neste servidor a entrada com palavra-passe está desligada: não se pode definir nem mudar uma.',
  'acct.pw_new': 'Nova palavra-passe',
  'acct.pw_set_button': 'Definir palavra-passe',
  'acct.pw_change_button': 'Mudar palavra-passe',
  'acct.pw_changed':
      'Palavra-passe guardada. As outras sessões desta conta terminaram.',
  'acct.pw_remove': 'Entrar sem palavra-passe',
  'acct.pw_remove_confirm': 'Remover a palavra-passe desta conta?',
  'acct.pw_removed': 'Palavra-passe removida.',
  'acct.totp_title': 'Código TOTP',
  'acct.totp_on': 'O TOTP está ativo nesta conta.',
  'acct.totp_off': 'O TOTP não está ativo nesta conta.',
  'acct.totp_enable': 'Ativar TOTP',
  'acct.totp_enrol_intro': 'Juntar este segredo à app de autenticação ({digits} algarismos, um código novo a cada {s} s) e escrever abaixo o código que a app mostra.',
  'acct.totp_secret': 'Segredo',
  'acct.totp_uri': 'Endereço otpauth (para apps que o aceitam)',
  'acct.totp_confirm': 'Ativar com este código',
  'acct.totp_enabled': 'TOTP ativado.',
  'acct.totp_disable_intro': 'Para desativar: o código atual da app, mais a palavra-passe acima se a conta a tiver.',
  'acct.totp_disable': 'Desativar TOTP',
  'acct.totp_disabled': 'TOTP desativado.',
  'acct.oidc.already_linked': 'Esta conta já tem esse login ligado.',
  'acct.oidc.identity_taken': 'Esse login já está ligado a outra conta.',
  'acct.oidc.provider_already_linked': 'Esta conta já tem um login deste fornecedor. Desligar primeiro o que existe.',
  'acct.oidc.identity_mismatch': 'Esse não é o login ligado a esta conta. Usar a mesma conta do fornecedor.',
  'acct.e.last_login_method': 'Essa é a última forma de entrar nesta conta: acrescentar primeiro outra.',
  'acct.e.second_factor_required_by_role': 'Uma função desta conta precisa de segundo fator (TOTP ou chave de acesso): ficar com pelo menos um.',
  'acct.e.totp_required_by_role': 'Uma função desta conta precisa de segundo fator: adicionar primeiro uma chave de acesso.',
  'acct.e.password_login_disabled': 'Neste servidor a entrada com palavra-passe está desligada: não se pode definir nem mudar uma.',
  'acct.e.confirmation_required': 'Confirmar primeiro que é esta conta (ver a confirmação acima) e repetir a ação.',
  'acct.e.mfa_required': 'Esta ação pede um segundo fator (TOTP ou chave de acesso): confirmar com o código ou a chave de acesso no painel de confirmação acima e repetir.',
  'acct.e.invalid_password': 'Palavra-passe errada.',
  'acct.e.invalid_code': 'Código errado.',
  'acct.e.no_password': 'Esta conta não tem palavra-passe.',
  'acct.e.identity_not_found': 'Esse login não está ligado a esta conta.',
  'acct.e.passkey_not_found': 'Essa chave de acesso já não existe.',
  'acct.e.too_many_passkeys':
      'Chaves de acesso a mais nesta conta. Remover uma primeiro.',
  'acct.e.passkey_exists': 'Esta chave de acesso já está registada.',
  'acct.e.passkey_invalid': 'O servidor não aceitou esta chave de acesso.',
  'acct.e.invalid_passkey': 'A chave de acesso não foi aceite.',
  'acct.e.invalid_challenge':
      'O pedido da chave de acesso expirou. Tentar de novo.',
  'acct.e.name_invalid': 'Esse nome não é válido.',
  'acct.e.totp_already_enabled': 'O TOTP já está ativo.',
  'acct.e.totp_not_pending': 'Começar primeiro a ativação do TOTP.',
  'acct.e.totp_not_enabled': 'O TOTP não está ativo.',
  'acct.e.no_passkey': 'Esta conta não tem chaves de acesso.',
  'acct.e.password_too_short': 'A palavra-passe é curta demais.',
  'acct.e.password_too_long': 'A palavra-passe é longa demais.',
  'acct.e.password_is_username':
      'A palavra-passe não pode ser igual ao nome da conta.',
  'acct.e.password_breached':
      'Esta palavra-passe consta de fugas de dados conhecidas. Escolher outra.',
  'acct.e.provider_not_configured': 'Este servidor não tem esse login.',
  'acct.browser_unavailable':
      'Não foi possível abrir o navegador do telemóvel.',
  'acct.oidc.cancelled': 'A entrada foi cancelada.',
  'acct.oidc.browser_unavailable': 'Não foi possível abrir o navegador do telemóvel, ou este servidor não aceita a entrada pela app.',
  'acct.waiting': 'À espera de {provider} no navegador…',
  'acct.waiting_cancel': 'Cancelar',
  'acct.open': 'Formas de entrar na conta',
  'acct.confirm_passkey': 'Confirmar com chave de acesso',
  'acct.confirm_code': 'Código TOTP',
  'acct.confirm_code_button': 'Confirmar com o código',
  'acct.passkey_name_hint': 'Nome da nova chave de acesso (opcional)',
  'acct.passkey_here':
      'A chave de acesso fica no gestor de chaves do telemóvel.',
  'acct.code': 'Código da app de autenticação',
  'acct.save': 'Guardar',
  'acct.cancel': 'Cancelar',
  'acct.remove_confirm_yes': 'Remover',
  'acct.unlink_yes': 'Desligar',
  'acct.pw_remove_yes': 'Remover',
  'acct.copy': 'Copiar',
  'acct.error_generic': 'Não foi possível: {error}',
  'site.login_or': 'ou',
  'site.login_with': 'Entrar com {provider}',
  'site.login_passkey': 'Entrar com uma chave de acesso',
  'site.login_waiting': 'À espera da entrada no navegador…',
  'site.login_waiting_cancel': 'Cancelar',
  'site.account': 'Formas de entrar na conta',
  // Android props fetch signed mode packages from their controller (PKF-1).
  'propmodes.keys': 'Chaves dos modos obtidos',
  'propmodes.keys_none':
      'Nenhuma: este dispositivo só corre os modos incluídos na aplicação.',
  'propmodes.keys_set':
      '{n} chaves: pode obter do controlador um modo que elas assinem.',
  'propmodes.keys_set_one':
      '{n} chave: pode obter do controlador um modo que ela assine.',
  'propmodes.keys_hint': 'As metades públicas (base64, 44 caracteres cada) das chaves de modo em que este dispositivo confia, uma por linha, no máximo 4: como as chaves de modo incluídas no firmware de uma caixa. Um jogo cujo modo a aplicação não tem só é obtido do controlador se uma chave desta lista o assinou. Não acrescentes uma chave que não te foi dada pelo projeto ou pelo teu clube.',
  'propmodes.keys_bad':
      'Cada chave tem 44 caracteres base64 (32 bytes); no máximo 4.',
  'propmodes.fetching':
      'A obter o modo do jogo do controlador e a verificar a assinatura…',
  'propmodes.err.no_key': 'Este dispositivo não confia em nenhuma chave de modo, por isso não aceita modos do controlador. Acrescenta a chave do projeto ou do teu clube nas Definições.',
  'propmodes.err.unreachable': 'Não foi possível chegar ao controlador com o certificado do campo. Liga-te ao Wi-Fi do campo e tenta outra vez.',
  'propmodes.err.not_offered': 'O controlador não oferece {mode}, ou o jogo já começou. Pede à organização que o envie assinado, ou que use modos incluídos.',
  'propmodes.err.download': 'A transferência de {mode} falhou ou não tinha o tamanho anunciado. Tenta outra vez.',
  'propmodes.err.bad_release': 'Recusado: a versão assinada de {mode} não está na forma aceite. Não foi executado.',
  'propmodes.err.bad_signature': 'Recusado: {mode} não está assinado, ou não o está por uma chave em que este dispositivo confia. Não foi executado.',
  'propmodes.err.kind':
      'Recusado: {mode} não é um tipo de pacote que um dispositivo execute.',
  'propmodes.err.tier':
      'Recusado: {mode} precisa de um dispositivo mais potente do que este.',
  'propmodes.err.builtin': 'Recusado: {mode} tem o identificador de um modo incluído na aplicação; esses nunca são substituídos.',
  'propmodes.err.too_big': 'Recusado: {mode} é grande demais para um dispositivo (256 KiB no máximo).',
  'propmodes.err.bad_hash':
      'Recusado: {mode} não é o ficheiro que foi assinado. Não foi executado.',
  'propmodes.err.bad_archive': 'Recusado: o pacote de {mode} está danificado ou não está na forma aceite. Não foi executado.',
  'propmodes.err.load': 'Recusado: {mode} não carrega no isolamento de execução. Não foi executado.',
  'propmodes.err.no_space': 'Sem espaço para {mode}: o telemóvel guarda no máximo 8 modos obtidos, 512 KiB no total.',
  'propmodes.err.other': 'Não foi possível obter o modo ({mode}).',
  // The membership texts of a field outside Portugal (decision MEM-4)
  'apd.section_m': 'Filiação numa associação',
  'apd.accepts_any_m': 'Qualquer associação é aceite.',
  'apd.accepts_m': 'Associações aceites: {list}',
  'apd.pick_m': 'A associação',
  'apd.need_number_m': 'Este campo pede o número de associado.',
  'apd.status.not_accepted_m': 'Associação não aceite aqui',
  'site.err.membership_missing_m':
      'Este campo exige o número de associado para a inscrição.',
  'site.err.apd_not_accepted_m': 'Este campo não aceita essa associação.',
  // The registration import on the phone controller's own screen (decision PIM-1);
  // the file and row texts are the console's (checkin_import in its i18n).
  'ctl.import': 'Lista de inscrições',
  'ctl.import_hint': 'Para um campo sem servidor do campo: importe uma lista de inscrições (CSV ou JSON) de outra plataforma como as pessoas esperadas deste jogo. Verifique primeiro; nada muda até se importar.',
  'ctl.import_open': 'Importar uma lista de inscrições',
  'ctl.import_none':
      'Inicie um jogo para importar uma lista de inscrições para ele.',
  'ctl_import.pick': 'Escolher um ficheiro',
  'ctl_import.pick_again': 'Escolher outro ficheiro',
  'ctl_import.picked': 'Ficheiro: {name}',
  'ctl_import.no_file': 'Ainda nenhum ficheiro escolhido.',
  'ctl_import.no_picker': 'Este telemóvel não consegue abrir aqui um seletor de ficheiros. Importe a lista na consola do GM, num navegador.',
  'ctl_import.offline': 'O controlador não respondeu. Está a funcionar?',
  'ctl_import.failed': 'O controlador recusou a lista: {detail}',
  'ctl_import.rows_more': 'Mais {n} linhas não são mostradas.',
  'ctl_import.rows_more_one': 'Mais {n} linha não é mostrada.',
  'ctl_import.title': 'Importar uma lista de inscrições',
  'ctl_import.intro': 'Para um campo sem servidor do campo: uma lista de inscrições de outra plataforma (CSV ou JSON, no formato de importação do servidor do campo) passa a ser as pessoas esperadas deste jogo, e um marshal assinala cada pessoa à chegada. Só se leem display_name, external_ref, team_preference, federation_number e replicas; qualquer outra coluna (um email, um telefone) é apenas nomeada, nunca lida.',
  'ctl_import.source': 'Origem',
  'ctl_import.source_hint': 'O nome da outra plataforma (a-z, 0-9, ponto, hífen, sublinhado). A mesma origem e o mesmo external_ref atualizam o mesmo jogador.',
  'ctl_import.basis': 'O campo é responsável pela lista: tem base legal própria para guardar os dados destas pessoas.',
  'ctl_import.check': 'Verificar o ficheiro',
  'ctl_import.run': 'Importar',
  'ctl_import.order': 'Verifica-se primeiro: nada muda até se importar.',
  'ctl_import.checked': 'Verificado, ainda nada importado.',
  'ctl_import.imported': 'Importado.',
  'ctl_import.counts': '{rows} linhas: {created} novas, {updated} alteradas, {unchanged} iguais, {skipped} ignoradas, {refused} recusadas.',
  'ctl_import.counts_one': '{rows} linha: novas {created}, alteradas {updated}, iguais {unchanged}, ignoradas {skipped}, recusadas {refused}.',
  'ctl_import.ignored': 'Colunas não lidas: {names}',
  'ctl_import.more': 'e mais {n}',
  'ctl_import.missing': '{n} pessoas importadas que ainda não chegaram não estão neste ficheiro (ficam).',
  'ctl_import.missing_one': '{n} pessoa importada que ainda não chegou não está neste ficheiro (fica).',
  'ctl_import.row': 'Linha',
  'ctl_import.result': 'Resultado',
  'ctl_import.line': 'linha {n}',
  'ctl_import.done': 'Importado: {created} novos, {updated} alterados.',
  'ctl_import.results.created': 'novo',
  'ctl_import.results.updated': 'alterado',
  'ctl_import.results.unchanged': 'igual',
  'ctl_import.results.skipped': 'ignorado',
  'ctl_import.results.refused': 'recusado',
  'ctl_import.codes.empty': 'o ficheiro está vazio',
  'ctl_import.codes.display_name_column_missing': 'falta a coluna display_name',
  'ctl_import.codes.column_twice': 'uma coluna repetida',
  'ctl_import.codes.encoding_invalid': 'o ficheiro não é texto UTF-8',
  'ctl_import.codes.csv_invalid': 'CSV inválido',
  'ctl_import.codes.json_invalid': 'JSON inválido (uma lista de objetos)',
  'ctl_import.codes.too_large': 'o ficheiro tem mais de 1 MiB',
  'ctl_import.codes.too_many_rows': 'mais de 5 000 linhas',
  'ctl_import.codes.format_invalid': 'não é um ficheiro CSV ou JSON',
  'ctl_import.codes.source_invalid':
      'a origem não é válida (a-z, 0-9, ponto, hífen, sublinhado; não "site")',
  'ctl_import.codes.basis_not_confirmed':
      'confirme-se que o campo tem base própria para a lista',
  'ctl_import.codes.game_ended': 'o jogo terminou',
  'ctl_import.codes.row_length':
      'a linha não tem tantas células como o cabeçalho',
  'ctl_import.codes.row_not_object': 'não é um objeto',
  'ctl_import.codes.display_name_invalid':
      'falta o nome ou não tem 1 a 32 carateres numa só linha',
  'ctl_import.codes.external_ref_invalid':
      'external_ref com mais de 128 carateres',
  'ctl_import.codes.team_preference_invalid': 'não é uma equipa deste jogo',
  'ctl_import.codes.federation_number_invalid':
      'número com mais de 32 carateres',
  'ctl_import.codes.federation_number_required': 'este campo pede o número',
  'ctl_import.codes.replicas_invalid':
      'réplicas fora do formato tipo:classe[:marca e modelo]|…',
  'ctl_import.codes.replicas_not_asked':
      'este jogo não aceita réplicas declaradas',
  'ctl_import.codes.too_many_replicas': 'mais réplicas do que o campo permite',
  'ctl_import.codes.replica_type_invalid': 'tipo de réplica desconhecido',
  'ctl_import.codes.replica_class_invalid':
      'classe de réplica fora dos limites do campo',
  'ctl_import.codes.make_model_invalid':
      'marca e modelo com mais de 64 carateres',
  'ctl_import.codes.external_ref_twice': 'external_ref repetido no ficheiro',
  'ctl_import.codes.already_arrived': 'já chegou: não se altera',
  'ctl_import.codes.removed': 'removido: não se altera',
  'ctl_import.codes.no_external_ref':
      'sem external_ref: acrescenta-se de novo de cada vez',
  'ctl_import.codes.federation_number_dropped':
      'número não guardado: este campo não pede nenhum',
  'player.buzz_title': 'Atalaia: a acompanhar o jogo',
  'player.buzz_text': 'A vibrar nos eventos do jogo com a aplicação fechada',
  'player.saved': 'Campos guardados',
  'player.saved_forget': 'Esquecer este campo',
  // O aviso de privacidade do servidor do campo e mostrá-lo de novo, a criação de conta (LEG-*)
  // (CONS-*), a versão do aviso na criação de conta com login social, e a
  // ligação da cronografagem entre os campos de um hub alojado (SVX-2).
  'acct.oidc.notice_required': 'Para criar uma conta nova, marcar primeiro que se leu o aviso de privacidade (caixa abaixo dos botões dos fornecedores) e escolher o fornecedor de novo.',
  'acct.oidc.age_confirmation_required': 'Para criar uma conta é preciso ter 16 anos ou mais. Quem é mais novo faz o check-in no campo sem conta, com as regras do campo para os pais ou responsáveis. Se tens 16 anos ou mais, marca a caixa da idade (abaixo dos botões dos fornecedores) e escolhe o fornecedor de novo.',
  'site.err.age_confirmation_required': 'Para criar uma conta é preciso ter 16 anos ou mais. Quem é mais novo faz o check-in no campo sem conta, com as regras do campo para os pais ou responsáveis.',
  'site.err.notice_required':
      'Abre e lê o aviso de privacidade, depois marca que o leste.',
  'site.err.username_invalid': 'O nome de utilizador precisa de 3 a 64 letras, algarismos, pontos, hífenes ou sublinhados, e começa por uma letra ou um algarismo.',
  'site.err.username_reserved':
      'Esse nome de utilizador está reservado: escolhe outro.',
  'site.err.email_invalid': 'Esse endereço de email não é válido.',
  'site.err.username_or_email_taken':
      'Esse nome de utilizador ou endereço de email já está em uso.',
  'site.err.quota_exceeded':
      'Este campo atingiu o limite de contas. Fala com a organização do campo.',
  'site.signup_open': 'Criar uma conta',
  'site.signup_title': 'Criar uma conta em {host}',
  'site.signup_intro': 'Uma conta serve para te inscreveres em jogos e veres o teu histórico. Abre e lê primeiro o aviso de privacidade, depois confirma abaixo. Tens menos de 16 anos? Não precisas de conta: faz o check-in no campo.',
  'site.signup_email': 'Email (opcional)',
  'site.signup_create': 'Criar conta',
  'site.signup_no_notice': 'Este servidor ainda não publicou o aviso de privacidade, por isso ainda não se pode criar uma conta aqui. Pergunta à organização do campo.',
  'site.new_account_hint': 'É a tua primeira vez? Para criar uma conta, lê o aviso e marca as duas caixas.',
  'site.login_notice': 'Li o aviso de privacidade.',
  'site.login_notice_first': 'Abre primeiro o aviso de privacidade, acima.',
  'site.login_age': 'Tenho 16 anos ou mais. Quem é mais novo faz o check-in no campo sem conta, com as regras do campo para os pais ou responsáveis.',
  'privacy.title': 'Aviso de privacidade',
  'privacy.read': 'Ler o aviso de privacidade',
  'privacy.version': 'Versão {version}',
  'privacy.lang_fallback':
      'Este aviso não existe em {requested}: mostra-se em {shown}.',
  'privacy.none': 'O servidor ainda não publicou o texto do aviso de privacidade. Pergunta à organização do campo.',
  'privacy.intro_outdated': 'O aviso de privacidade mudou desde a versão mostrada pela última vez a esta conta (versão {old}, agora {version}). Lê o aviso e confirma que o viste. A conta continua a funcionar como está.',
  'privacy.intro_missing': 'Não há registo de que esta conta tenha visto o aviso de privacidade (versão {version}). Lê o aviso e confirma que o viste.',
  'privacy.read_and_confirm': 'Ler e confirmar',
  'privacy.accept': 'Li o aviso de privacidade.',
  'privacy.confirm': 'Confirmar',
  'privacy.tick_first': 'Marca primeiro que leste o aviso.',
  'privacy.done': 'Registado: o aviso foi visto.',
  'privacy.changed':
      'O aviso mudou entretanto. Lê a nova versão e confirma de novo.',
  'site.err.notice_version_changed': 'O aviso de privacidade mudou entretanto. Abre-o, lê a nova versão e tenta de novo.',
  'acct.oidc.notice_version_changed': 'O aviso de privacidade mudou entretanto. Abre-o, lê a nova versão e tenta de novo.',
  'site.err.privacy_notice_unpublished': 'Este servidor ainda não publicou o seu aviso de privacidade, por isso não cria contas novas. Quem já tem conta entra como sempre. Avisar quem gere o servidor.',
  'acct.oidc.privacy_notice_unpublished': 'Este servidor ainda não publicou o seu aviso de privacidade, por isso não cria contas novas. Quem já tem conta entra como sempre. Avisar quem gere o servidor.',
  'hub.title': 'Cronografagem entre campos',
  'hub.open': 'Partilha da cronografagem entre campos',
  'hub.intro': 'Se jogas em vários campos deste servidor, podes ligar as tuas contas para que cada campo veja as cronografagens que passaste noutro (só de leitura). Cada campo continua a precisar do teu consentimento.',
  'hub.not_hosted': 'Este servidor tem um só campo: não há nada para ligar.',
  'hub.linked': 'Conta ligada desde {when}.',
  'hub.unlinked':
      'Esta conta ainda não está ligada às tuas contas de outros campos.',
  'hub.sharing_on':
      'A partilhar: os outros campos veem as tuas cronografagens.',
  'hub.sharing_off': 'Ainda não está a partilhar: falta o teu consentimento neste campo, ou o campo tem a partilha desligada.',
  'hub.consent_hint': 'A partilha precisa do teu consentimento em cada campo e do interruptor do próprio campo.',
  'hub.make_title': 'Gerar um código',
  'hub.make_text': 'Gera um código e escreve-o na tua conta do outro campo.',
  'hub.make': 'Gerar código',
  'hub.code_note': 'Vale {minutes} minutos e só pode ser usado uma vez. Não volta a ser mostrado.',
  'hub.copy': 'Copiar',
  'hub.enter_title': 'Escrever o código de outro campo',
  'hub.enter_text':
      'Gera um código na tua conta do outro campo e escreve-o aqui.',
  'hub.enter_label': 'Código do outro campo',
  'hub.link': 'Ligar',
  'hub.code_needed': 'Escreve o código.',
  'hub.linked_ok': 'Contas ligadas.',
  'hub.unlink_title': 'Desligar',
  'hub.unlink_text':
      'Desligar tira as cronografagens deste campo da vista dos outros campos.',
  'hub.unlink': 'Desligar',
  'hub.unlink_confirm': 'Desligar as contas?',
  'hub.unlink_body':
      'Os outros campos deixam de ver as cronografagens deste campo.',
  'hub.unlink_yes': 'Desligar',
  'hub.unlinked_ok': 'Contas desligadas.',
  'hub.e.invalid_code': 'O código não é válido, já expirou ou já foi usado.',
  'hub.e.already_linked':
      'Esta conta já está ligada a outra pessoa. Desliga-a primeiro.',
  'hub.e.person_already_linked_here':
      'Essa pessoa já tem uma conta ligada neste campo.',
  'hub.e.not_linked': 'Esta conta não está ligada.',
  'hub.e.too_many_requests': 'Demasiadas tentativas: espera um pouco.',
  'hub.e.field_not_found': 'O servidor não encontrou o campo.',
  'hub.e.not_hosted': 'Este servidor tem um só campo.',
  'hub.consent_title': 'O teu consentimento neste campo',
  'hub.consent_text': 'Ligar as contas não partilha nada por si só: dá o teu consentimento neste campo (e no outro, na conta desse campo), ou retira-o.',
  'hub.consent_open': 'Dar ou retirar o teu consentimento',
  'mychrono.open': 'As minhas cronografagens e a partilha',
  'mychrono.title': 'As minhas cronografagens',
  'mychrono.intro': 'Os teus registos de cronografagem em cada campo onde a tua conta tem um ID de participante, tal como o marshal os assinou, e o teu consentimento, campo a campo, para os partilhar com outros campos. A app não guarda nada: pergunta ao site de cada vez.',
  'mychrono.sharing_title': 'Partilha com outros campos',
  'mychrono.sharing_text': 'É opcional e está desligada até a ligares. Se dois campos tiverem a partilha ligada e deres o consentimento em cada um dos dois, a organização do outro campo pode ver as tuas cronografagens assinadas (só de leitura), para conhecer o historial de uma réplica. Infrações, decisões e nomes nunca passam, e os IDs de campos diferentes nunca são cruzados: só a tua conta os liga. Cada campo é um consentimento à parte; podes retirá-lo em qualquer altura, e as cópias dos outros campos saem logo.',
  'mychrono.fields_title': 'Campos',
  'mychrono.none': 'A tua conta ainda não tem ID de participante em nenhum campo nem consentimento de partilha.',
  'mychrono.field_unknown': 'Outro campo',
  'mychrono.no_player_id': 'Não há cronografagens tuas aqui (nenhum ID de participante ligado a esta conta).',
  'mychrono.player_id': 'ID de participante {id}',
  'mychrono.readings_n': '{n} medições',
  'mychrono.readings_n_one': '{n} medição',
  'mychrono.replicas_n': '{n} réplicas',
  'mychrono.replicas_n_one': '{n} réplica',
  'mychrono.consent_switch':
      'Partilhar as minhas cronografagens deste campo com outros campos',
  'mychrono.consent_on': 'Consentimento dado. Só se partilha com campos onde também deste consentimento e a partilha está ligada.',
  'mychrono.consent_off': 'Sem consentimento: nada deste campo é partilhado.',
  'mychrono.give_title': 'Dar o consentimento em {field}?',
  'mychrono.give_body': 'Consinto que as cronografagens assinadas que este campo tem de mim possam ser vistas pela organização dos outros campos em que também consinta e com a partilha ligada, e as deles por este campo. Posso retirar este consentimento em qualquer altura.',
  'mychrono.give_yes': 'Consinto',
  'mychrono.withdraw_title': 'Retirar o consentimento em {field}?',
  'mychrono.withdraw_body': 'As cronografagens deste campo saem logo da vista dos outros campos, e os controladores deles apagam as cópias que tinham.',
  'mychrono.withdraw_yes': 'Retirar',
  'mychrono.given_ok': 'Consentimento registado.',
  'mychrono.withdrawn_ok': 'Consentimento retirado.',
  'mychrono.field_intro': 'Cada medição tal como o marshal a assinou. As réplicas e os limites são do campo: fala com a organização sobre o que vires aqui.',
  'mychrono.replicas': 'Réplicas',
  'mychrono.no_replicas': 'O campo não tem nenhuma réplica tua registada.',
  'mychrono.readings': 'Medições',
  'mychrono.no_readings': 'Não há medições tuas neste campo.',
  'mychrono.reading': '{j} J · {mps} m/s · BB de {g} g',
  'mychrono.type.checkin': 'Check-in',
  'mychrono.type.spotcheck': 'Verificação',
  'mychrono.type.retest': 'Nova medição',
  'mychrono.outcome.pass': 'Aprovada',
  'mychrono.outcome.fail': 'Recusada',
  'mychrono.outcome.warn': 'Aviso',
  'mychrono.outcome.unjudged': 'Sem classe para comparar',
  'mychrono.replica_unknown': 'Réplica sem registo',
  'mychrono.violations': 'Acima do limite',
  'mychrono.no_violations': 'Nenhuma.',
  'mychrono.violation.over_limit': 'Acima do limite: {j} J (limite {limit} J)',
  'mychrono.violation.over_tolerance':
      'Acima da tolerância: {j} J (limite {limit} J)',
  'mychrono.staff.none': 'A organização ainda não registou nada',
  'mychrono.staff.warning': 'Aviso',
  'mychrono.staff.pulled': 'Réplica retirada do jogo',
  'mychrono.staff.ban': 'Suspensão',
  'mychrono.ban_active': 'suspensão em vigor',
  'mychrono.ban_until': 'suspensão até {when}',
  'mychrono.refused': 'O site recusou {n} medições enviadas em teu nome (por exemplo, com uma assinatura que não conseguiu verificar). Não contam para nada.',
  'mychrono.refused_one': 'O site recusou {n} medição enviada em teu nome (por exemplo, com uma assinatura que não conseguiu verificar). Não conta para nada.',
  'mychrono.e.field_not_found': 'O site já não tem este campo.',
  'club.open': 'Clubes',
  'club.title': 'Clubes',
  'club.intro': 'Um clube é o perfil de uma equipa neste site: o nome, a cor, a descrição e os campos onde joga. Qualquer pessoa com conta pode criar um. Quem pertence a um clube só é mostrado aos membros desse clube.',
  'club.list_title': 'Os teus clubes',
  'club.none': 'Ainda não pertences a nenhum clube.',
  'club.invites_waiting': 'Tens {n} convites de clubes à espera.',
  'club.invites_waiting_one': 'Tens {n} convite de um clube à espera.',
  'club.invites_open': 'Ver',
  'club.new': 'Novo clube',
  'club.mine_title': 'Clubes e convites',
  'club.mine_intro': 'Os clubes a que pertences e os teus convites. Só entras num clube quando aceitas, e podes sair em qualquer altura.',
  'club.invites_title': 'Convites',
  'club.invites_none': 'Sem convites.',
  'club.invited_as': 'Convite com a função {role}',
  'club.accept': 'Aceitar',
  'club.decline': 'Recusar',
  'club.decline_confirm': 'Recusar o convite de {club}?',
  'club.declined_ok': 'Convite de {club} recusado.',
  'club.joined_ok': 'Entraste em {club}.',
  'club.memberships_title': 'Os clubes a que pertences',
  'club.memberships_none': 'Ainda não pertences a nenhum clube.',
  'club.member_since': 'desde {when}',
  'club.leave': 'Sair',
  'club.leave_confirm': 'Sair de {club}?',
  'club.leave_body': 'Para voltar, alguém da administração do clube tem de te convidar outra vez.',
  'club.left_ok': 'Saíste de {club}.',
  'club.role.admin': 'Admin',
  'club.role.member': 'Membro',
  'club.page_public': 'Página pública ligada',
  'club.page_private': 'Página pública desligada',
  'club.page_hidden': 'Página pública escondida pela administração do servidor',
  'club.hidden_note': 'A administração do servidor tirou do site a página pública deste clube. Os campos que guardaram a equipa dele continuam a tê-la.',
  'club.hidden_reason': 'A administração do servidor tirou do site a página pública deste clube: {reason}',
  'club.fields_title': 'Onde joga',
  'club.fields_none': 'Ainda nenhum campo guardou uma equipa deste clube.',
  'club.field_public': 'Campo com página pública',
  'club.field_private': 'Campo sem página pública',
  'club.members_title': 'Membros',
  'club.members_hint': 'Só os membros do clube veem esta lista.',
  'club.you': '{user} (tu)',
  'club.invited': 'convite ainda por aceitar',
  'club.make_admin': 'Passar a admin',
  'club.make_member': 'Passar a membro',
  'club.remove': 'Tirar do clube',
  'club.cancel_invite': 'Cancelar o convite',
  'club.remove_confirm': 'Tirar {user} do clube?',
  'club.removed_ok': '{user} já não está no clube.',
  'club.role_ok': '{user} tem agora a função {role}.',
  'club.invite_title': 'Convidar alguém',
  'club.invite_text': 'Escreve o nome de utilizador da conta dessa pessoa neste site. Entra no clube quando aceitar.',
  'club.invite_user': 'Nome de utilizador',
  'club.invite_role': 'Função',
  'club.invite': 'Convidar',
  'club.invite_needed': 'Escreve um nome de utilizador.',
  'club.invited_ok': 'Convite enviado a {user}.',
  'club.admin_title': 'O clube',
  'club.images_on_site': 'O logótipo e o emblema carregam-se nas páginas da organização no site (Clubes).',
  'club.edit': 'Alterar o clube',
  'club.delete': 'Apagar o clube',
  'club.delete_confirm': 'Apagar {club}?',
  'club.delete_body': 'A página, os membros e as equipas dele que os campos guardaram vão com ele. Não dá para desfazer.',
  'club.deleted_ok': '{club} apagado.',
  'club.saved_ok': 'Guardado.',
  'club.new_intro': 'Ficas na administração do clube. A página pública fica desligada até a ligares.',
  'club.name': 'Nome',
  'club.short_name': 'Nome curto',
  'club.short_name_hint': 'Até 32 caracteres: é assim que os controladores mostram a equipa do clube.',
  'club.slug': 'Endereço (slug)',
  'club.slug_hint': 'Letras minúsculas, algarismos e hífenes; a página pública é /c/ seguido dele. Não pode mudar depois.',
  'club.description': 'Descrição',
  'club.colour': 'Cor',
  'club.colour_hint': '#rrggbb, por exemplo #2e7d32 (opcional)',
  'club.public_page': 'Página pública',
  'club.public_page_hint': 'Mostra no site o nome, a cor, o emblema, o logótipo e a descrição do clube, nunca os membros.',
  'club.create': 'Criar o clube',
  'club.form_needed': 'Faltam o nome, o nome curto ou o endereço.',
  'club.e.club_not_found':
      'Este clube não existe, ou a página dele não é pública.',
  'club.e.club_admin_required': 'Só a administração do clube pode fazer isso.',
  'club.e.slug_invalid': 'Esse endereço não é válido: letras minúsculas, algarismos e hífenes, a começar e a acabar numa letra ou num algarismo.',
  'club.e.slug_taken': 'Outro clube já tem esse endereço.',
  'club.e.too_many_clubs': 'Já administras 10 clubes que criaste: é o limite.',
  'club.e.name_invalid': 'O nome não é válido (1 a 128 caracteres numa linha).',
  'club.e.short_name_invalid':
      'O nome curto não é válido (1 a 32 caracteres numa linha).',
  'club.e.description_invalid':
      'A descrição é longa demais ou tem caracteres que não aceita.',
  'club.e.colour_invalid': 'A cor tem de ser #rrggbb, por exemplo #2e7d32.',
  'club.e.role_invalid': 'Essa função não existe.',
  'club.e.user_not_found': 'Nenhuma conta tem esse nome de utilizador.',
  'club.e.last_admin': 'Um clube fica sempre com pelo menos um admin: passa primeiro outra pessoa a admin.',
  'club.e.member_not_found': 'Essa pessoa já não está no clube.',
  'club.e.invitation_not_found': 'Esse convite já não existe.',

  // As minhas réplicas, o arsenal (RFC do perfil, incremento 1)
  'arsenal.title': 'As minhas réplicas',
  'arsenal.intro': 'As réplicas guardadas só neste telemóvel. Tipo, classe e marca e modelo são o que se declara num campo. A alcunha, as notas, a fotografia, os pesos e os loadouts ficam neste telemóvel: nenhum campo nem servidor do site os vê.',
  'arsenal.none': 'Ainda não há réplicas.',
  'arsenal.full': 'Este telemóvel guarda até {max} réplicas: para juntar outra, é preciso remover uma.',
  'arsenal.loadouts_count': '{n} loadouts',
  'arsenal.loadouts_count_one': '{n} loadout',
  'arsenal.edit': 'Editar',
  'arsenal.details': 'Detalhes',
  'arsenal.declared_as': 'O que um campo recebe na declaração',
  'arsenal.nickname': 'Alcunha (opcional)',
  'arsenal.notes': 'Notas (opcional)',
  'arsenal.bb_weight': 'Peso habitual das BB',
  'arsenal.bb_none': 'Sem indicação',
  'arsenal.bb_value': '{g} g',
  'arsenal.weight': 'Peso da réplica, kg (opcional)',
  'arsenal.weight_value': '{kg} kg',
  'arsenal.carried_value': '{kg} kg transportados',
  'arsenal.bad_number': 'Um número de {min} a {max}.',
  'arsenal.delete': 'Remover das minhas réplicas',
  'arsenal.delete_title': 'Remover esta réplica?',
  'arsenal.delete_text': 'Sai deste telemóvel com a fotografia e os loadouts. O que foi declarado num campo fica lá.',
  'arsenal.delete_yes': 'Remover',
  'arsenal.photo_take': 'Tirar fotografia',
  'arsenal.photo_pick': 'Escolher da galeria',
  'arsenal.photo_remove': 'Remover a fotografia',
  'arsenal.photo_note': 'A fotografia fica no armazenamento privado da app, neste telemóvel, e não é enviada para lado nenhum.',
  'arsenal.photo_failed': 'Não foi possível usar esta fotografia.',
  'arsenal.photo_unavailable':
      'Este telemóvel não dá à app nem câmara nem galeria.',
  'arsenal.loadouts': 'Loadouts',
  'arsenal.loadout_add': 'Juntar um loadout',
  'arsenal.loadout_edit': 'Editar o loadout',
  'arsenal.loadout_name': 'Nome',
  'arsenal.loadout_context': 'Para',
  'arsenal.context_cqb': 'CQB',
  'arsenal.context_outdoor': 'Exterior',
  'arsenal.context_milsim': 'Milsim',
  'arsenal.context_other': 'Outro',
  'arsenal.loadout_mags': 'Carregadores (opcional)',
  'arsenal.loadout_extra': 'Equipamento levado com ela, kg (opcional)',
  'arsenal.loadout_none': 'Ainda não há loadouts.',
  'arsenal.loadout_full': 'No máximo {max} loadouts por réplica.',
  'arsenal.loadout_delete': 'Remover o loadout',
  'arsenal.mags_value': '{n} carregadores',
  'arsenal.mags_value_one': '{n} carregador',
  'arsenal.need_name': 'Falta o nome.',
  // --- Profile on the site server (RFC 0000 increment 9): one contiguous block ---
  'profile.open': 'O meu perfil de jogo',
  'profile.title': 'O meu perfil de jogo',
  'profile.intro': 'Opcional. Só as contas com sessão iniciada neste servidor do site veem o teu perfil. As páginas públicas e as classificações mostram o indicativo, nunca a fotografia.',
  'profile.cleared': 'A equipa do campo removeu o teu indicativo em {when}. Escolhe outro, se quiseres.',
  'profile.cs_title': 'Indicativo',
  'profile.cs_text': 'O nome que as outras pessoas veem. Não é o teu nome de utilizador, que continua a ser só para entrar. Sem indicativo, não há presença pública: nem kudos recebidos, nem classificações.',
  'profile.cs_label': 'Indicativo',
  'profile.cs_rules': '2 a 24 caracteres: letras e algarismos de qualquer alfabeto, espaço, - _ e . ; sem espaço no início ou no fim, nem dois espaços seguidos. Maiúsculas e minúsculas contam como o mesmo indicativo, e cada servidor só tem um de cada.',
  'profile.cs_current': 'O teu indicativo: {call_sign}',
  'profile.cs_none': 'Ainda não há indicativo.',
  'profile.cs_save': 'Guardar o indicativo',
  'profile.cs_saved': 'Indicativo guardado.',
  'profile.cs_remove': 'Remover o indicativo',
  'profile.cs_removed': 'Indicativo removido.',
  'profile.cs_remove_title': 'Remover o indicativo?',
  'profile.cs_remove_text':
      'Os kudos e as classificações deixam de te mostrar.',
  'profile.cs_remove_yes': 'Remover',
  'profile.photo_title': 'Fotografia',
  'profile.photo_text': 'Uma fotografia, opcional. Fica neste telemóvel até a enviares. Um rosto reconhecível é um dado pessoal: depois de enviada, a fotografia é mostrada às outras contas deste servidor do site que veem o teu indicativo (kudos, classificações), e a mais ninguém.',
  'profile.photo_none': 'Nenhuma fotografia enviada.',
  'profile.photo_camera': 'Tirar uma fotografia',
  'profile.photo_gallery': 'Escolher da galeria',
  'profile.photo_remove': 'Remover a fotografia',
  'profile.photo_remove_title': 'Remover a fotografia?',
  'profile.photo_remove_yes': 'Remover',
  'profile.photo_cutout': 'Recortar o fundo',
  'profile.photo_cutout_hint': 'Feito neste telemóvel; nada é enviado para isso. Se não encontrar nenhuma pessoa, a fotografia fica como está.',
  'profile.photo_confirm_title': 'Enviar esta fotografia?',
  'profile.photo_confirm_text': 'Um rosto reconhecível é um dado pessoal. A fotografia será mostrada às outras contas deste servidor do site que veem o teu indicativo, e podes removê-la quando quiseres.',
  'profile.photo_confirm_yes': 'Enviar',
  'profile.photo_saved': 'Fotografia enviada.',
  'profile.photo_removed': 'Fotografia removida.',
  'profile.photo_failed':
      'Não foi possível usar a fotografia. Tira ou escolhe outra.',
  'profile.e.photo_refused': 'O servidor do site recusou a fotografia: PNG, JPEG ou WebP, até 1 MiB, de 64 a 2048 pixels por lado, com um lado no máximo duas vezes o outro.',
  'profile.sw_title': 'Kudos e classificações',
  'profile.sw_kudos_receive': 'Receber kudos de quem jogou no mesmo jogo',
  'profile.sw_kudos_give': 'Dar kudos a quem jogou no mesmo jogo',
  'profile.sw_board': 'Aparecer nas classificações dos eventos',
  'profile.sw_board_needs':
      'As classificações mostram indicativos: escolhe um primeiro.',
  'profile.sw_saved': 'Guardado.',
  'profile.e.call_sign_taken':
      'Já há alguém com esse indicativo neste servidor do site. Escolhe outro.',
  'profile.e.bad_call_sign': 'O indicativo não serve: 2 a 24 caracteres, letras e algarismos, espaço, - _ e . ; sem espaço no início ou no fim, nem dois espaços seguidos.',
  'profile.e.call_sign_required':
      'As classificações mostram indicativos: escolhe um primeiro.',
  // --- end of the profile block ---
  'estimate.title': 'Estimativa de energia',
  'estimate.label': 'Só uma estimativa, não uma leitura de cronógrafo: num campo só conta o cronógrafo de um marshal.',
  'estimate.speed': 'Velocidade',
  'estimate.fps': 'fps',
  'estimate.mps': 'm/s',
  'estimate.fetch': 'Usar a última leitura de cronógrafo',
  'estimate.fetch_none': 'Nenhuma leitura de cronógrafo desta réplica nos sites com sessão iniciada neste telemóvel.',
  'estimate.from_field':
      'Medida por um marshal em {field} a {date}, com BB de {g} g: {mps} m/s.',
  'estimate.typed': 'Velocidade escrita aqui: não fica guardada.',
  'estimate.template': 'Limites para comparar',
  'estimate.row': '{name}: {g} g a {mps} m/s, cerca de {j} J',
  'estimate.usual': 'BB habitual',
  'estimate.limit': 'Limite para {class}: {j} J',
  'estimate.no_limit': 'Estes limites não têm a classe {class}.',
  'estimate.level_below': 'abaixo do limite',
  'estimate.level_near': 'perto do limite',
  'estimate.level_over': 'acima do limite',
  'estimate.need_speed': 'Uma estimativa precisa de uma velocidade: escrita aqui ou de uma leitura de cronógrafo.',
  'estimate.heavier': 'A velocidade fica a medida: com BB mais pesadas do que as da medição, o valor sai alto, do lado seguro.',
  'deploy.title': 'Em jogo',
  'deploy.card_hint': 'Registar os próprios tiros sofridos e regressos ao jogo durante o jogo. Fica só neste telemóvel.',
  'deploy.card_recording': 'Sessão em curso: {n} entradas',
  'deploy.card_recording_one': 'Sessão em curso: {n} entrada',
  'deploy.private': 'O que se toca aqui pertence só a quem joga: fica neste telemóvel, nunca é enviado ao controlador do campo e não conta em nenhum resultado nem classificação.',
  'deploy.waiting': 'A sessão começa sozinha quando o jogo estiver a decorrer.',
  'deploy.waiting_no_team':
      'Uma sessão precisa de um check-in como jogador no campo.',
  'deploy.manual_button': 'Em jogo, sem campo',
  'deploy.manual_intro': 'Para um jogo num campo sem caixas Atalaia: só se guarda o que for registado à mão, com a hora. Nada sai deste telemóvel.',
  'deploy.name': 'Nome do jogo (opcional)',
  'deploy.start': 'Começar a sessão',
  'deploy.end': 'Terminar a sessão',
  'deploy.end_title': 'Terminar a sessão?',
  'deploy.end_text': 'O jogo ainda decorre. Depois disto não se guarda mais nada. O que ficou guardado continua neste telemóvel.',
  'deploy.end_yes': 'Terminar',
  'deploy.ended': 'Sessão terminada',
  'deploy.open_session': 'Sessão em curso',
  'deploy.not_ended': 'não terminada',
  'deploy.kit': 'Réplica e loadout',
  'deploy.kit_none': 'Nenhuma escolhida',
  'deploy.kit_replica': 'Réplica',
  'deploy.kit_loadout': 'Loadout',
  'deploy.kit_no_loadout': 'Sem loadout',
  'deploy.kit_empty':
      'Juntar réplicas em As minhas réplicas para escolher aqui.',
  'deploy.self.hit': 'Tiro sofrido',
  'deploy.self.respawned': 'Regresso ao jogo',
  'deploy.self.healed': 'Cura recebida',
  'deploy.self.kill': 'Abate reclamado',
  'deploy.self.note': 'Nota',
  'deploy.undo': 'Desfazer o último',
  'deploy.note_title': 'Uma nota',
  'deploy.note_hint': 'Até {max} caracteres',
  'deploy.note_empty': 'Uma nota precisa de texto.',
  'deploy.timeline': 'Cronologia',
  'deploy.empty': 'Ainda nada.',
  'deploy.kind_recorded': 'Registado pelo jogo',
  'deploy.kind_self': 'Autodeclarado',
  'deploy.counts': '{recorded} registados pelo jogo, {self} autodeclarados',
  'deploy.game_time': 'jogo {time}',
  'deploy.screen_on': 'Manter o ecrã ligado',
  'deploy.background_android': 'Com o telemóvel bloqueado a aplicação continua a registar; uma notificação mostra-o.',
  'deploy.background_ios':
      'No iPhone a sessão só é registada enquanto a aplicação está no ecrã.',
  'deploy.team_line': 'Equipa {team}',
  'deploy.lives_line': 'Vidas restantes: {n}',
  'deploy.no_game': 'Ainda não há jogo na transmissão.',
  'deploy.elapsed': 'Tempo de sessão',
  'timer.title': 'Temporizador',
  'timer.idle': 'O temporizador começa com «Tiro sofrido».',
  'timer.bleed': 'Em sangramento: receber tratamento antes de o tempo acabar.',
  'timer.respawn': 'Seguir para um ponto de reentrada; a reentrada fica possível quando o tempo acabar.',
  'timer.over_bleed': 'Tempo esgotado: fora de jogo. Seguir as regras do jogo.',
  'timer.over_respawn': 'Tempo esgotado: a reentrada já é possível.',
  'timer.stopped_heal': 'Parado: o jogo registou a cura.',
  'timer.stopped_respawn': 'Parado: o jogo registou o regresso ao jogo.',
  'timer.self_heal': 'Parado: foi tocado «Cura recebida».',
  'timer.self_respawn': 'Parado: foi tocado «Regresso ao jogo».',
  'timer.from': '{time} · {source}',
  'timer.src_game': 'regra do próprio jogo',
  'timer.src_field': 'regra do campo',
  'timer.src_player': 'definição própria, não é regra do campo',
  'timer.then_respawn': 'Depois, o jogo tem uma espera de reentrada de {time}.',
  'timer.heal_hold':
      'O kit trata quando o botão é mantido premido durante {time}.',
  'timer.heal_wait': 'Espera de {time} entre dois tratamentos.',
  'timer.heals_left': 'Tratamentos restantes: {n}',
  'timer.heals_none': 'Sem tratamentos restantes: o kit recusa.',
  'timer.advice': 'Apenas um aviso: quem decide são as caixas, e nada daqui é enviado ao campo.',
  'timer.own': 'Tempo próprio',
  'timer.own_hint': 'Segundos, de 1 a 1800, usados quando nem o jogo nem o campo indicam um tempo de sangramento.',
  'timer.own_bad': 'Um número inteiro de 1 a 1800.',
  'timer.own_set': 'Tempo próprio: {time}',
  'player.session_title': 'Atalaia: a registar a sessão',
  'player.session_text': 'Guardada só neste telemóvel',
  'sessions.title': 'Os meus jogos',
  'sessions.intro': 'As sessões de jogo guardadas neste telemóvel: o que o jogo registou sobre quem joga e o que foi registado à mão. Nada daqui sai do telemóvel sem ser enviado, exportado ou partilhado por quem joga.',
  'sessions.none': 'Ainda não há sessões.',
  'sessions.manual_tag': 'à mão',
  'sessions.untitled': 'Jogo sem nome',
  'sessions.keep': 'Guardar as sessões',
  'sessions.keep_0': 'Até serem apagadas',
  'sessions.keep_30': '30 dias',
  'sessions.keep_90': '90 dias',
  'sessions.keep_365': '365 dias',
  'sessions.keep_hint': 'Uma sessão mais antiga é apagada deste telemóvel.',
  'sessions.delete': 'Apagar a sessão',
  'sessions.delete_title': 'Apagar esta sessão?',
  'sessions.delete_text': 'Sai deste telemóvel para sempre.',
  'sessions.delete_yes': 'Apagar',
  'aar.title': 'Balanço do jogo',
  'aar.field': 'Campo',
  'aar.mode': 'Modo',
  'aar.played': 'Tempo de jogo',
  'aar.result': 'Resultado das equipas',
  'aar.result_you': 'Equipa: {team}',
  'aar.no_result': 'O jogo não deu totais finais.',
  'aar.recorded': 'Registado pelo jogo',
  'aar.self': 'Autodeclarado',
  'aar.self_note': 'Registado só por quem joga: não faz parte do jogo, nunca é enviado ao controlador nem conta nos resultados do campo, e conta à parte do que o jogo registou. Só sai do telemóvel se quem joga o enviar para a própria conta.',
  'aar.respawns': 'Regressos ao jogo',
  'aar.heals': 'Curas recebidas',
  'aar.tags': 'Abates',
  'aar.money': 'Dinheiro',
  'aar.kit': 'Réplica: {name}',
  'aar.timeline_hint': 'O que o jogo registou e o que foi autodeclarado, no mesmo eixo de tempo.',
  'aar.history': 'Ver este jogo no histórico da conta',
  'share.section': 'Partilhar e exportar',
  'share.privacy': 'O cartão e os ficheiros são feitos neste telemóvel e só vão para onde forem enviados com a folha de partilha. O jogo não guarda nenhuma cópia.',
  'share.card': 'Cartão para partilhar',
  'share.gpx': 'Exportar GPX',
  'share.csv': 'Exportar CSV',
  'share.no_track': 'Não foi gravado nenhum trajeto neste jogo: o ficheiro GPX leva os dados do jogo e nenhum percurso.',
  'share.card_title': 'Cartão para partilhar',
  'share.preview_hint': 'Esta é a imagem que será partilhada. Não mostra nada sobre outras pessoas.',
  'share.size': 'Tamanho',
  'share.size_portrait': 'Vertical, 1080 × 1350',
  'share.size_story': 'Ecrã inteiro, 1080 × 1920',
  'share.include_self': 'Incluir os registos autodeclarados',
  'share.include_self_hint': 'Aparecem à parte e marcados como autodeclarados: notas de quem joga, nunca o resultado do jogo.',
  'share.include_track': 'Incluir o meu trajeto',
  'share.include_track_hint': 'Desenha o percurso feito sobre a planta do campo guardada com o jogo, quando existe (senão, sozinho), sem mapa. Só sai do telemóvel se o cartão for partilhado.',
  'share.send': 'Partilhar',
  'share.failed': 'Não foi possível abrir a folha de partilha.',
  'share.unavailable':
      'Este telemóvel ainda não permite partilhar a partir da app.',
  'share.footer': 'Feito com o Atalaia',
  'share.self_tag': 'Autodeclarado: registado por quem joga, não é resultado',
  // The player's own track on the phone (increment 5; PRF-15, TRC-*)
  'track.switch': 'Gravar o meu trajeto neste telemóvel',
  'track.hint': 'Desligado, a menos que seja ligado, jogo a jogo. Os pontos ficam neste telemóvel: nada é enviado ao controlador, ao campo nem a outros jogadores.',
  'track.needs_session':
      'Disponível quando a sessão do jogo estiver a decorrer.',
  'track.status': 'A gravar: {n} pontos guardados neste telemóvel.',
  'track.android_note': 'Uma notificação mantém-se enquanto grava, para que o telemóvel bloqueado continue a gravar.',
  'track.ios_note': 'Com isto ligado, o iPhone continua a gravar com o ecrã bloqueado ou outra aplicação à frente, e mostra o indicador azul de localização.',
  'track.why_title': 'Gravar o trajeto?',
  'track.why_text': 'O telemóvel vai guardar os pontos GPS que ele próprio obtém (hora, lugar, precisão, altitude; no interior, a baliza que ouve mais forte) na sessão deste jogo, só até a sessão terminar e só dentro dos limites do campo, quando o campo os tem. Nada é enviado: o trajeto só sai do telemóvel quando for exportado ou carregado com o botão próprio. Pode ser desligado e apagado da sessão a qualquer momento.',
  'track.why_ios': 'O iPhone vai pedir para continuar a usar a localização em segundo plano e mostra um indicador azul enquanto grava.',
  'track.why_yes': 'Começar a gravar',
  'track.no_location': 'Este telemóvel não tem localização, por isso não é possível gravar o trajeto.',
  'track.no_session': 'Não há nenhuma sessão a decorrer para gravar.',
  'track.beacons_why': 'No interior o GPS não é fiável. Este campo tem balizas Bluetooth: com elas, o trajeto regista também qual é a mais forte e, com isso, a divisão. O telemóvel ouve só as balizas do campo, só enquanto o trajeto é gravado, e nada é enviado. O Android pede para isso as autorizações de Bluetooth e de localização.',
  'track.beacons_why_ios': 'No interior o GPS não é fiável. Este campo tem balizas Bluetooth: com elas, o trajeto regista também qual é a mais forte e, com isso, a divisão. O telemóvel ouve só as balizas do campo, só enquanto o trajeto é gravado, e nada é enviado. O iPhone pede para isso a autorização de localização (o Bluetooth é usado pelas balizas, não é pedido).',
  'player.track_title': 'Atalaia: a gravar o trajeto',
  'player.track_text': 'Guardado só neste telemóvel',
  'aar.track_title': 'O trajeto',
  'aar.track_none': 'Nada foi guardado: nenhum ponto dentro dos limites do campo foi gravado. O caminho de ida e de volta ao campo nunca é gravado.',
  'aar.track_summary': '{n} pontos, cerca de {dist}.',
  'aar.track_indoors': '{n} deles no interior, por baliza.',
  'aar.track_only': 'Este jogo não guarda a planta do campo: o desenho mostra só o trajeto, com o norte para cima.',
  'aar.track_on_plan': 'O trajeto está desenhado sobre a planta do campo guardada com este jogo: zonas, marcas e limite como este telemóvel os mostrou, piso a piso, com o norte para cima.',
  'aar.track_delete': 'Apagar o trajeto',
  'aar.track_delete_text': 'Os pontos gravados são removidos da sessão deste jogo, neste telemóvel. O resto da sessão fica. Não é possível desfazer.',
  'aar.track_delete_yes': 'Apagar',
  'aar.track_room': 'Em {room}',
  'aar.track_beacon': 'Baliza {id}',
  'upload.title': 'A minha conta',
  'upload.intro': 'Guardar este jogo na conta, no servidor do site. Só seguem o resumo, os registos feitos à mão e os eventos que o telemóvel viu; o registo do campo nunca é substituído por eles.',
  'upload.button': 'Enviar para a minha conta',
  'upload.waiting': 'À espera de envio. Segue quando o servidor do site responder e é tentado de novo sozinho.',
  'upload.need_login':
      'À espera de que a sessão na conta volte a ser iniciada.',
  'upload.retry': 'Tentar agora',
  'upload.done': 'Na conta desde {when}.',
  'upload.matched': 'Ligado ao registo do campo para este jogo.',
  'upload.not_matched':
      'O registo do campo para este jogo ainda não está no servidor do site.',
  'upload.expires':
      'Fica até ser apagado e, no máximo, até {when} (a retenção do campo).',
  'upload.failed': 'Não enviado: {reason}',
  'upload.e.session_too_old':
      'o campo guarda os jogos por menos tempo do que este já tem.',
  'upload.e.too_many_sessions':
      'a conta já tem o máximo de jogos que pode guardar.',
  'upload.e.body_too_large': 'é demasiado grande.',
  'upload.e.other': 'o servidor do site recusou ({code}).',
  'upload.remove': 'Retirar da minha conta',
  'upload.remove_title': 'Retirar da conta?',
  'upload.remove_text': 'Apaga este jogo da conta, com o trajeto se tiver sido enviado. A cópia neste telemóvel fica.',
  'upload.remove_yes': 'Retirar',
  'upload.remove_failed': 'O servidor do site não respondeu. Nada foi retirado; tentar de novo com ligação.',
  'upload.need_account':
      'É preciso iniciar sessão numa conta de um servidor do site (Conta).',
  'upload.track_button': 'Enviar o meu trajeto',
  'upload.track_hint': 'O trajeto é a parte mais pessoal. Só segue com este botão: só a própria pessoa o vê no servidor do site, as páginas da equipa do campo nunca o mostram, e fica até ser apagado ou até acabar a retenção do campo.',
  'upload.track_after': 'Enviar primeiro o jogo; o trajeto é juntado a ele.',
  'upload.track_done': 'Trajeto na conta desde {when}.',
  'upload.track_waiting': 'O trajeto está à espera de envio.',
  'upload.track_confirm_title': 'Enviar o meu trajeto?',
  'upload.track_confirm_text': 'O percurso feito neste jogo (não o caminho de ida e volta ao campo) fica guardado na conta. Só a própria pessoa o vê. Pode ser retirado a qualquer momento.',
  'upload.track_confirm_yes': 'Enviar o trajeto',
  'upload.track_remove': 'Retirar o trajeto enviado',
  'sessions.auto_upload': 'Enviar os jogos automaticamente',
  'sessions.auto_upload_hint': 'Desligado por omissão. Ligado, o resumo e os registos de cada jogo terminado seguem sozinhos para a conta; o trajeto nunca: tem botão próprio.',
  'sessions.upload_waiting': 'À espera de envio',
  'sessions.uploaded': 'Na minha conta',
  'stats.open': 'As minhas estatísticas',
  'stats.title': 'As minhas estatísticas',
  'stats.intro': 'Contadas por este servidor do campo a partir dos eventos registados de jogos terminados, para os identificadores de jogador que a conta tem em cada campo.',
  'stats.self_note': 'Só conta o que o jogo registou. O que for anotado numa sessão de jogo neste telemóvel nunca é contado, nem aqui nem nas conquistas.',
  'stats.none': 'Ainda nenhum jogo contado. Um jogo conta depois de terminar e de o campo o ter sincronizado com este servidor.',
  'stats.games_played': 'Jogos disputados',
  'stats.wins': 'Vitórias',
  'stats.losses': 'Derrotas',
  'stats.draws': 'Empates',
  'stats.time_played_ms': 'Tempo de jogo',
  'stats.respawns': 'Regressos ao jogo',
  'stats.heals_received': 'Curas recebidas',
  'stats.tags_lost': 'Etiquetas perdidas',
  'stats.tags_recovered': 'Etiquetas recuperadas',
  'stats.vip_extractions': 'Extrações de VIP',
  'stats.money_collected': 'Dinheiro recolhido',
  'stats.money_deposited': 'Dinheiro depositado',
  'stats.chrono_passes': 'Passagens no cronógrafo',
  'stats.dur_min': '{m} min',
  'stats.dur_h_min': '{h} h {m} min',
  'stats.span': 'Primeiro jogo contado: {first}; último: {last}.',
  'stats.reset_at': 'Contadores repostos em {when}.',
  'stats.kept': 'Os contadores não guardam nenhum jogo nem evento, por isso ficam até serem repostos ou até a conta ser apagada, mais tempo do que os 90 dias do histórico de jogos. Os jogos terminados antes de uma reposição não voltam a ser contados.',
  'stats.reset': 'Repor as estatísticas',
  'stats.reset_title': 'Repor as estatísticas?',
  'stats.reset_text':
      'Os contadores voltam a zero. As conquistas já obtidas ficam.',
  'stats.reset_yes': 'Repor',
  'stats.reset_done': 'Estatísticas repostas.',
  'ach.open': 'As minhas conquistas',
  'ach.title': 'As minhas conquistas',
  'ach.intro': 'Obtidas a partir das estatísticas acima, por regras escritas às claras. As outras contas com sessão iniciada neste servidor veem as que não forem ocultadas, e só enquanto houver um indicativo.',
  'ach.count': '{earned} de {total} obtidas',
  'ach.earned_on': 'Obtida em {when}',
  'ach.locked': 'Ainda não obtida',
  'ach.progress': '{have} de {need}',
  'ach.hide': 'Ocultar no perfil',
  'ach.saved': 'Guardado.',
  'ach.tier.bronze': 'Bronze',
  'ach.tier.silver': 'Prata',
  'ach.tier.gold': 'Ouro',
};
