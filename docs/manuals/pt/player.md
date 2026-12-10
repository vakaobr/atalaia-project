<!--
SPDX-FileCopyrightText: 2026 The Atalaia contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Manual de quem joga

Para quem joga num campo com a Atalaia. Instalas a app, fazes o check-in no campo, levas as réplicas aos marshals e jogas. Em inglês: [Player manual](../en/player.md).

> **Ainda não está pronta para o campo.** A Atalaia está em pré-alfa. Nenhum telemóvel nem nenhuma caixa a sério foi usado num campo até hoje. Cada passo abaixo corresponde ao que o software mostra hoje. Os passos que dependem de hardware dizem **Ainda não testado num campo**. As palavras em *itálico* estão no [glossário](https://atalaia-project.link/glossario/).

![O primeiro ecrã da app num telemóvel: «O que vais fazer neste telemóvel?» com os cartões Dispositivo de jogo, Participante, Marshal e Organização](../../../site/img/screens/app-roles-pt.png)

## O que precisas

- Um telemóvel Android com Android 8.0 ou mais recente, ou um iPhone com iOS 15 ou mais recente.
- A rede Wi-Fi do campo. O jogo não precisa de internet. Tudo corre no campo.
- Autorização para a câmara (para ler códigos QR) e, se quiseres partilhar a tua posição, para a localização.
- Um telemóvel que vibre. A app de quem joga nunca faz som.

## 1. Instala a app

A app **ainda não está no Google Play nem na App Store**. A partir da v0.9.0, cada [versão no GitHub](https://github.com/vakaobr/atalaia-project/releases) traz a app Android: `atalaia-app-<versão>.apk`, com o `atalaia-app-<versão>.apk.sha256` (a soma SHA-256) ao lado. A primeira é a [v0.9.0](https://github.com/vakaobr/atalaia-project/releases/tag/v0.9.0) (6 de novembro de 2026): `atalaia-app-0.9.0.apk`. A mais recente é a [v0.12.0](https://github.com/vakaobr/atalaia-project/releases/tag/v0.12.0) (12 de novembro de 2026): `atalaia-app-0.12.0.apk`, que se instala por cima da v0.9.0 ou seguinte e mantém os teus dados. A organização também te pode dar o ficheiro, ou podes fazê-lo tu com o [guia da app](../../../app/README.md#install-it-on-an-android-phone-from-windows) (em inglês; uma compilação tua é assinada com a chave de depuração: vê o aviso abaixo).

### Android

1. Descarrega o `atalaia-app-<versão>.apk` da página da versão, no telemóvel ou num computador, e põe-no no telemóvel (cabo USB, cartão de memória ou uma pasta partilhada). Tem cerca de 80 MB.
2. Abre-o no gestor de ficheiros do telemóvel.
3. Se o Android perguntar, permite **Instalar apps desconhecidas** a esse gestor de ficheiros.
4. Toca em **Instalar** e abre a **Atalaia**.
5. Aceita as autorizações que a app pedir quando as usares: câmara, localização e notificações.

**Atualizações.** A partir da v0.9.0, os APK das versões são todos assinados com a única chave Android do projeto: descarrega o APK da versão nova e instala-o por cima do antigo. O Android mantém as tuas definições, os teus bilhetes e os campos em que confias. A impressão digital SHA-256 do certificado é `9C:35:0D:17:37:D6:C5:35:CD:3E:D1:04:28:8E:65:AD:7D:B4:FA:CE:8E:4E:6F:27:75:3B:7B:7C:38:40:A1:99` (também nas [chaves do projeto](../../community/keys.md#the-android-app), em inglês); o Android recusa um APK que diga ser a Atalaia mas esteja assinado com outra chave.

**Só uma vez: uma app instalada de um ficheiro antigo.** Antes da v0.9.0, a app era distribuída como `atalaia-debug.apk`, assinada com a chave do computador que a compilou. O Android não instala o APK da versão por cima dela (*App não instalada*, ou *em conflito com um pacote existente*). Desinstala a Atalaia uma vez e instala depois o APK da versão; a partir daí, as atualizações instalam-se por cima. Desinstalar apaga o que a app guarda: a língua e as definições, o bilhete de check-in e os campos em que confiavas. Depois de instalares de novo, escolhe a língua, lê o cartaz do campo, confia no campo e faz o check-in outra vez (ou pede um bilhete novo ao marshal). **Se este telemóvel for o telemóvel controlador de um campo ou um dispositivo de jogo, lê primeiro o aviso no [Manual do telemóvel controlador](phone-controller.md#10-updates) ou no [Guia do telemóvel como dispositivo de jogo](phone-prop.md#2-set-up-the-phone)**: esses perdem mais.

### iPhone

A app para iPhone tem só as funções **Participante**, **Marshal** e **Organização**. Difere do Android nestes pontos:

- É feita num Mac e instalada com um cabo. Vê [o guia do iPhone](../../../app/docs/ios-on-a-mac.md) (em inglês). Com um Apple ID gratuito, a instalação deixa de funcionar ao fim de **7 dias** e tem de ser repetida (as tuas definições ficam).
- **Não há NFC.** Num iPhone não podes usar nem gravar etiquetas NFC.
- A tua posição só é partilhada enquanto a Atalaia está aberta no ecrã.
- Quando te ligas ao Wi-Fi do campo, o iOS diz «sem internet». Fica ligado. Responde **Permitir** quando o iOS perguntar pela rede local.

Ainda não testado num campo: a leitura de códigos QR, as ligações `atalaia://` e a partilha da posição num iPhone.

## 2. Escolhe a língua

A app arranca em **português**, qualquer que seja a língua do telemóvel.

1. No primeiro ecrã, toca na **roda dentada** no canto superior direito. Abre as **Definições**.
2. Em **Língua**, toca em **Português** (ou **English**, **Deutsch**, **中文（台灣）**).
3. Em **Aspeto**, podes escolher **Do sistema**, **Escuro** ou **Claro (sol)**. O claro lê-se melhor ao sol.
4. Volta com o botão de voltar do telemóvel.

As caixas do campo mostram a língua que a organização escolheu para o jogo, não a da tua app.

## 3. Faz o check-in no campo

A organização afixa um **cartaz de check-in** com um código QR. Não leva nenhum segredo.

1. Liga-te à rede Wi-Fi do campo. O nome está no cartaz. O telemóvel pode dizer que não há internet. Não faz mal.
2. Abre a Atalaia. Toca em **Participante**.
3. Toca em **Check-in no campo**.
4. Toca em **Ler o cartaz** e aponta a câmara ao código QR do cartaz. Sem câmara, cola o texto do cartaz (começa por `atalaia:checkin:`) em **Ou cola o texto do cartaz** e toca em **Usar este texto**.
5. A app liga-se ao controlador do campo. Demora uns segundos.
6. Lê **Os teus dados em** *(nome do campo)*. Toca em **Li e quero continuar**.
7. Preenche o formulário. No topo mostra o nome do campo e o **Certificado do campo**, com um código curto. É normal.
   - **Jogo**: escolhe um, se o campo tiver mais do que um aberto.
   - **Nome ou alcunha**: até 32 caracteres. Só a organização e os marshals o veem. Quem joga contigo não.
   - **Número de federado**: só se o campo o pedir. A organização confere o cartão à entrada. A app não o verifica.
   - **Filiação numa APD**: se o campo a pedir, escolhe a tua APD (ou **Não consta da lista**), escreve o número de associado e a data de validade (AAAA-MM-DD). A app não os verifica. **Porque se verifica o cartão:** o campo tem de conferir o teu cartão de associado físico à entrada com o que escreveste aqui (uma obrigação legal nos campos em Portugal, o interesse legítimo do campo nos outros), por isso o check-in fica à espera até um marshal comparar os dois e marcar *cartão visto*; o número é então apagado do controlador do campo e ficam só a APD, a validade, o resultado e quem verificou. Se a filiação não for válida para o jogo, o marshal decide. Num campo que a exija para a inscrição, a inscrição é recusada sem filiação válida.
     Num campo fora de Portugal diz **Filiação numa associação**: escolhe a tua associação (clube, federação ou seguradora) em vez de uma APD; a lista é a do país do campo e **Não consta da lista** está sempre lá.
   - **Equipa preferida**: **Qualquer uma**, ou uma equipa. A organização decide a equipa final.
   - **Inscrição online**: só se te inscreveste no site do campo. Vê a [secção 8](#8-a-tua-conta-no-site-do-campo).
   - **Réplicas que trazes**: marca as réplicas que guardaste antes. Também o podes fazer depois ([secção 4](#4-declara-as-tuas-réplicas)).
   - **Partilhar a minha posição com o jogo durante este jogo**: uma caixa separada, desmarcada. Marca-a só se quiseres: a tua equipa ou squad (conforme o jogo permitir), os marshals e a organização veem a tua posição, e o GM remoto só se o campo o ativar. Se a deixares desmarcada nada mais muda, e podes deixar de partilhar a qualquer momento durante o jogo.
8. Toca em **Fazer o check-in**.

Agora vês o **O meu check-in**. Mostra:

- o estado: **À espera de confirmação na mesa da organização.** ou **Check-in feito.** Alguns campos confirmam cada check-in à mão. Vai à mesa se ficar em «à espera»;
- a tua função (**Jogador/a**, **Líder de squad**, **VIP**, **Espectador/a**), a tua equipa (e squad) e o teu identificador;
- as tuas réplicas e o estado de cada uma na cronografagem.

Mais tarde, toca em **Participante** e depois em **Continuar:** *(nome do jogo)* para voltares a esta página.

Se a app disser que algo está mal:

| A app diz | O que fazer |
| --- | --- |
| *O controlador do campo não responde. Estás ligado à rede Wi-Fi do campo?* | Liga-te ao Wi-Fi que está no cartaz. Mantém o Wi-Fi ligado. Tenta outra vez. |
| *O controlador que responde não é o do cartaz …* | **Pára.** Não continues. Avisa a organização. Alguém pode estar a fazer-se passar pelo campo. |
| *Este campo já foi confiado com outro certificado …* | Só se a organização confirmar que mudou de equipamento: toca em **Esquecer este campo** e lê o cartaz outra vez. |
| *Não há nenhum jogo aberto para check-in neste campo.* | A organização ainda não criou um jogo, ou o check-in está fechado. Pergunta-lhe. |
| *Este check-in já não é válido: faz o check-in outra vez.* | Faz o check-in outra vez em **Participante › Check-in no campo**. |

Não precisas de telemóvel para jogar. Faz o check-in na mesa da organização. A organização pode fazer-te o check-in à mão e dar-te um identificador.

## 4. Declara as tuas réplicas

Um *cronógrafo* mede a velocidade a que a tua réplica dispara. Cada campo tem um limite por classe de réplica. **Declara** as réplicas que vais usar neste jogo, para os marshals as poderem cronografar.

1. Em **O meu check-in**, toca em **Escolher as réplicas**.
2. Marca cada réplica que vais usar. Podes escolher até ao número que o ecrã indica.
3. Se a tua réplica não está na lista, toca em **Juntar uma réplica**. Escolhe o **Tipo** (AEG, GBB, HPA, Ferrolho, DMR, Sniper, Pistola ou Caçadeira), a **Classe** e, se quiseres, a **Marca e modelo (opcional)**. Toca em **Guardar**. A app lembra-se dela para os jogos seguintes.
4. Toca em **Guardar**. Vês **Guardado: a organização e os marshals já as veem.**
5. Leva as réplicas ao posto de cronografagem dos marshals.

O símbolo junto de cada réplica mostra em que ponto está:

| Símbolo | Significado |
| --- | --- |
| **por cronografar** | Nenhum marshal a mediu ainda. |
| **aprovada** | Passou. Conforme o campo, vale para o dia todo ou só para este jogo. |
| **recusada** | Está acima do limite. Não a podes usar. Pergunta a um marshal o que fazer. |
| **recusada hoje** | Foi recusada mais cedo, hoje. |
| **retirada** | Foi tirada da lista. |

Uma réplica já cronografada fica declarada. Fala com um marshal se precisares de a mudar.

### Põe uma etiqueta na tua réplica

Depois de guardares uma réplica para um jogo, aparecem dois botões por baixo dela:

- **Mostrar etiqueta**: um código QR grande, com um código por baixo (**ATL-** e oito caracteres). O ecrã fica ligado e com brilho.
- **Partilhar / imprimir etiqueta**: uma imagem para um autocolante de 30 × 30 mm. Abre a partilha do telemóvel, onde podes escolher um serviço de impressão ou guardar a imagem. **Partilhar / imprimir todas as etiquetas**, no fim da lista, faz folhas A4 com várias etiquetas.

Cola a etiqueta na réplica. Um marshal lê-a na lista do cronógrafo e encontra logo a tua réplica. A etiqueta leva só esse código, nada sobre ti. Antes de guardares uma réplica para um jogo, a lista diz que a etiqueta aparece depois de a declarares. Depois de um marshal registar a réplica, a etiqueta é a mesma nos jogos seguintes nesse campo.

Os limites por classe da app vêm da pesquisa do projeto. **Não estão verificados** e não são a lei. A organização do campo e os marshals é que decidem, e qualquer penalização é sempre decidida por uma pessoa. Vê *[cronografagem e joules](https://atalaia-project.link/glossario/#glossario-cronografagem)*.

### As minhas réplicas: o teu arsenal neste telemóvel

**Participante › As minhas réplicas** mostra as réplicas que a app guarda para o check-in. Toca numa para abrir a página dela. Também podes juntar uma réplica aqui (**Juntar uma réplica**), até 50.

- **Editar** (o lápis): uma **Alcunha**, **Notas**, o **Peso habitual das BB** e o **Peso da réplica** em kg.
- **Tirar fotografia** ou **Escolher da galeria**. No Android abre a app da câmara do telemóvel (a app pede primeiro a permissão da câmara) ou o seletor de ficheiros do sistema (sem permissão de armazenamento). A app guarda uma cópia mais pequena, sem os detalhes escondidos da imagem (como o sítio onde foi tirada), no armazenamento privado da app neste telemóvel. **Remover a fotografia** apaga-a.
- **Loadouts**: **Juntar um loadout** para cada maneira de usar a réplica, até 8: um **Nome**, **Para** quê (CQB, Exterior, Milsim ou Outro), o peso das BB, os **Carregadores** e o **Equipamento levado com ela** em kg. Toca num loadout para o mudar; o caixote remove-o.
- **Estimativa de energia**: escreve uma **Velocidade** (fps ou m/s), ou toca em **Usar a última leitura de cronógrafo** se tiveres sessão iniciada no site de um campo (secção 8) e um marshal tiver cronografado lá esta réplica. Escolhe os **Limites para comparar**. A app mostra, para as BB habituais e para cada loadout, a energia a essa velocidade, e se fica abaixo, perto ou acima do limite da classe da réplica. **É só uma estimativa, não uma leitura de cronógrafo: num campo só conta o cronógrafo de um marshal.** A velocidade fica a medida, por isso com BB mais pesadas do que as da medição o valor sai alto. A velocidade escrita não fica guardada.
- **Remover das minhas réplicas** (o caixote em cima) tira a réplica, a fotografia e os loadouts deste telemóvel. O que declaraste num campo fica lá.

A alcunha, as notas, a fotografia, os pesos e os loadouts ficam neste telemóvel. Quando declaras uma réplica ou te inscreves num jogo, o campo recebe só o tipo, a classe e a marca e modelo, como antes.

## 5. Joga

A app **acompanha** o jogo. Capturas as caixas **na caixa**, não no telemóvel.

1. Em **O meu check-in**, toca em **Seguir o jogo**. (Sem check-in: **Participante** e depois **Ler o código QR do marcador**, ou escreve o **Endereço do controlador** e o **Código de acesso** em **Ou escreve** e toca em **Ligar**. A organização dá-te um código só de leitura. Um código do marcador que indica o certificado do campo (campo com telemóvel como controlador) fica guardado: da próxima vez aparece em **Campos guardados** e um toque liga. **Esquecer este campo** retira-o, e sai sozinho se o certificado do campo mudar.)
2. Vês:
   - o nome do jogo, o estado (**pronto**, **a decorrer**, **em pausa**, **terminado**) e o tempo. Com limite de tempo mostra o que falta, **para o fim**;
   - **Tu:** a tua função e equipa, por exemplo *Jogador/a, azul › squad 2*;
   - mensagens da organização (**Organização:** …). São as últimas três;
   - **Pontuação**: um cartão por equipa. A tua equipa tem uma margem grossa. Toca no cartão de uma equipa para destacar a tua, se ainda não tens equipa;
   - **Objetivos**: cada caixa e quem a tem (**Da equipa** *(equipa)* ou **De ninguém**);
   - **Vidas**, quando o modo conta vidas, e as equipas eliminadas;
   - **O que aconteceu**: os últimos 30 acontecimentos, por palavras. Caixas e módulos a ligar, a desligar ou a confirmar a configuração, leituras de etiquetas, acertos em alvos e avisos de bateria não aparecem: não dizem nada sobre o jogo.
3. Se vires **Sem ligação. A voltar a ligar…**, estás fora do alcance do Wi-Fi. O jogo continua mesmo que não estejas a ver. A app volta a ligar-se sozinha.

![A vista de quem joga: o nome do jogo e o tempo para o fim, dois cartões de equipa com pontos, as caixas e quem as tem, e o que aconteceu](../../../site/img/screens/app-player-pt.png)

Os pontos de uma caixa podem chegar até cerca de 15 segundos depois de aparecerem no ecrã da caixa.

A app mostra **quantas posições podes ver**, mas não desenha um mapa.

### Capturar uma caixa

Uma caixa tem botões grandes coloridos, um por equipa, um ecrã e um anel de luzes. No *Domínio*:

1. Aproxima-te de uma caixa que mostre **ZONA · LIVRE** ou a cor de outra equipa.
2. **Mantém premido o botão da tua equipa.** O ecrã mostra uma barra a encher. Por omissão manténs premido 3 segundos. A organização pode mudar isto. Se largares, a barra esvazia.
3. Quando a barra estiver cheia, a caixa mostra **ZONA OCUPADA** com o nome da tua equipa e o anel fica com a tua cor.
4. Enquanto a tua equipa a tiver, os teus pontos sobem. Outra equipa pode tirá-la da mesma maneira.

![Uma Field Box a jogar Domínio: uma zona livre, a vermelha toma-a, depois a azul toma-a por sua vez, e a pontuação final](../../../site/img/modes/domination-pt.gif)

### A Bomba

Na *Bomba / Rush* há atacantes e defensores. A organização diz que equipa é qual.

1. Os atacantes **mantêm premido o botão** na caixa da bomba durante 5 segundos, por omissão. A bomba fica **ARMADA** e começa uma contagem (5:00 por omissão).
2. Os defensores têm de **manter premido o botão durante 10 segundos**, por omissão, antes de a contagem acabar. A caixa mostra **DESARMADA** e os defensores ganham.
3. Se a contagem chegar a zero, a caixa mostra **EXPLODIU**, o jogo termina e os atacantes ganham.
4. Alguns jogos usam **códigos de equipa**. Então escreves o código da tua equipa no teclado para armar, e o de outra equipa para desarmar.

![Uma Field Box a jogar a Bomba: a bomba pronta, a vermelha arma-a, a contagem corre, a azul desarma-a](../../../site/img/modes/bomb-pt.gif)

### Os outros modos

A organização escolhe o modo. A [página dos modos](https://atalaia-project.link/modos/) mostra cada um com uma animação. Em resumo:

| Modo | O que fazes |
| --- | --- |
| Domínio Total | Captura caixas como no Domínio. Uma equipa só pontua enquanto tiver **todas** as caixas. |
| Último Elemento | Os defensores começam com todas as caixas. Quando ficam só com uma, corre uma contagem para a derrota até recuperarem outra. |
| Mestre e Satélites | Captura as caixas satélite. A caixa mestre paga mais pontos por cada satélite que a tua equipa tiver. |
| Domínio Progressivo | Só se pode capturar uma caixa de cada vez. A app e as caixas dizem qual está **ATIVA**. O teu telemóvel vibra quando começa uma nova. |
| Baixa Confirmada | Quem joga leva uma etiqueta NFC. Numa estação, a tua equipa lê as etiquetas inimigas que recolheu para confirmar baixas. |
| Reentradas e Vidas | Encosta a tua etiqueta à caixa de reentrada (ou carrega no botão da tua equipa) para voltares. Cada reentrada custa uma vida. |
| Ligaduras | Se levares um toque, encosta a etiqueta a um kit de ligaduras e mantém premido o botão dele até receberes o tratamento. Cada pessoa tem um número limitado de tratamentos. |
| Hackeia o terminal | Resolve o enigma no teclado do terminal: um código, fios ou uma sequência. Uma resposta errada bloqueia-o por um bocado. |
| Códigos | Escreve um código no teclado de uma caixa para teres pontos, uma pista ou um desbloqueio. Cada código vale uma vez. |
| Fábrica de Dinheiro | Mantém caixas de fábrica. Lê a tua etiqueta na fábrica da tua equipa para levar dinheiro e numa caixa de banco para o depositar. |
| VIP / Carga | Vê [VIP](#vip) abaixo. |

Uma etiqueta é um autocolante, um cartão ou uma pulseira. Um marshal grava a tua em cada jogo, com o teu identificador (aparece em **O meu check-in**). Uma etiqueta só funciona no jogo para que foi gravada. Ainda não testado num campo.

### Squads e líderes de squad

Num jogo grande, cada equipa divide-se em **squads**. A organização põe-te num. Vês isso como *azul › squad 2*. Se és **Líder de squad**:

- a organização pode enviar os objetivos do squad **só a ti**;
- os outros elementos vêem **Ordens para o teu squad: o líder de squad passa-as**, e o telemóvel vibra duas vezes, de leve;
- se o líder estiver ausente, a organização pode enviar os objetivos a todos os elementos.

### VIP

No *VIP / Carga*, uma equipa escolta o seu **VIP** até uma zona de extração. As outras equipas tentam impedi-lo. Se és o VIP:

1. Faz o check-in. A organização põe a tua função em **VIP**.
2. Segue o jogo e liga **Partilhar a minha posição** ([secção 6](#6-partilha-a-tua-posição-e-o-limite-do-campo)).
3. Vai com a tua equipa até à zona de extração. A tua posição fica no controlador e no telemóvel. Só «extraído» chega a toda a gente.

Ainda não testado num campo com GPS a sério.

### Objetivos

Num jogo com um *cenário*, vês **Objetivos do cenário**. Cada objetivo diz em que ponto está:

- **Começa com o jogo**, **Em curso**;
- **Cumprido pela equipa** *(equipa)*;
- **Falhado**, com o motivo: *tomado por outra equipa*, *a bomba foi desarmada*, *o tempo acabou*, *um objetivo anterior falhou* ou *sem vidas suficientes*.

Um objetivo pode dizer **Para a equipa** *(equipa)* ou **Para a equipa** *(equipa)***, squad** *(número)*. Só vês os objetivos que são para ti. Um objetivo escondido aparece quando a organização o revela. Os pontos aparecem como **+10**, por exemplo.

### Em jogo: as tuas notas durante um jogo

Com check-in feito num campo e o jogo **a decorrer**, a app começa a tua **sessão** sozinha. Aparece um cartão **Em jogo** na vista do participante; toca nele para abrir o ecrã. (Não há mais nenhum passo no dia do jogo. Espectadores, marshals e a direção de jogo não têm sessão.) Sem campo nenhum (um jogo num campo sem caixas Atalaia), escolhe **Participante › Em jogo, sem campo**, escreve um nome se quiseres e toca em **Começar a sessão**.

- **Entradas autodeclaradas.** Botões grandes para **Tiro sofrido**, **Regresso ao jogo** e **Cura recebida**, e mais pequenos para **Abate reclamado** e **Nota** (uma linha de texto, até 200 caracteres). Cada uma fica guardada com a hora do telemóvel e a hora do jogo. **Desfazer o último** funciona durante 10 segundos.
- **Réplica e loadout.** Escolhe uma das tuas réplicas de *As minhas réplicas* e um dos loadouts dela. Os nomes ficam guardados com a sessão, mesmo que removas a réplica mais tarde.
- **O que o jogo registou.** Os eventos do próprio jogo sobre ti (um regresso, uma cura, uma tag tua) e os da tua equipa, como as caixas e o controlador os enviaram, também ficam guardados, uma vez cada, mesmo que o telemóvel perca o Wi-Fi e volte a ligar. Aparecem de maneira diferente das tuas: um **ícone de caixa**, uma barra cheia e as palavras *Registado pelo jogo*; as tuas têm um **ícone de mão**, uma moldura a tracejado, itálico e as palavras *Autodeclarado*.
- **Só tuas.** O que tocas **fica neste telemóvel**. Nunca é enviado ao controlador do campo, nunca altera o jogo e nunca conta em nenhum resultado nem classificação. Só conta o que as caixas registam.
- **O temporizador.** Depois de tocares em **Tiro sofrido**, um cartão **Temporizador** faz a contagem decrescente e o telemóvel **vibra aos 10 segundos finais e a zero** (quando *Vibrar nos eventos do jogo* está ligado nas definições). Diz de onde vem o tempo, e usa-o por esta ordem: as regras do próprio jogo (a espera de reentrada de Reentrada e Vidas; o tempo de pressão, a espera entre tratamentos e os tratamentos que te restam do Kit de primeiros socorros; um tempo de sangramento definido pelo modo de jogo), depois o **tempo de sangramento do campo**, se a organização definiu um, e depois o **teu tempo próprio**, que o cartão indica como *definição própria, não é regra do campo*. Toca em **Tempo próprio** no cartão para o mudar (1 a 1800 segundos, cinco minutos ao início). O temporizador pára sozinho quando o jogo regista o teu regresso ou a tua cura, e quando tocas em **Regresso ao jogo** ou **Cura recebida**; diz qual dos casos foi. **É apenas um aviso**: quem decide quem sai são as caixas, e o temporizador não envia nada ao campo.
- **A sessão termina** com o jogo, ou quando tocas em **Terminar a sessão**.
- **Com o telemóvel bloqueado.** No Android a app continua a registar com o ecrã apagado, atrás de uma notificação (a mesma que as vibrações e a partilha de posição usam). No iPhone a sessão só é registada **enquanto a app está no ecrã** (o teu trajeto, abaixo, é a exceção, se o ligares). **Manter o ecrã ligado** é um interruptor à tua escolha; vem desligado.

**Participante › Os meus jogos** mostra os jogos guardados neste telemóvel (são as sessões acima): toca num para o ler, o caixote apaga-o. **Guardar as sessões** define durante quanto tempo o telemóvel as guarda: até as apagares (o predefinido), ou 30, 90 ou 365 dias; uma sessão mais antiga é apagada do telemóvel. Nada é enviado: as sessões ficam só neste telemóvel.

### Gravar o teu trajeto

Ao lado de **Partilhar a minha posição** há um interruptor à parte, **Gravar o meu trajeto neste telemóvel**. Está **desligado** a menos que o ligues, **nunca vem marcado por ti** e é pedido **jogo a jogo**: só se pode ligar com a sessão a decorrer, e cada sessão nova começa com ele desligado. Funciona **com ou sem** partilha da posição. (Também em **Em jogo, sem campo**: o interruptor está nesse ecrã.)

1. Liga o interruptor. A app explica o que vai fazer (abaixo) e pergunta **Começar a gravar**; toca em **Cancelar** e nada muda.
2. Permite a **localização** quando o telemóvel pedir. No iPhone pede também para continuar a usar a localização em segundo plano e mostra o **indicador azul** enquanto grava; **só agora**, nunca antes.
3. Se o campo tem balizas Bluetooth e não partilhas a posição, a app pergunta, uma vez, se deve ouvi-las (a mesma pergunta da partilha, com o texto do trajeto).

O que faz:

- De 10 em 10 segundos o telemóvel guarda um **ponto**: a hora, o lugar (latitude, longitude), a precisão e a altitude do GPS; no interior, num campo com balizas, **qual a baliza que ouve mais forte** e a divisão, se o controlador do campo a deu. Também o piso, se disseste em que piso estás.
- Os pontos ficam guardados **na sessão, no teu telemóvel**, na pasta privada da app, fora de qualquer cópia de segurança. **Nada é enviado ao controlador do campo, a outros participantes nem à organização.** O trajeto só sai do telemóvel se **tu** carregares num botão de exportar ou de carregar, nas versões futuras que os tiverem; nunca é enviado por si.
- Só **entre o início e o fim da sessão**. E só **dentro do limite do campo**, quando o campo o tem: um ponto fora é deitado fora, por isso o caminho de ida e de volta ao campo nunca é gravado. A app lê o limite no controlador (uma leitura, nada é escrito); enquanto não o tiver, não guarda nada.
- **Com o telemóvel bloqueado.** No Android fica a mesma notificação da partilha (**Atalaia: a gravar o trajeto**) e a gravação continua. No iPhone continua em segundo plano, com o indicador azul, **enquanto o interruptor estiver ligado**; sem o interruptor do trajeto o iPhone só regista com a app no ecrã. No iPhone as balizas só funcionam com a app no ecrã.
- **A planta do campo fica guardada com o jogo.** Quando um jogo começa, e de novo se a planta do campo mudar durante o jogo, o telemóvel guarda na sessão uma cópia da planta que foi mostrada: os pisos, as zonas, os pontos e o limite do campo que o teu código podia ver (por exemplo, as zonas da tua equipa), sem a imagem da planta e sem a posição de ninguém. Serve só para desenhar o trajeto sobre ela, é pequena (normalmente bem abaixo de 1 KB, no máximo cerca de 64 KB), fica no telemóvel com a sessão e vai com ela quando a apagares. **Nunca** vai para a exportação GPX ou CSV nem para o envio para a conta; só aparece no cartão para partilhar se ligares **Incluir o meu trajeto**. Um campo cuja planta interior seja privada poderá pedir, numa versão futura, que isto seja desligado.
- Desliga-o quando quiseres: o que foi gravado fica na sessão. **Apagar o trajeto** (no balanço do jogo, abaixo) tira-o da sessão.
- Se saíres do ecrã de uma sessão começada em **Em jogo, sem campo**, a gravação pára.

### Balanço do jogo: como foi o jogo

Quando uma sessão termina, o ecrã passa a mostrar o **balanço do jogo**; mais tarde, toca num jogo terminado em **Os meus jogos** para o ler outra vez. Mostra:

- **O resumo.** O nome do jogo, o campo e o modo, **o tempo de jogo**, a réplica e o loadout se escolheste um, e **o resultado das equipas**, com as pontuações finais do jogo (a tua equipa a negrito). Se o jogo não deu pontuações finais, diz isso.
- **Duas contagens, separadas.** *Registado pelo jogo* (regressos ao jogo, curas recebidas, abates, dinheiro: o que as caixas e o controlador registaram sobre ti e a tua equipa) e *Autodeclarado* (o que tocaste: tiros sofridos, regressos, curas, abates reclamados, notas), marcado como só teu. As contagens autodeclaradas nunca se somam às registadas.
- **A cronologia.** Tudo no mesmo eixo de tempo, do mais antigo para o mais recente, os eventos registados com o ícone da caixa e as tuas entradas com o ícone da mão, como durante o jogo.
- **O teu trajeto**, se gravaste um: o número de pontos e cerca de quanto andaste, um **desenho** dos pontos GPS (norte para cima, o início a verde, o fim a vermelho; uma pausa ou um troço no interior interrompe a linha) e **Apagar o trajeto**, que tira os pontos desta sessão no telemóvel depois de uma confirmação. Quando a sessão do jogo guardou a planta do campo (ver abaixo), o desenho é o trajeto **sobre essa planta**, piso a piso: as zonas, os pontos e o limite do campo como este telemóvel os mostrou, com o norte para cima. Sem planta guardada (um jogo gravado antes desta versão, um campo sem mapa, um jogo iniciado à mão), é só o trajeto, e di-lo. As divisões por onde passaste (por baliza) aparecem na cronologia. Se gravaste e nada ficou dentro do limite do campo, diz isso.
- **Uma ligação ao histórico dos teus jogos**, **só quando** um servidor de site em que tens sessão iniciada já tem este jogo (depois de o controlador do campo o ter sincronizado). Sem site, sem rede, ou com um jogo que o servidor não tem, a ligação não aparece.

Ainda não há frequência cardíaca.

### Partilhar e exportar um jogo

No fim do resumo de um jogo **terminado**, **Partilhar e exportar** tem três botões. Nada é enviado: a imagem e os ficheiros são feitos no telemóvel e só vão para onde os enviares com a folha de partilha do telemóvel. O jogo não guarda nenhuma cópia.

- **Cartão para partilhar** mostra uma imagem (vertical 1080 × 1350, ou 1080 × 1920 para stories) com o nome e o logótipo do campo, o jogo, o modo, a data, o tempo de jogo, as pontuações das equipas e as contagens registadas. Nunca mostra frequência cardíaca nem nada sobre outras pessoas. A opção **Incluir os registos autodeclarados** está desligada; ao ligá-la, aparecem à parte, numa moldura tracejada marcada *Autodeclarado*, como notas de quem joga e nunca como resultado do jogo. A opção **Incluir o meu trajeto** (só aparece se houver trajeto gravado) está **desligada**; ao ligá-la, o cartão desenha o percurso (sobre a planta do campo guardada com o jogo, quando existe; senão, sozinho), sem mapa. Com sessão iniciada num servidor do site e uma alcunha na conta, o cartão mostra-a; a fotografia não é usada. Toca em **Partilhar** para escolher a app.
- **Exportar GPX** e **Exportar CSV** partilham um ficheiro chamado `atalaia-<data>-<jogo>.gpx` ou `.csv` (a data do início; nada que identifique quem joga). O CSV tem uma linha por entrada da cronologia (`time_utc, game_time_ms, kind, type, team, detail, lat, lon, level, beacon, hr`; `kind` é `recorded` ou `self`, por isso as entradas próprias nunca se confundem com as do jogo); uma nota escrita fica em `detail`, e um texto que uma folha de cálculo possa executar como fórmula leva um apóstrofo à frente. O GPX leva o nome do jogo, o início e a descrição. Se o trajeto foi gravado, o GPX leva **um trajeto por piso** (os pontos de balizas no interior não são GPS e ficam de fora, e a descrição di-lo) e o CSV leva as posições como linhas `position` entre as entradas da cronologia, por ordem de tempo; sem trajeto gravado, o GPX não tem percurso e di-lo. Estes botões e a opção do cartão, acima, são a única forma de o trajeto sair do telemóvel.

### Enviar um jogo para a conta

No fim de um jogo **terminado**, **A minha conta** pode guardar o jogo na conta no servidor do site do campo, para que fique lá se mudares de telemóvel. É opcional, e tudo o resto funciona sem isto.

- **Enviar para a minha conta** envia o resumo, as entradas que tocaste (marcadas como tuas) e os eventos que o telemóvel viu. Funciona **sem rede**: diz *À espera de envio* e segue sozinho quando o servidor do site responder (tenta de novo ao fim de 1, 2, 4 minutos e assim por diante, até uma hora; **Tentar agora** segue logo). Se a sessão terminou, espera até voltares a iniciar sessão. Quando acaba, o ecrã diz se o registo do próprio campo para este jogo já está no servidor do site; se não está (o controlador envia-o quando tem internet), di-lo e a ligação aparece mais tarde. As tuas entradas são um diário privado: nunca contam numa pontuação, numa estatística nem numa classificação, e o registo do jogo no site vem sempre das caixas, nunca do teu telemóvel.
- **Enviar o meu trajeto** é um **botão à parte**, que só aparece se gravaste um trajeto, e só fica ativo depois de o jogo estar na conta. Pergunta primeiro. Só tu vês o trajeto no servidor do site; as páginas da equipa do campo nunca o mostram, e fica até o apagares ou até acabar a retenção do campo (365 dias, salvo indicação do campo; o ecrã mostra a data). É a única forma de um trajeto ir para a conta.
- **Retirar da minha conta** apaga a cópia do site (e o trajeto) depois de uma confirmação; **Retirar o trajeto enviado** apaga só o trajeto. A cópia no telemóvel não é tocada, e apagar um jogo no telemóvel não o apaga da conta.
- **Enviar os jogos automaticamente** (em **Os meus jogos**) está **desligado**. Se o ligares, cada jogo que acaba fica na fila de envio sozinho; **o teu trajeto nunca é enviado assim**, só pelo seu botão.

A cópia da conta está no acesso e na exportação dos teus dados (um ficheiro por trajeto, em GPX e JSON) e é apagada com a conta.

## 6. Partilha a tua posição e o limite do campo

Partilhar a posição é opcional, e é a caixa que marcaste ou deixaste desmarcada no check-in (**Partilhar a minha posição com o jogo durante este jogo**). O interruptor abaixo é a mesma escolha: liga-o mais tarde ou desliga-o a qualquer momento. A tua posição vai só para o controlador do campo, durante o jogo. O controlador decide quem a pode ver: a organização e os marshals, e o teu squad se o jogo o permitir. Se o campo tiver um GM remoto com sessão iniciada no servidor do site, o GM remoto também a vê, enquanto a partilhares; o servidor do site não a guarda. A organização vê-a nos seus aparelhos ATAK, se os usar. A app desenha um mapa do campo com as posições que podes ver (mais abaixo); a consola não desenha quem joga. No *VIP / Carga*, a posição do VIP é o que extrai a equipa.

1. Faz o check-in e toca em **Seguir o jogo**.
2. Enquanto o jogo **decorre**, liga **Partilhar a minha posição**. Diz *Só durante o jogo; o controlador decide quem a vê …*.
3. Autoriza a localização quando o telemóvel perguntar. No iPhone, escolhe **Ao Usar a Aplicação**. No Android 13 ou mais recente, autoriza também as notificações.
4. Uma notificação **Atalaia: a partilhar a posição** fica visível. Desliga **Partilhar a minha posição** para parar. Pára também quando o jogo acaba.

Durante a partilha, uma linha por baixo do interruptor diz o que é partilhado: **A partilhar só por GPS**, ou **A partilhar por GPS e balizas** quando as balizas do campo estão em uso (ver abaixo).

**No interior, se o campo tiver balizas.** Alguns campos põem pequenas balizas Bluetooth nos edifícios. Se este tiver, a app pergunta primeiro, com **Posições no interior (opcional)**: a posição por GPS é partilhada de qualquer forma; as balizas só acrescentam o piso e a divisão no interior. A app ouve só as balizas do campo enquanto a posição é partilhada, e envia apenas qual é a mais forte. Toca em **Usar as balizas** e o Android pede **Bluetooth** (dispositivos próximos) e a **localização** (o iPhone pede só a localização). Toca em **Só GPS** e o resto não muda: a linha por baixo do interruptor diz **A partilhar só por GPS**. Se recusares a autorização, ou o Bluetooth estiver desligado, uma nota diz porquê, e a linha diz também **A partilhar só por GPS**. O Bluetooth tem de estar ligado.

- No interior a tua posição passa a ser a **divisão**. Por baixo do botão diz **A tua posição: Átrio (Rés do chão)**. A organização vê a divisão, não um ponto no chão.
- A app só ouve as balizas do campo e não guarda nada do que ouve. Só ouve enquanto partilhas, e pára quando paras.
- Quando estás fora do alcance de todas as balizas durante alguns segundos, volta a ser partilhada a tua posição por GPS.
- No iPhone as balizas só funcionam **enquanto a Atalaia está aberta no ecrã**. Com o telemóvel bloqueado, ou outra aplicação à frente, a posição volta ao GPS e mantém o último piso; volta a abrir a app e as balizas continuam. O iPhone pede só a **localização** (**Ao Usar a Aplicação**), não o Bluetooth, e o Bluetooth tem de estar ligado. Ainda não testado num iPhone real.

**Em que piso estás?** Se o campo tiver vários pisos, enquanto partilhas aparece por baixo do botão uma fila de botões: os nomes dos pisos (por exemplo **R/C**, **Piso 1**) e **Não sei**. O telemóvel não distingue os pisos, por isso dizes uma vez; fica guardado enquanto jogas e vai com a tua posição por GPS, para a tua equipa te ver no piso certo. Escolhe **Não sei** se não souberes: ninguém o adivinha por ti. No interior, a baliza da sala dá o piso e os botões dão lugar a *O teu piso vem da baliza da sala*.

**O mapa do campo.** Se a organização pôs a planta do campo no controlador, um cartão **Mapa do campo** mostra-a (com a quadrícula da organização por cima, se a ligou: linhas finas com letras ao lado e números em cima, e debaixo do mapa **A tua quadrícula: C4**, para dizeres no rádio onde estás): a planta, os locais que a organização marcou para ti (zonas seguras, respawns, estacionamento, primeiros socorros, objetivos, o quartel-general da tua equipa), o limite do campo como contorno com o exterior escurecido, e as posições que podes ver: tu (um ponto com anel) e os outros na cor da sua equipa. Com vários pisos, os botões escolhem o piso mostrado; abre no teu. Um ponto vazio é quem ainda não disse em que piso está. Por baixo do mapa conta as posições que não estão nesta planta (uma baliza que a organização não pôs na planta, uma posição fora da planta). Uma lista curta por baixo diz o que é cada tipo de local. O mapa mostra só o que o controlador te envia: os locais e as posições de outra equipa não estão lá. Não há mapa de ruas, só a planta; um campo sem planta não mostra o cartão.

Se a organização desenhou o **limite do campo**, a app vigia-o **no teu telemóvel**. Nada disso é enviado a ninguém.

- O aviso só aparece se fores participante, líder de squad ou VIP, e só enquanto o jogo decorre.
- Por baixo do botão diz **Este telemóvel vibra se saíres do limite do campo.**
- Quando estiveres fora por um momento (mais do que a precisão do GPS e 10 metros), aparece uma faixa vermelha **Fora do campo. Saíste do limite do campo. Volta para dentro.** O telemóvel dá três vibrações longas. Repete-as todos os minutos enquanto estiveres fora. Não há som.
- Quando voltas para dentro, sentes uma vibração curta.

Ainda não testado num campo. O GPS pode ser fraco debaixo de árvores ou dentro de edifícios.

## 7. Vibrações do telemóvel

Nas **Definições**, **Vibrar nos eventos do jogo** vem ligado. O telemóvel vibra com um padrão, e nunca com som. Valem as definições de silêncio do telemóvel.

No **Android** a vibração também chega **com a app fechada ou o ecrã desligado**, enquanto tens o jogo aberto e ele não terminou: a app mantém uma notificação discreta e permanente (**Atalaia: a acompanhar o jogo**) para o Android a deixar correr. Desaparece quando o jogo termina, quando sais da página do jogo ou quando desligas **Vibrar nos eventos do jogo**. Não precisa de serviços Google. Quem assiste não vibra, por isso não tem notificação. No **iPhone** não há esta notificação: a vibração só toca com a página do jogo aberta.

| Acontecimento | A vibração |
| --- | --- |
| Uma mensagem da organização | Uma vibração longa |
| Uma caixa da tua equipa foi capturada | Uma vibração curta |
| Uma caixa da tua equipa foi tirada, ou ficou livre | Duas vibrações curtas |
| O jogo começa | Três toques rápidos |
| O jogo acaba | Duas vibrações médias |
| Domínio Progressivo: uma nova caixa ativa | Uma vibração longa e depois uma curta |
| Novas ordens para o teu squad | Duas vibrações curtas |

Vários acontecimentos ao mesmo tempo dão uma só vibração. Mantém a app aberta na página do jogo. Quem é espectador não sente vibrações. Ainda não testado num campo.

## 8. A tua conta no site do campo

Alguns campos têm um site: um servidor web onde podes ter uma conta. Com ela inscreves-te num jogo antes do dia, vês o teu histórico de jogos e as tuas cronografagens, e entras em clubes. Tudo isto é opcional: podes sempre fazer o check-in no campo sem conta.

### Criar uma conta, e o aviso de privacidade

A app entra numa conta que já existe, ou cria uma com Google, Microsoft ou Apple (com a caixa marcada). Com palavra-passe, usa **Criar uma conta**. O ecrã de entrada abre-se em **Participante › Inscrições online** (vê [Inscrever-te num jogo na app](#inscrever-te-num-jogo-na-app)).

No ecrã de entrada, **Ler o aviso de privacidade** mostra o aviso do campo na língua da app (noutra, e diz qual, quando o campo não tem texto na tua). No mesmo ecrã, **Criar uma conta** (quando o servidor do campo aceita palavras-passe) pede um nome de utilizador, um email opcional e uma palavra-passe; os botões sociais (Google, Microsoft, Apple) também criam uma conta na primeira entrada. Nos dois casos abres primeiro o **aviso de privacidade** (a caixa *Li o aviso de privacidade* só se pode marcar depois) e marcas essa caixa, e marcas **Tenho 16 anos ou mais** (não se pede a data de nascimento). A conta assenta no contrato (pedes um serviço: inscreveres-te em jogos e guardares o teu histórico), não no teu consentimento, por isso não há nada a retirar: podes apagar a conta quando quiseres, no ecrã da conta. Se tens menos de 16 anos, não precisas de conta: fazes o check-in no campo sem ela, com as regras do campo para os pais ou responsáveis. A app envia a versão do aviso que te mostrou; se o aviso mudou entretanto, o registo é recusado e lês primeiro o novo. Um servidor que ainda não publicou o aviso de privacidade ainda não cria contas. Depois de entrares, **Ler o aviso de privacidade** está sempre no ecrã do campo. Quando o aviso muda depois da versão que te foi mostrada (ou a conta não tem nenhuma registada), o ecrã do campo mostra **Ler e confirmar** no topo: lê o texto, marca *Li o aviso de privacidade* e toca em **Confirmar**. É informação, não um consentimento novo, e nada fica bloqueado enquanto não o fizeres: podes continuar a usar a app, exportar os teus dados ou apagá-los. Se o aviso mudar enquanto lês, a app mostra o novo texto e pede que confirmes de novo.

### Inscrever-te num jogo na app

1. Abre a página do jogo do campo num browser. Toca em **Fazer a inscrição** e depois em **Abrir na app Atalaia**. Ou, na app: **Participante › Inscrições online**, cola o endereço da página e toca em **Abrir**.
2. A app mostra o nome do site e pergunta se é o certo. Toca em **É este o site, continuar**.
3. Entra com o teu **Nome de utilizador** e a tua **Palavra-passe**. Se a conta tiver verificação em dois passos, escreve o código de 6 algarismos. Se o site as oferecer, podes em alternativa tocar em **Entrar com uma chave de acesso** (o telemóvel pede a impressão digital, a cara ou o bloqueio do ecrã) ou em **Entrar com Google** (ou Microsoft, ou Apple): abre-se o navegador do telemóvel, entras lá e ele traz-te de volta à app. À primeira vez com Google, Microsoft ou Apple, marca a caixa que autoriza criar uma conta nova; se te esqueceres, a app diz e tentas de novo. As chaves de acesso precisam do Android 14 ou mais recente.
4. Escolhe o jogo, preenche o formulário e toca em **Fazer a inscrição**.
5. A app guarda o teu **bilhete de check-in**. No campo, escolhe a tua inscrição em **Inscrição online**, em **Check-in no campo**, ou mostra o código QR do bilhete a um marshal com a app ou na receção.

Não partilhes o bilhete, nem sequer uma fotografia dele. Tal como uma etiqueta NFC, funciona para quem tiver uma cópia: pode fazer o check-in no teu lugar. Se alguém fizer o check-in com o teu bilhete antes de chegares, o marshal vê esse check-in na app quando lê o teu bilhete e pode anulá-lo e fazer o teu check-in; a tua app pode depois fazer o check-in com o bilhete. Se achares que saiu uma cópia, toca em **Pedir um bilhete novo** na página da inscrição: o antigo deixa de valer.

A partir da v0.11.0, quando fazes a inscrição (ou pedes um bilhete novo) na app, a app dá também à inscrição uma chave que fica neste telemóvel. Quando fazes o check-in com essa inscrição, a app prova ao controlador do campo que é o telemóvel da inscrição, e o marshal vê **A app provou que é o telemóvel com que foi feita a inscrição neste jogo**; uma cópia do bilhete noutro telemóvel não o consegue provar. Um bilhete obtido na página web do site, ou noutro telemóvel, não tem essa chave neste telemóvel: o check-in continua a funcionar, e o marshal vê que a app não o provou. Para dar a chave a este telemóvel, pede um bilhete novo na app. Podes alterar ou cancelar uma inscrição enquanto estiver aberta: **Alterar a inscrição** ou **Cancelar a inscrição**. O campo apaga os dados da inscrição 30 dias depois do jogo.

### Inscrever-te no browser, sem a app

Num iPhone sem a app, ou num computador, podes fazer tudo nas páginas do campo:

1. Abre a página do jogo, toca em **Fazer a inscrição** e depois em **Fazer a inscrição aqui**.
2. Entra: **Entrar com chave de acesso**, **Continuar com Google** (ou Microsoft, ou Apple), ou o teu nome de utilizador e palavra-passe, se o site os aceitar (e depois o código de 6 algarismos, se a conta o tiver). À primeira vez com Google, Microsoft ou Apple a conta é criada: primeiro toca em **Ler o aviso de privacidade** (a caixa *Li o aviso de privacidade* só fica ativa depois disso), marca-a e marca **Tenho 16 anos ou mais**. Se faltar alguma, a página diz junto das caixas e nada é criado. Um site que não publicou o aviso de privacidade não cria contas novas.
3. Preenche o formulário: o teu nome ou alcunha (o nome que a organização e os marshals veem), a equipa preferida, o número de federado ou de associado da APD se o campo o pedir, e as réplicas que vais usar se o jogo as pedir (tipo, classe e, se quiseres, marca e modelo). Toca em **Fazer a inscrição**. A página verifica o mesmo que a app, e o campo recebe o mesmo que pela app.
4. A página mostra o teu **bilhete de check-in** uma única vez: um código QR e o texto dele. Antes de saíres da página, toca em **Imprimir o bilhete**, faz uma captura de ecrã ou guarda o texto: o site só guarda um resumo e não o pode mostrar de novo. No campo, mostra-o a um marshal com a app ou na receção: leem-no (ou escrevem o texto) e o controlador do campo faz o teu check-in.

Volta à mesma página para ver, alterar ou cancelar a inscrição. Se perdeste o bilhete, toca em **Pedir um bilhete novo**: o antigo deixa de valer. **Abrir na app Atalaia** leva o jogo para a app, se a instalares mais tarde; a app não recebe o bilhete da página e pede um novo, que substitui o da página. Depois da inscrição, **Juntar uma chave de acesso** deixa-te entrar da próxima vez com a cara, a impressão digital ou o PIN do dispositivo (uma conta com palavra-passe junta-a na página da conta, **A conta**). Uma conta pode fazer no máximo 20 inscrições e bilhetes novos por hora. Ainda não testado numa instalação real nem num iPhone.

### As tuas formas de entrar

Depois de entrares, toca em **Formas de entrar na conta** para ligar ou desligar Google, Microsoft ou Apple, juntar, mudar o nome ou remover chaves de acesso, definir, mudar ou remover a palavra-passe e ligar ou desligar o código de autenticação. A conta fica sempre com pelo menos uma forma de entrar, e a app diz por palavras quando uma coisa é recusada. Uma conta com palavra-passe pede-a no topo do ecrã antes de cada alteração; uma conta sem ela pede primeiro uma confirmação com um código de autenticação, uma chave de acesso ou o fornecedor, e depois repete-se a ação. Se uma entrada social abre o navegador do telemóvel mas nunca volta à app, o site ainda não foi preparado para a app: usa a palavra-passe e avisa a organização.

### O teu perfil de jogador: indicativo e fotografia

Depois de entrares, toca em **O meu perfil de jogo**. É opcional, e nada num jogo precisa dele.

- **Indicativo**: o nome que as outras pessoas veem. Não é o teu nome de utilizador, que continua a ser só para entrar. Tem de 2 a 24 caracteres (letras e algarismos de qualquer alfabeto, espaço, `-`, `_` e `.`; sem espaço no início ou no fim, nem dois espaços seguidos), e cada servidor só tem um de cada: maiúsculas e minúsculas contam como o mesmo, por isso *Lobo* e *LOBO* chocam. Sem indicativo não há presença pública: nem kudos recebidos nem classificações. Se a equipa do campo retirou um indicativo ofensivo, o ecrã di-lo até escolheres outro.
- **Fotografia**: tira uma ou escolhe da galeria. Num iPhone com iOS 17 ou mais recente podes **recortar o fundo**; é feito no telemóvel, nada é enviado para isso, e se não encontrar nenhuma pessoa a fotografia fica como está. A fotografia fica no telemóvel até tocares em **Enviar**, depois do aviso: **um rosto reconhecível é um dado pessoal**, e depois de enviada a fotografia é mostrada às outras contas deste servidor do site que veem o teu indicativo (e a mais ninguém; as páginas públicas e as classificações mostram indicativos, nunca fotografias). PNG, JPEG ou WebP, até 1 MiB. Podes removê-la quando quiseres, e apagar a conta apaga-a.
- **Kudos e classificações**: três interruptores. As classificações precisam de indicativo e estão desligadas até as ligares.

A página da equipa `/staff/account/profile` (ligada a partir de **A conta**) faz o mesmo num navegador.

### As tuas estatísticas e conquistas

Em **O meu perfil de jogo**, dois botões levam a **As minhas estatísticas** e **As minhas conquistas**. Também são opcionais.

- As **estatísticas** são contadas pelo servidor do campo **a partir do que o jogo registou**, depois de um jogo terminar e de o campo o sincronizar: jogos disputados, vitórias, derrotas e empates, tempo de jogo, reentradas, curas recebidas, etiquetas perdidas e recuperadas, extrações de VIP, dinheiro recolhido e depositado, passagens no cronógrafo. **O que anotas numa sessão de jogo no telemóvel nunca é contado**, nem aqui nem nas conquistas. Os contadores não guardam nenhum jogo nem evento, por isso ficam até os **repores** (um botão, com confirmação) ou apagares a conta, mais tempo do que os 90 dias do histórico de jogos. Um jogo que terminou antes de uma reposição não volta a ser contado.
- As **conquistas** obtêm-se a partir dessas estatísticas por regras escritas às claras (primeiro jogo, 10, 50 e 100 jogos, primeira vitória, não reentrar num jogo com reentradas, e assim por diante). Cada uma mostra o que falta e quando foi obtida. As outras contas com sessão iniciada neste servidor veem as que não **ocultares**, e só enquanto tiveres um indicativo; nunca veem os teus contadores.

### Kudos, a caixa de entrada e as classificações

As três coisas são opcionais, e nenhuma é precisa para jogar.

- **Kudos**: depois de um jogo em que participaste ter terminado, e de o teres enviado (**A minha conta** na vista do resumo do jogo), toca em **Dar kudos**. Vês as pessoas desse jogo que têm indicativo e aceitam kudos, e tocas no polegar ao lado de um nome. Não há texto para escrever. Podes dar um kudos a cada pessoa por jogo, **nos 7 dias a seguir ao fim do jogo**; depois disso o botão diz que o prazo acabou. Quem desligou os kudos, ou não tem indicativo, não aparece na lista, e quem jogou sem conta nunca aparece. Os interruptores **Kudos e classificações** em **O meu perfil de jogo** desligam o dar e o receber. Os primeiros kudos recebidos valem uma conquista.
- **Caixa de entrada**: no ecrã do campo, **Caixa de entrada** lista os kudos recebidos, as conquistas obtidas e as classificações em que apareces, com um indicador para o que está por ler; **Os meus kudos** logo abaixo lista o que deste e recebeste. Com a app aberta e com ligação, pergunta ao servidor do campo **de 15 em 15 minutos** e mostra uma **notificação no telemóvel** por cada novidade. Na primeira vez que abres a caixa de entrada, o telemóvel pergunta se a app pode mostrar notificações; se disseres que não, o indicador e a caixa de entrada continuam a funcionar. **Não há envio (push) pela Google ou pela Apple**: nada chega com a app fechada.
- **Classificações**: **Classificações** no ecrã do campo lista as classificações que o campo publicou. Uma classificação conta o que o campo **registou** em jogos num período (nunca o que anotaste) e mostra só indicativos, nunca fotografias. **Só apareces se ligares "Aparecer nas classificações dos eventos"** no perfil (desligado por omissão, e precisa de indicativo); a classificação diz quantas pessoas escolheram não aparecer. Se desligares o interruptor, ou removeres o indicativo, as tuas linhas desaparecem logo, mesmo de uma classificação congelada. Quando o histórico dos jogos é apagado (90 dias, por omissão), a classificação fica congelada e é guardada 365 dias.

### O teu histórico de jogos

Depois de entrares, toca em **Histórico de jogos** para ver os jogos em que participaste, do mais recente para o mais antigo. Toca num jogo para ver as pontuações, a equipa vencedora e os teus eventos. A app não guarda nada: pergunta ao site de cada vez. Os mesmos acontecimentos de rotina também ficam de fora da lista de um jogo aí.

### As tuas cronografagens e a partilha

Depois de entrares, **As minhas cronografagens e a partilha** (no ecrã do campo) mostra cada campo onde a tua conta tem um ID de participante, o campo de onde vieste e os campos onde deste consentimento. Toca num campo para ver os registos tal como o marshal os assinou, do mais recente para o mais antigo: as tuas réplicas, cada medição (energia, velocidade, peso da BB, check-in ou verificação, aprovada ou recusada), as medições acima do limite com o que a organização decidiu (aviso, réplica retirada do jogo, suspensão e até quando) e quantas medições enviadas em teu nome o site recusou. A app não guarda nada: pergunta ao site de cada vez. Cada campo tem ainda um interruptor, **Partilhar as minhas cronografagens deste campo com outros campos**. Está desligado até o ligares, e ao ligá-lo aparece primeiro o texto do consentimento: toca em **Consinto** para o dar, ou em **Cancelar** para o deixar desligado. Se dois campos tiverem a partilha ligada e deres o consentimento em cada um dos dois, a organização do outro campo pode ver as tuas medições assinadas (só de leitura). Infrações, decisões e nomes nunca passam. Desligar o interruptor retira o consentimento depois de uma confirmação: as medições deste campo saem logo da vista dos outros campos, e os controladores deles apagam as cópias que tinham. Cada campo é um consentimento à parte, e o interruptor de partilha do próprio campo é da organização. Num servidor que aloja vários campos, **Partilha da cronografagem entre campos** abre o mesmo interruptor (**Dar ou retirar o teu consentimento**).

### Partilha da cronografagem entre campos

Só num servidor que aloja vários campos: **Partilha da cronografagem entre campos** (no ecrã do campo) liga as tuas contas de dois campos, para que cada campo veja as cronografagens que passaste no outro (só de leitura). Num campo toca em **Gerar código** (aparece uma vez, vale 15 minutos e uma só utilização); no outro, escreve-o em **Escrever o código de outro campo** e toca em **Ligar**. **Desligar** tira os registos deste campo da vista dos outros. A partilha precisa ainda do teu consentimento em cada campo e do interruptor do próprio campo; o ecrã diz se está ligada. Um servidor com um só campo não mostra este ecrã. O mesmo existe no site, em **Conta**, **Cronografagem entre campos**: mostra também em que outros campos a tua conta está ligada, e é lá que dás ou retiras o consentimento neste campo (marcar a caixa, **Dar o consentimento**). Se um código for recusado, está errado, já expirou ou já foi usado (ou foi gerado neste mesmo campo): gera um novo no outro campo. Se aparecer "Demasiados pedidos", espera os segundos indicados: o limite é de 10 códigos ou ligações por hora.

### Clubes

**Clubes** (no ecrã do campo) mostra os clubes a que a tua conta pertence. Toca num para ver a página dele: o nome curto, o endereço, a cor e a descrição, se a página pública está ligada, os campos onde joga e (só para os membros) os membros. **Novo clube** cria um, com nome, nome curto (até 32 caracteres, é assim que os controladores mostram a equipa), endereço (letras minúsculas, algarismos e hífenes, que não muda depois), e descrição e cor opcionais: ficas na administração do clube, e a página pública fica desligada até a ligares. Quem é admin de um clube pode convidar uma conta pelo nome de utilizador, como admin ou membro, mudar a função de um membro, tirar alguém do clube ou cancelar um convite, alterar o clube (e a página pública) e apagá-lo. **Clubes e convites** mostra os teus convites, para **Aceitar** ou **Recusar**, e os teus clubes, para **Sair**. Um clube fica sempre com pelo menos um admin: passa outra pessoa a admin antes de saíres. O logótipo e o emblema carregam-se nas páginas da organização no site, não na app.

## 9. Sair de um jogo e os teus dados

- **Sair do jogo** na app (em **O meu check-in**) apaga o teu nome e o número de federado deste jogo. As réplicas já cronografadas ficam registadas. Não é o **Sair do jogo** do menu de administração de uma caixa, que tira uma caixa do jogo (para quem cuida das caixas).
- A organização e os marshals veem o teu nome. Nunca vai para os acontecimentos do jogo, o marcador nem as vistas de quem joga.
- O controlador apaga o número de filiação em APD logo que um marshal compara o teu cartão (a APD, a validade e o resultado ficam com o check-in), e os nomes e os números de federado alguns dias depois do jogo (30 por omissão).
- A tua posição só é partilhada se marcaste a caixa própria no check-in, e o controlador guarda só a tua última posição, para esse jogo. O teu trajeto, se o gravares, fica só no teu telemóvel, na sessão.

## Resolução de problemas

| Problema | O que fazer |
| --- | --- |
| A app está em inglês (ou noutra língua) | **Definições** (roda dentada) › **Língua** › **Português**. |
| **Ler o cartaz** não faz nada, ou «Não há câmara disponível para ler o código.» | Permite a câmara nas definições do telemóvel, ou cola o texto do cartaz. |
| «O código de acesso não foi aceite.» | O código está errado ou é antigo. Pede à organização o código de leitura atual. |
| A app diz «Isto é o cartaz de check-in de um campo. Usa-o em Participante > Check-in no campo.» | Leste o cartaz no sítio errado. Volta atrás e usa **Check-in no campo**. |
| A página do jogo diz **Ainda não há jogo a decorrer.** | A organização ainda não começou um jogo. Espera, ou pergunta. |
| **Sem ligação. A voltar a ligar…** durante muito tempo | Volta para o alcance do Wi-Fi. Mantém o Wi-Fi do campo ligado mesmo que diga «sem internet». |
| Não vibra | **Definições** › **Vibrar nos eventos do jogo** tem de estar ligado. No iPhone mantém a app aberta na página do jogo; no Android não saias da página do jogo (a notificação diz que a app está a acompanhar o jogo). Confirma que o telemóvel não está em silêncio. |
| **Partilhar a minha posição** diz «Sem autorização para a localização.» | Permite a localização à Atalaia nas definições do telemóvel. |
| **A tua posição: …** nunca aparece no interior | O campo pode não ter balizas, ou escolheste **Só GPS** (a linha por baixo do interruptor diz **A partilhar só por GPS**). Confirma que o Bluetooth está ligado e que a Atalaia o pode usar (dispositivos próximos e localização), e desliga e volta a ligar **Partilhar a minha posição**. Chega-te mais perto de uma baliza. |
| A minha equipa não está destacada | Ainda não tens equipa, ou estás a seguir sem check-in. Toca no cartão da tua equipa. |
| Não consigo capturar uma caixa com o telemóvel | É assim mesmo. Capturas as caixas na caixa, mantendo premido o botão da tua equipa. |

Mais ajuda: pergunta à organização, ou nas [Discussões](https://github.com/vakaobr/atalaia-project/discussions) do projeto.
