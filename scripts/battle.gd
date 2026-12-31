extends Node2D
## Tela de batalha: une tabuleiro, combate por turnos, efeitos e recompensas.

const Board = preload("res://scripts/board.gd")
const Qte = preload("res://scripts/qte.gd")
const Guide = preload("res://scripts/guide.gd")
const Art = preload("res://scripts/art.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Lives = preload("res://scripts/lives.gd")
const Opiniao = preload("res://scripts/opiniao.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Bg = preload("res://scripts/bg.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const BattleHooks = preload("res://scripts/battle_hooks.gd")
const Juice = preload("res://scripts/juice.gd")
const Vibra = preload("res://scripts/vibra.gd")
const Flash = preload("res://scripts/flash.gd")
const CombatFx = preload("res://scripts/combat_fx.gd")
const Poderes = preload("res://scripts/poderes.gd")
const Reacoes = preload("res://scripts/reacoes.gd")
const Detona = preload("res://scripts/detona.gd")
const Desperto = preload("res://scripts/desperto.gd")
const Cena100 = preload("res://scripts/cena100.gd")
const Brilhos = preload("res://scripts/brilhos.gd")
const Meta = preload("res://scripts/meta.gd")
const Bolsa = preload("res://scripts/bolsa.gd")
const Foco = preload("res://scripts/foco.gd")
const Cavaleiro = preload("res://scripts/cavaleiro.gd")
const Duo = preload("res://scripts/duo.gd")
## Cor dos "estilhaços" de cada inimigo ao ser atingido (palha, pelo, penas...).
const ENEMY_DEBRIS := {
	"alvo": Color("e3c46a"), "alvo_movel": Color("e3c46a"), "coelho": Color("d8c8b0"),
	"raposa": Color("e8904a"), "corvo": Color("3e4252"), "javali": Color("8a6044"),
	"javali_furioso": Color("6a4430"), "lobo_jovem": Color("b0b4bc"), "lobo_alfa": Color("6a6e78"),
	"batedor": Color("7a5a3a"), "mastim": Color("8a6a4a"), "armadilheiro": Color("8a7a50"), "urso": Color("7a4a2a"), "nico": Color("c8884a"),
	"arqueiro": Color("5a7a4a"), "brutamontes": Color("a07448"), "cardo": Color("6a3a8a"), "guarda": Color("9ab0d8"), "iris": Color("5a8ae0"),
	"goblin": Color("7ab04a"), "goblin_rei": Color("7ab04a"), "sapo": Color("6a9a4a"), "gaivota": Color("f0f2f6"), "caranguejo": Color("e8644a"),
	"pirata": Color("c84a4a"), "sombra": Color("6a4ac0"),
	"guardiao_gelo": Color("a8e0ff"), "guarda_geada": Color("a8e0ff"), "urso_branco": Color("eef4fa"),
	"auroque_brasa": Color("ff8a3a"), "goblin_guerreiro": Color("7ab04a"), "goblin_xama": Color("7ab04a"), "goblin_cavador": Color("7ab04a"), "xama_mor": Color("8ae05a"), "goblin_pai": Color("7ab04a"),
	"batedor_mina": Color("6a4a86"), "arqueiro_mina": Color("8a6a4a"), "armadilheiro_mina": Color("5a7088"), "brutamontes_mina": Color("6a7a8a"),
	"batedor_fungo": Color("b07ae0"), "arqueiro_fungo": Color("b07ae0"), "brutamontes_fungo": Color("b07ae0"), "coracao_fungico": Color("d07ae8"),
	"eco_cardo": Color("8aa8ff"), "eco_grumo": Color("8aa8ff"), "eco_teodor": Color("8aa8ff"), "espectro": Color("cfe4ff"),
}
## Barra cheia: a mesma conta do botão (widgets.gd).
const CHEIO := 0.995
## O que voa de quem ataca de longe.
const PROJETIL := {"arqueiro": Color("fff1d6"), "nico": Color("c9b49a"), "armadilheiro": Color("e3c48d"),
	"arqueiro_mina": Color("fff1d6"), "arqueiro_fungo": Color("d8b0ff"), "armadilheiro_mina": Color("e3c48d"), "coracao_fungico": Color("d07ae8")}
## Força da chama de cada tocha, em flechas.
const FOGO := 4.5

const Lay = preload("res://scripts/lay.gd")
const BAR_H := 214.0      # faixa de baixo: vida de Arch + Disparo Certeiro
const FOE_Y := 98.0       # placa do inimigo, abaixo do cabeçalho
const FOE_H := 150.0

# retrato: luta em cima, tabuleiro na largura toda embaixo (calculado em _layout)
var HERO_POS := Vector2(200, 480)
var ENEMY_POS := Vector2(680, 480)
var CAV_POS := Vector2(300, 480)
var ACTOR_S := 1.0
const PLURAL := ["Flechas", "Escudos", "Ervas", "Penas", "Moedas", "Patas", "Espadas"]
const PRAISE := ["", "", "Bom!", "Ótimo!", "Incrível!", "Espetacular!", "Fenomenal!", "LENDÁRIO!"]
const ORB_CAP := [4, 7, 10, 16]

var main: Node
var n := 1
var st: Dictionary
var world: Node2D
var bg: Node2D
var board: Node2D
var fx: Node2D
var qte: Node2D            # desafio de toque em andamento
var skill_mult := 1.0      # bônus do toque no Disparo Certeiro
var selos_ganhos := 0
var star_extra := {}      # itens a mais ganhos pelas estrelas
var hero: Node2D
var enemy_node: Node2D
var ui: CanvasLayer
var flash_rect: ColorRect
var dim_rect: ColorRect

var enemy: Dictionary = {}
var wave := 0
var countdown := 0
var block := 0.0
var meter := 0.0
var moves_left := -1
var coins_gained := 0
var coin_acc := 0.0
var collected := 0
var ended := false
var victory_pending := false
var in_flight := 0
var best_combo := 0
var shake_amt := 0.0
var drops := {}
var auto_t := 0.0
var hitstop_until := 0
var intro_done := false
var turn_start_hp := 0.0
var total_damage := 0.0
var max_combo_shown := 0
var moves_used := 0
var game_time := 0.0
var extra_used := false    # já ganhou as +5 jogadas nesta fase
var hero_panel: Control
var cav                    # o Cavaleiro (cavaleiro.gd), da fase 135 em diante
var duo                    # luta contra dois (duo.gd)
var hooks: Node  # meta-jogo: habilidades inimigas, consumíveis, missões (battle_hooks.gd)

# juice (câmera, tempo, números)
var trauma := 0.0
var _kick := Vector2.ZERO
var _zoom := 0.0
var _zoom_focus := Vector2(450, 800)
var _zoom_hold := 0.0
var _zoom_hold_target := 0.0
var _zoom_hold_focus := Vector2(450, 800)
var _cam_t := 0.0
var _noise: FastNoiseLite
var _slow_until := 0
var _slow_scale := 1.0
var _last_tick_us := 0
var edge
var intent
var _aggs := {}
var _enemy_id := ""
var _incoming := 0.0
var _final_armed := false
var _killed_at := -100000
var _overkill := 0.0
var _overkill_txt: Dictionary = {}
var _struck := false
var _demo := false
var lobo: Node2D           # o companheiro, nas batalhas difíceis
var _lobo_t := 0           # turnos até a próxima mordida
var _botes := 0            # ataques do lobo pedidos por conjuntos 2x2
var _alvo_jogada := {}     # quem estava na luta quando a jogada começou
var _tochas_ok := false    # já acendeu todas ao menos uma vez
var _cena50 := 0           # A Sombra: 0 = nada, 1 = a transformação espera o fim da jogada, 2 = já foi
var lobo_meter := 0.0      # barra do lobo: Patas enchem; cheia, o botão do lobo manda morder
var lobo_btn               # botão do lobo (só com o lobo na luta)
var poison := 0            # jogadas em que Arch ainda perde saúde pelo veneno do inimigo
var burn := 0              # árvore: brasas no inimigo (queimam a cada jogada)
var frost := 0             # árvore: geada acumulada no inimigo
var raios := 0             # árvore: carga elétrica no inimigo
var laco := [0.0, 0]       # Laço em Chamas: [dano por jogada, jogadas que faltam]
var arrows_move := 0       # Flechas desta jogada (para os elementos)
var combo_move := 0        # maior combo desta jogada (para o raio)
var revived := false       # já voltou à luta (anúncio) nesta fase
var _atravessa := false    # fase 50: as flechas atravessam a Sombra (ela finge que apanha)
var _golpe := -1           # fase 100: jogadas até o Golpe do Inverno (-1 = ainda não começou)
var _despertar := false    # fase 100: Arch despertou (cada conjunto vira um disparo)
var bram: Node2D           # fase 100: o tio luta junto
var _bram_t := 3
# modo Despertar (árvore): a barra enche com a saúde perdida e não esvazia com a cura
var desp := 0.0            # 0..1
var desp_t := 0            # jogadas que ainda duram o dobro de dano (dado e recebido)
var desp_bar
var marca_t := 0           # Lobo do Eco: jogadas em que o inimigo recebe +15%
var penas_move := 0        # Penas e Escudos desta jogada (duelos)
var escudos_move := 0
var flechas_dano := 0.0    # dano das Flechas comuns nesta jogada (galhada)
var poderes
var reacoes
var detona                 # efeito das cargas consumidas pelo poder (detona.gd)
var golpes_desp              # poderes e golpes novos com o Despertar ativo (desperto.gd)
var cena100                # efeitos da luta final (só na fase 100)
var bolsa: Node            # itens usados no meio da luta (bolsa.gd)
var brilhos                # brilho extra dos conjuntos, do 2x2, do lobo e dos itens
var est_foe                # estados do inimigo e de Arch (dano que ainda vai entrar)
var est_arch
var _fila := ""            # poder tocado durante a cascata: "arco", "lobo" ou "despertar"
var _corda_t := 0          # turnos em que a corda ainda aparece em volta do inimigo
var _ajuda := {}           # presente e sugestão depois de 2 derrotas seguidas

# interface
var hp_bar
var enemy_bar
var shield_lbl: Label
var shield_icon
var skill_btn
var coin_lbl: Label
var coin_icon
var moves_lbl: Label
var moves_panel: PanelContainer
var ice_lbl: Label
var ice_icon
var collect_lbl: Label
var collect_icon
var enemy_name_lbl: Label
var count_lbl: Label
var wave_lbl: Label
var pause_layer: Control
var sem_barra := false


func setup(main_node: Node, stage_n: int) -> void:
	main = main_node
	n = stage_n
	st = GameData.stage(n)


func _ready() -> void:
	# enquanto a Vila não abriu, a saúde não é assunto: Arch começa inteiro
	if not Unlocks.has("vila"):
		GameData.hp = GameData.max_hp()
	world = Node2D.new()
	add_child(world)
	var size: int = st["size"]
	var cell := minf(140.0, 860.0 / size)
	var bs := size * cell
	# nas primeiras fases não há barra embaixo: o tabuleiro desce e a cena ganha altura
	sem_barra = not Unlocks.has("disparo") and not Unlocks.has("defesa")
	var board_y := Lay.h() - Lay.bottom() - (136.0 if sem_barra else BAR_H) - 34.0 - bs
	var ground := board_y - 46.0
	var foe_end := Lay.top() + FOE_Y + FOE_H
	# personagens crescem quando a tela é mais comprida
	ACTOR_S = clampf((ground - foe_end) / 330.0, 0.85, 1.5)
	HERO_POS = Vector2(120.0 + 70.0 * ACTOR_S, ground)
	ENEMY_POS = Vector2(900.0 - 95.0 - 100.0 * ACTOR_S, ground - 12.0)
	if GameData.cav_fights(n):
		# o Cavaleiro luta à esquerda de Arch: um plano atrás dele na cena, um pouco acima e adiante
		HERO_POS = Vector2(104.0 + 62.0 * ACTOR_S, ground + 4.0)
		CAV_POS = HERO_POS + Vector2(84.0 * ACTOR_S, -44.0 * ACTOR_S)
		ENEMY_POS.x += 18.0
	bg = Bg.new()
	bg.fit(ground, Vector2(Lay.CX, board_y + bs * 0.5))
	world.add_child(bg)
	bg.setup(GameData.region_of(n))
	# perto do farol o dia escurece; a volta é ao entardecer; o cume é noite de nevasca
	if n == 49:
		bg.modulate = Color(0.86, 0.74, 0.90)
	elif n == 50:
		bg.modulate = Color(0.66, 0.58, 0.88)
	elif n >= 71 and n <= 75:
		bg.modulate = Color(1.0, 0.82, 0.72) if n < 75 else Color(0.86, 0.72, 0.78)
	elif n >= 101 and n <= 103:
		bg.modulate = [Color(1.0, 0.96, 0.92), Color(1.0, 0.88, 0.80), Color(1.0, 0.74, 0.62)][n - 101]
	elif n >= 96 and n <= 100:
		bg.modulate = Color(0.80, 0.84, 1.0) if n < 100 else Color(0.62, 0.62, 0.86)
	hero = Actor.new()
	hero.look = "arch"
	hero.position = HERO_POS
	hero.scale = Vector2(ACTOR_S, ACTOR_S)
	world.add_child(hero)
	if GameData.pet_fights(n):
		_poe_lobo()
	if n == 100:
		_poe_bram()
	board = Board.new()
	world.add_child(board)
	fx = Fx.new()
	world.add_child(fx)
	poderes = Poderes.new()
	poderes.setup(self)
	world.add_child(poderes)
	world.move_child(poderes, fx.get_index())
	board.position = Vector2(Lay.CX - bs * 0.5, board_y)
	board.tochas = int(st.tochas)
	board.cipos = int(st.cipos)
	board.pedras = int(st.pedras)
	board.escuro = int(st.escuro)
	board.esporo = int(st.esporos) > 0
	_atravessa = n == 50
	board.setup(size, size, cell, GameData.stage_kinds(n), int(st.ice), int(st.collect), fx)
	board.locked = true
	if bool(st.duo):
		duo = Duo.new()
		add_child(duo)
		duo.setup(self)
	if GameData.cav_fights(n):
		cav = Cavaleiro.new()
		cav.setup(self)
	_build_ui()
	_connect_board()
	_setup_juice()
	moves_left = int(st.moves) if bool(st.hard) else -1
	_update_ui()
	hp_bar.set_value(GameData.hp, true)
	if not duo:
		_spawn_enemy(0, false)
	reacoes = Reacoes.new()
	world.add_child(reacoes)
	reacoes.setup(self)
	detona = Detona.new()
	world.add_child(detona)
	detona.setup(self)
	golpes_desp = Desperto.new()
	world.add_child(golpes_desp)
	golpes_desp.setup(self)
	brilhos = Brilhos.new()
	world.add_child(brilhos)
	brilhos.setup(self)
	if n == 100:
		cena100 = Cena100.new()
		world.add_child(cena100)
		cena100.setup(self)
	hooks = BattleHooks.new()
	hooks.b = self
	if duo:
		duo.monta()
	add_child(hooks)
	Sfx.play_music("battle")
	_intro()


func _connect_board() -> void:
	board.pieces_cleared.connect(_on_cleared)
	board.group_formed.connect(_on_group)
	board.cascade.connect(_on_cascade)
	board.move_done.connect(_on_move)
	board.settled.connect(_on_settled)
	board.shake.connect(func(a): add_shake(a, Vector2.ZERO))
	board.hitstop.connect(func(d): hitstop(d))
	board.flash.connect(func(c, a): screen_flash(c, a))
	board.ice_cracked.connect(_on_ice)
	board.collected.connect(_on_collect)
	board.tocha_acesa.connect(func(_p, _f): _update_ui())
	board.secret_combo.connect(_on_secret)
	board.pedra_quebrada.connect(func(_p, _f): _update_ui())
	board.cipo_cortado.connect(func(_p): _update_ui())
	board.shuffled.connect(func(): fx.text(_board_top(), "Sem jogadas — embaralhando!", Color("bfe3ff"), 36, 1.4, Vector2(0, -20), 0.5))


func _intro() -> void:
	var title := tr(st.title)
	var mid: float = board.position.y + board.board_size().y * 0.42
	fx.text(Vector2(450, mid), title, UiKit.CREAM, 54, 1.8, Vector2(0, -15), 0.4)
	if bool(st.hard):
		await get_tree().create_timer(0.5).timeout
		fx.text(Vector2(450, mid + 90), tr("%d jogadas") % int(st.moves), Color("ff7a5a"), 40, 1.8, Vector2(0, -10), 0.8)
		Sfx.play("roar", 0.8)
		add_shake(8)
	if cav:
		cav.cavalo_entra()
	await get_tree().create_timer(board.intro_duration() + 0.3).timeout
	intro_done = true
	if cena100:
		cena100.entrada()
	# novidades do Ato 2: uma janelinha na primeira vez
	if not GameData.autotest:
		if lobo_btn:
			await _qte_tutorial("tut_lobo", "O lobo luta com você!", "Junte Patas marrons para encher a barra do lobo. Cheia, toque na pata: ele morde forte e o bicho ataca 1 turno depois.", "p5")
		if int(st.pedras) > 0:
			await _qte_tutorial("tut_pedra", "Pedras!", "A pedra não se mexe. Duas jogadas do lado (ou uma explosão) quebram a pedra. Quebre todas para ganhar uma estrela.", "pedra")
		if int(st.vento) > 0:
			await _qte_tutorial("tut_vento", "Vento da Serra!", "A cada 3 jogadas, o vento empurra uma linha inteira uma casa para o lado. Dá para usar a seu favor.", "it_pena_aguia")
		if desp_bar:
			await _qte_tutorial("tut_desp", "O Despertar", "O fio dourado enche quando você perde saúde. Cheio, toque nele: por 3 jogadas, dobro de dano causado e recebido.", "ui_despertar")
		if cav:
			await _qte_tutorial("tut_cav", "O Cavaleiro entra na luta!", "Os Escudos e as Moedas saem do tabuleiro. Agora o escudo vem dele: junte as peças de aço.", "retrato_cavaleiro")
		if duo:
			await _qte_tutorial("tut_duo0", "Dois inimigos de uma vez!", "Cada um tem a sua vida e a sua contagem. Você escolhe quem atacar.", "ui_espada")
		if int(st.escuro) == 3:
			await _qte_tutorial("tut_lanterna", "A lanterna do cavalo", "No começo de cada luta na mina, o cavalo acende a lanterna: dois terços do tabuleiro ficam claros. Conjuntos perto do escuro clareiam o resto.", "eq_lanterna")
		if int(st.esporos) > 0:
			await _qte_tutorial("tut_esporo", "Esporos venenosos!", "Junte peças ao lado para limpar os esporos. Se nenhum for limpo na jogada, eles se espalham e envenenam.", "ic_esporo")
		if int(st.escuro) in [1, 2]:
			await _qte_tutorial("tut_escuro", "Escuridão!", "As casas escuras escondem a peça. Um conjunto do lado ilumina por alguns turnos. O faro do lobo clareia tudo.", "ui_pata")
	board.quadrados = Unlocks.has("quadrado")
	board.locked = false
	_coach()
	_tutoriais14()


## 0.14: cada novidade é ensinada com o jogador fazendo, na primeira luta em que ela aparece. Uma por luta.
func _tutoriais14() -> void:
	if GameData.autotest or GameData.args.has("qa") and not GameData.args.has("tut"):
		return
	if n == 100 or board.locked:
		return
	if cav and not GameData.seen_story.has("tut_cav_peca"):
		await cav.ensina_peca()
	elif duo and not GameData.seen_story.has("tut_duo"):
		await duo.ensina()
	elif lobo and Unlocks.has("quadrado") and not GameData.seen_story.has("tut_quad_lobo"):
		await _ensina_quadrado("tut_quad_lobo", 0, "Quadrado de Flechas ou Patas chama o lobo: ele ataca junto! Arraste e veja.")
	elif Unlocks.has("quadrado") and not GameData.seen_story.has("tut_quad") and not GameData.seen_story.has("tut_quad_lobo"):
		await _ensina_quadrado("tut_quad", 0, "Novidade: quatro peças iguais em quadrado também formam conjunto. Arraste esta aqui!")
	elif bolsa and not GameData.seen_story.has("tut_bolsa"):
		await _ensina_bolsa()
	elif GameData.unlocked >= GameData.TIPO_AT and magico() and int(enemy.get("every", 0)) > 0 and not GameData.seen_story.has("tut_tipo"):
		await _ensina_tipo()


func _visto(key: String) -> void:
	GameData.seen_story[key] = true
	GameData.save_game()


func _ensina_quadrado(key: String, kind: int, txt: String) -> void:
	var m: Array = board.arma_quadrado(kind)
	if m.is_empty():
		return
	_visto(key)
	board.so_troca = m
	var a: Vector2 = board.to_global(board.cpos(m[0]))
	var c: Vector2 = board.to_global(board.cpos(m[1]))
	var meia: Vector2 = Vector2.ONE * float(board.cell) * 0.5
	var area := Rect2(a - meia, meia * 2.0).merge(Rect2(c - meia, meia * 2.0))
	await Foco.passo(self, {"txt": tr(txt), "alvo": func() -> Rect2: return area, "arrasta": [a, c], "folga": 6.0, "feito": func() -> bool: return board.so_troca.is_empty()})
	board.so_troca = []


func _ensina_bolsa() -> void:
	_visto("tut_bolsa")
	if bolsa.total() == 0:
		GameData.add_mat("b_capa", 1)
		bolsa.atualiza()
		fx.text(_board_top() + Vector2(0, 40), "Presente da Vó Ilda: 1 Capa de Lã", Color("bfe9a0"), 30, 2.0)
	await Foco.passo(self, {"txt": tr("Agora a bolsa vai com você para a luta. Toque nela!"), "alvo": func() -> Rect2: return bolsa.btn.get_global_rect(), "feito": func() -> bool: return bolsa.painel != null})
	if bolsa.painel == null:
		return
	await get_tree().create_timer(0.5).timeout
	if bolsa.painel == null:
		return
	var it: Button = null
	for k in ["b_capa", "b_isca", "b_perf", "b_cha"]:
		var x := bolsa.painel.find_child("Item_" + k, true, false) as Button
		if x and not x.disabled:
			it = x
			break
	if it == null:
		return
	await Foco.passo(self, {"txt": tr("Escolha um item. Ele faz efeito na hora e não gasta jogada."), "alvo": func() -> Rect2: return it.get_global_rect() if is_instance_valid(it) else Rect2(450, 800, 1, 1), "feito": func() -> bool: return bolsa.painel == null})


func _ensina_tipo() -> void:
	_visto("tut_tipo")
	board.locked = true
	await Foco.passo(self, {"txt": tr("Golpe mágico! Bichos de gelo, fogo e sombra batem com magia; os outros, com força. Toque para ver."), "alvo": func() -> Rect2: return Rect2(count_lbl.get_global_rect().position, Vector2(330, 34))})
	var g = Guide.open(self, [{"title": "Físico ou mágico?", "art": Art.rect("ui_magico" if Art.tex("ui_magico") else "ui_gelo", Vector2(170, 170)), "text": "O escudo segura os dois. Mas algumas proteções valem só para um: a postura Defensiva do Lobo da Serra, por exemplo, corta golpes mágicos.", "ok": "Entendi!"}])
	await g.closed
	if not ended:
		board.locked = false


## Primeira vez com o arco cheio e cargas no inimigo: o jogador solta a reação com o próprio dedo.
func _ensina_reacao() -> void:
	if GameData.autotest or GameData.args.has("qa") and not GameData.args.has("tut") or GameData.seen_story.has("tut_reac") or meter < CHEIO or ended:
		return
	var maior := ""
	for el: String in GameData.TREE_ORDER:
		if cargas(el) >= 2 and (maior == "" or cargas(el) > cargas(maior)):
			maior = el
	if maior == "" or enemy.get("dead", false):
		return
	_visto("tut_reac")
	var feito := [false]
	skill_btn.fired.connect(func(): feito[0] = true, CONNECT_ONE_SHOT)
	await Foco.passo(self, {"txt": tr({"fogo": "O inimigo está cheio de brasas e o arco está pronto. Toque no arco para explodir todas!", "gelo": "O inimigo está coberto de geada e o arco está pronto. Toque no arco para estilhaçar tudo!", "raio": "O inimigo está carregado de raio e o arco está pronto. Toque no arco para soltar o trovão!"}[maior]), "alvo": func() -> Rect2: return skill_btn.get_global_rect(), "feito": func() -> bool: return feito[0]})


## Uma frase por fase, só na primeira vez: o jogo ensina uma coisa de cada vez.
const COACH := {
	1: "Arraste uma peça para a vizinha e junte 3 flechas vermelhas!",
	2: "Junte 4 em linha e veja o que acontece!",
	3: "Penas roxas carregam o arco. Cheio, toque nele!",
	4: "O bicho ataca! Escudos bloqueiam e ervas curam.",
}

func _coach() -> void:
	var key := "coach%d" % n
	if not COACH.has(n) or GameData.seen_story.has(key) or GameData.autotest:
		return
	GameData.seen_story[key] = true
	var l := UiKit.label(COACH[n], 27, Color.WHITE, 9, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var p := PanelContainer.new()
	p.theme = UiKit.get_theme()
	p.theme_type_variation = "Chip"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(700, 0)
	p.add_child(l)
	ui.add_child(p)
	p.position = Vector2(78, board.position.y + board.board_size().y + 34.0 if sem_barra else board.position.y - 128.0)
	UiKit.pop_in(p)
	Sfx.play("sparkle", 1.2, -5.0)
	# nas duas primeiras fases, a frase fica até a primeira jogada e uma mão mostra o movimento
	var ensina := n <= 2
	if ensina:
		_mao_demo()
		await board.move_done
		if not is_instance_valid(p):
			return
	var tw := p.create_tween()
	tw.tween_interval(2.5 if ensina else 6.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


## Mão que arrasta uma peça até a vizinha, em loop, até a primeira jogada (fases 1 e 2).
func _mao_demo() -> void:
	var m: Array = board.demo_move(0)
	if m.size() < 2:
		return
	var a: Vector2 = board.cpos(m[0])
	var b: Vector2 = board.cpos(m[1])
	var mao := Sprite2D.new()
	mao.texture = Art.tex("mao")
	if mao.texture == null:
		return
	mao.centered = false
	mao.offset = -Vector2(93, 14)   # a ponta do dedo fica no ponto
	mao.z_index = 60
	mao.modulate.a = 0.0
	board.add_child(mao)
	board.demo_on = true
	var base := Vector2(0.62, 0.62)
	var dentro := a + Vector2(6, 10)
	var tw := mao.create_tween().set_loops()
	tw.tween_callback(func():
		mao.position = dentro + Vector2(40, 60)
		mao.scale = base)
	tw.tween_property(mao, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(mao, "position", dentro, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(mao, "scale", base * 0.88, 0.12)
	tw.tween_property(mao, "position", b + Vector2(6, 10), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(mao, "scale", base, 0.12)
	tw.tween_interval(0.25)
	tw.tween_property(mao, "modulate:a", 0.0, 0.25)
	tw.tween_interval(0.5)
	await board.move_done
	board.demo_on = false
	if is_instance_valid(mao):
		tw.kill()
		var tf := mao.create_tween()
		tf.tween_property(mao, "modulate:a", 0.0, 0.15)
		tf.tween_callback(mao.queue_free)


# ---------------- interface ----------------

func _build_ui() -> void:
	const Hud = preload("res://scripts/ui_hud.gd")
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)
	dim_rect = ColorRect.new()
	dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_rect.color = Color(0, 0, 0.05, 0)
	dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim_rect)

	var y0 := Lay.top()
	var bar_y := Lay.h() - Lay.bottom() - BAR_H
	# topo direito: fase (ou jogadas, nas difíceis) e pausa
	var tr := UiKit.hbox(10, false)
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.position = Vector2(450, y0 + 8)
	tr.size = Vector2(438, 84)
	root.add_child(tr)
	if not bool(st.hard):
		var tp := PanelContainer.new()
		tp.add_theme_stylebox_override("panel", UiKit.button_box("wood", 0))
		tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.add_child(tp)
		tp.add_child(UiKit.label(tr("Fase %d") % n, 22, Color("fff8e6"), 7, HORIZONTAL_ALIGNMENT_CENTER, true))

	# moedas e objetivos (topo esquerdo)
	var tl := Hud.plate(Vector2(12, y0 + 8), 0)
	root.add_child(tl)
	var row := UiKit.hbox(8, false)
	tl.add_child(row)
	var cchip := Widgets.chip(4, 0, "", "", UiKit.GOLD, 24, "Moedas juntadas nesta fase.")
	row.add_child(cchip)
	coin_icon = cchip.icon_node
	coin_lbl = cchip.lbl
	cchip.visible = Unlocks.has("vila")
	tl.visible = cchip.visible or int(st.ice) > 0 or int(st.collect) > 0 or int(st.tochas) > 0 or int(st.cipos) > 0
	if int(st.ice) > 0:
		var ich := Widgets.chip(Widgets.IC_ICE, "", "", "", Color("cfeaff"), 24, "Objetivo: quebre todo o gelo fazendo conjuntos ao lado das peças congeladas.")
		row.add_child(ich)
		ice_icon = ich.icon_node
		ice_lbl = ich.lbl
		ui.set_meta("ice_chip", ich)
	if int(st.collect) > 0:
		var ach := Widgets.chip(Widgets.IC_ACORN, "", "", "", UiKit.GOLD, 24, "Objetivo: leve as Bolotas Douradas até o fundo do tabuleiro.")
		row.add_child(ach)
		collect_icon = ach.icon_node
		collect_lbl = ach.lbl
		ui.set_meta("acorn_chip", ach)

	if int(st.tochas) > 0:
		ui.set_meta("tocha_chip", _chip_lugar(row, "ic_tocha", Color("ffd08a")))
	if int(st.cipos) > 0:
		ui.set_meta("cipo_chip", _chip_lugar(row, "ic_esporo", Color("dcbaff")) if int(st.esporos) > 0 else _chip_lugar(row, "ic_cipo", Color("c4f0a0")))
	if int(st.pedras) > 0:
		ui.set_meta("pedra_chip", _chip_lugar(row, "pedra", Color("e0dbd0")))
	tl.visible = tl.visible or int(st.pedras) > 0

	# jogadas (só fases difíceis)
	if bool(st.hard):
		moves_panel = Hud.plate(Vector2.ZERO, 0)
		moves_panel.set_meta("box_ok", moves_panel.get_theme_stylebox("panel"))
		moves_panel.set_meta("box_low", UiKit.sb(Color(0.4, 0.07, 0.04, 0.96), Color("ffb39a"), 3, 16, 8.0))
		moves_panel.tooltip_text = "Jogadas restantes. Se acabarem antes do inimigo cair, Arch recua."
		moves_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		tr.add_child(moves_panel)
		var mv := UiKit.hbox(10)
		mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		moves_panel.add_child(mv)
		mv.add_child(Widgets.icon(Widgets.IC_MOVES, 17))
		moves_lbl = UiKit.label("", 38, Color.WHITE, 7, HORIZONTAL_ALIGNMENT_CENTER, true)
		mv.add_child(moves_lbl)

	# pausa
	var pb := UiKit.button("II", Vector2(84, 62), false, 26)
	pb.tooltip_text = "Pausa (Esc)"
	pb.pressed.connect(toggle_pause)
	tr.add_child(pb)
	# bolsa de itens
	if Unlocks.has("consumiveis"):
		var bb := UiKit.button("", Vector2(84, 62), false, 20)
		bb.name = "Bolsa"
		var bi := Art.rect("ui_bolsa" if Art.tex("ui_bolsa") else "it_b_cha", Vector2(64, 64))
		bi.position = Vector2(10, 5)
		bb.add_child(bi)
		var dot := UiKit.badge_dot()
		bb.add_child(dot)
		dot.position = Vector2(54, -12)
		bb.set_meta("dot", dot)
		tr.add_child(bb)
		tr.move_child(bb, pb.get_index())
		bolsa = Bolsa.new()
		add_child(bolsa)
		bolsa.setup.call_deferred(self, bb)

	# habilidade (progresso radial; Espaço dispara)
	skill_btn = Widgets.SkillButton.new()
	skill_btn.position = Vector2(696, bar_y - 8)
	skill_btn.size = Vector2(190, 190)
	skill_btn.fired.connect(_on_skill)
	skill_btn.set_power(GameData.power_id())
	root.add_child(skill_btn)
	skill_btn.visible = Unlocks.has("disparo")
	UiKit.keys(root, {KEY_SPACE: skill_btn.try_fire}, false)

	# lobo: botão próprio entre a placa de Arch e o arco
	var com_lobo := lobo != null
	if com_lobo:
		lobo_btn = Widgets.SkillButton.new()
		lobo_btn.modo = "lobo"
		lobo_btn.position = Vector2(530, bar_y + 18) if not cav else Vector2(545, bar_y + 20)
		lobo_btn.size = Vector2(160, 160) if not cav else Vector2(150, 150)
		lobo_btn.fired.connect(_on_lobo)
		root.add_child(lobo_btn)
	if cav:
		cav.btn = Widgets.SkillButton.new()
		cav.btn.name = "BotaoCavaleiro"
		cav.btn.modo = "cavaleiro"
		cav.btn.position = Vector2(394 if com_lobo else 530, bar_y + 20)
		cav.btn.size = Vector2(150, 150)
		cav.btn.fired.connect(cav.toque)
		root.add_child(cav.btn)
	# herói (placa de couro embaixo à esquerda)
	var larg := 672.0 - (160.0 if com_lobo else 0.0) - (136.0 if cav else 0.0)
	var hp := Hud.plate(Vector2(12, bar_y + 18), larg)
	root.add_child(hp)
	hero_panel = hp
	hp.visible = Unlocks.has("defesa")
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp.add_child(hv)
	var hr := UiKit.hbox(8, false)
	hv.add_child(hr)
	hr.add_child(UiKit.label("Arch", 26, UiKit.CREAM, 6, HORIZONTAL_ALIGNMENT_LEFT, true))
	if Unlocks.has("obras") and not cav:
		hr.add_child(UiKit.label(tr("Nível %d") % GameData.hero_level(), 19, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hr.add_child(sp)
	est_arch = Widgets.Estados.new()
	est_arch.direita = true
	est_arch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hr.add_child(est_arch)
	var sch := Widgets.chip(1, 0, "", "", Color("a9cdff"), 26)
	hr.add_child(sch)
	shield_icon = sch.icon_node
	shield_lbl = sch.lbl
	ui.set_meta("shield_chip", sch)
	var hb := UiKit.hbox(6, false)
	hv.add_child(hb)
	var heart := Widgets.icon(Widgets.IC_HEART, 15)
	heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(heart)
	hp_bar = Widgets.bar(Vector2(larg - 86.0, 50), Color("43c159"))
	hp_bar.max_v = GameData.max_hp()
	hp_bar.low_warn = 0.25
	hb.add_child(hp_bar)
	if GameData.awake.has("despertar") and hp.visible:
		desp_bar = Widgets.DespBar.new()
		desp_bar.name = "Despertar"
		desp_bar.position = Vector2(20, bar_y + 156)
		desp_bar.size = Vector2(larg - 16.0, 50)
		desp_bar.total = GameData.DESP_JOGADAS
		desp_bar.tocou.connect(_on_despertar)
		root.add_child(desp_bar)

	# inimigo (placa no alto): intenção grande + nome + vida. Na luta contra dois, uma placa para cada
	if duo:
		duo.placas(root, y0 + FOE_Y)
		return
	var pl := _placa_inimigo(root, Vector2(12, y0 + FOE_Y), 876.0)
	ui.set_meta("intent", pl["medal"])
	enemy_name_lbl = pl["nome"]
	wave_lbl = pl["wave"]
	enemy_bar = pl["bar"]
	count_lbl = pl["count"]
	est_foe = pl["est"]


func _placa_inimigo(root: Control, pos: Vector2, larg: float) -> Dictionary:
	const Hud = preload("res://scripts/ui_hud.gd")
	var meia := larg < 600.0
	var lb := larg - (162.0 if not meia else 122.0)
	var ep := Hud.plate(pos, larg)
	root.add_child(ep)
	var eh := UiKit.hbox(10 if not meia else 6, false)
	eh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ep.add_child(eh)
	var medal = Hud.Intent.new()
	medal.custom_minimum_size = Vector2(108, 108) if not meia else Vector2(84, 84)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eh.add_child(medal)
	if meia:
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 4)
	ev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eh.add_child(ev)
	var er := UiKit.hbox(8, false)
	er.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ev.add_child(er)
	var nome := UiKit.label("", 24 if not meia else 19, UiKit.CREAM, 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	er.add_child(nome)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	er.add_child(sp2)
	var onda := UiKit.label("", 18, Color(1, 0.95, 0.85, 0.75), 4, HORIZONTAL_ALIGNMENT_RIGHT, true)
	er.add_child(onda)
	var barra := Widgets.bar(Vector2(lb, 40 if not meia else 36), Color("e5484d"))
	ev.add_child(barra)
	var conta := UiKit.label("", 19, Color("ffcfa8"), 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	var cr := UiKit.hbox(8, false)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.custom_minimum_size = Vector2(lb, 30)
	ev.add_child(cr)
	conta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr.add_child(conta)
	var est := Widgets.Estados.new()
	est.direita = true
	est.lado = 32.0 if not meia else 26.0
	est.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cr.add_child(est)
	est.set_meta("lim", lb - 10.0)
	return {"placa": ep, "medal": medal, "nome": nome, "wave": onda, "bar": barra, "count": conta, "est": est}


## Contador de uma mecânica do lugar (tochas, cipós), ao lado do gelo e das bolotas.
func _chip_lugar(row: Control, art: String, col: Color) -> Control:
	var ch := Widgets.chip(4, "", "", "", col, 24)
	ch.icon_node.visible = false
	var pic := Art.rect(art, Vector2(46, 46))
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch.icon_node.get_parent().add_child(pic)
	ch.icon_node.get_parent().move_child(pic, 0)
	row.add_child(ch)
	return ch


func _update_ui() -> void:
	if int(st.tochas) > 0:
		var tc = ui.get_meta("tocha_chip")
		var tot: int = board.tochas
		tc.lbl.text = "%d/%d" % [tot - board.tochas_apagadas(), tot]
		tc.set_state("done" if _tochas_ok else "")
	if int(st.cipos) > 0:
		var cc = ui.get_meta("cipo_chip")
		var cl: int = board.cipo_left()
		cc.lbl.text = str(cl) if cl > 0 else "✓"
		cc.set_state("done" if cl == 0 else "")
	if int(st.pedras) > 0:
		var pc = ui.get_meta("pedra_chip")
		var pl: int = board.pedras_left()
		pc.lbl.text = str(pl) if pl > 0 else "✓"
		pc.set_state("done" if pl == 0 else "")
	if lobo_btn:
		lobo_btn.meter = lobo_meter
		lobo_btn.na_fila = _fila == "lobo"
	if desp_bar:
		desp_bar.sobe(desp)
		desp_bar.jogadas = desp_t
	coin_lbl.text = UiKit.fmt_int(coins_gained)
	shield_lbl.text = str(int(round(block)))
	var sch = ui.get_meta("shield_chip", null)
	if sch:
		sch.set_state("done" if block >= 0.5 else "")
	hp_bar.max_v = GameData.max_hp()
	hp_bar.shield = block
	hp_bar.set_value(GameData.hp)
	if ice_lbl:
		var left: int = board.ice_left()
		ice_lbl.text = str(left) if left > 0 else "✓"
		ui.get_meta("ice_chip").set_state("done" if left == 0 else "")
	if collect_lbl:
		collect_lbl.text = "%d/%d" % [collected, int(st.collect)]
		ui.get_meta("acorn_chip").set_state("done" if collected >= int(st.collect) else "")
	if moves_lbl:
		moves_lbl.text = str(maxi(moves_left, 0))
		var low := moves_left <= 3
		moves_lbl.label_settings.font_color = Color("ff8a7a") if low else (Color("ffc070") if moves_left <= 5 else Color.WHITE)
		moves_panel.add_theme_stylebox_override("panel", moves_panel.get_meta("box_low") if low else moves_panel.get_meta("box_ok"))
		if low and moves_left > 0 and not moves_panel.has_meta("pulsing"):
			moves_panel.set_meta("pulsing", true)
			var tw := moves_panel.create_tween().set_loops()
			tw.tween_property(moves_panel, "modulate", Color(1.35, 0.85, 0.8), 0.35)
			tw.tween_property(moves_panel, "modulate", Color.WHITE, 0.35)
	if cav:
		cav.btn.meter = cav.meter
		cav.btn.na_fila = _fila == "cavaleiro"
	if duo and duo.seta:
		duo.cada(_ui_inimigo)
	else:
		_ui_inimigo()
	_ui_dicas()


func _ui_inimigo() -> void:
	if not enemy.is_empty():
		enemy_name_lbl.text = enemy.name
		var dead: bool = enemy.get("dead", false)
		var medal = ui.get_meta("intent")
		medal.oculto = hooks != null and hooks.oculto()
		medal.dorme = hooks != null and hooks.dormindo()
		medal.set_state(countdown, int(enemy.every), int(enemy.atk), dead)
		var total: int = st.enemies.size()
		wave_lbl.text = "%d/%d" % [wave + 1, total] if total > 1 and not duo else ""
		wave_lbl.label_settings.font_color = Color(1, 0.95, 0.85, 0.75)
		# o medalhão já conta os turnos: a linha só diz a força do golpe (e avisa a investida)
		count_lbl.text = ""
		var pv := _enemy_ability_preview()
		if not dead and int(enemy.every) > 0:
			var gd := int(pv["dmg"]) if int(pv["dmg"]) > 0 else int(enemy.atk)
			if GameData.unlocked >= GameData.TIPO_AT:
				count_lbl.text = (tr("Golpe mágico %d") if magico() else tr("Golpe físico %d")) % gd
			else:
				count_lbl.text = tr("Golpe %d") % gd
			if bool(pv["warn"]) and duo:
				count_lbl.text = "%d · %s" % [gd, tr(str(pv["text"]))]
			elif bool(pv["warn"]):
				count_lbl.text += " · " + tr(str(pv["text"]))
		if _golpe > 0:
			count_lbl.text = tr("GOLPE DO INVERNO em %d!") % _golpe
		elif _despertar:
			count_lbl.text += " · " + tr("DESPERTAR")
			count_lbl.label_settings.font_color = Color("ff7a6a") if countdown <= 1 or bool(pv["warn"]) else Color("ffcfa8")
		var cw := UiKit.bold_font().get_string_size(count_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
		_mostra_estados(dead)
		count_lbl.label_settings.font_size = mini(UiKit.fs(19), int((float(est_foe.get_meta("lim", 704.0)) - est_foe.custom_minimum_size.x) / maxf(cw, 1.0)))
		if duo:
			var nw := UiKit.bold_font().get_string_size(tr(str(enemy.name)), HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
			enemy_name_lbl.label_settings.font_size = mini(UiKit.fs(19), int(300.0 / maxf(nw, 1.0)))


func _ui_dicas() -> void:
	skill_btn.meter = meter
	skill_btn.na_fila = _fila == "arco"
	# dicas de primeira vez (no máximo uma por sessão)
	if intro_done and not ended:
		if meter >= CHEIO and Unlocks.has("disparo"):
			UiKit.tip(ui, "tip_skill", "Toque no arco!", Vector2(790, Lay.h() - Lay.bottom() - BAR_H - 6), false)
		elif int(st.ice) > 0 and ice_lbl:
			UiKit.tip(ui, "tip_ice", "Junte peças ao lado do gelo para quebrá-lo.", ice_lbl.get_global_rect().get_center() + Vector2(0, 30), true)
		elif int(st.collect) > 0 and collect_lbl:
			UiKit.tip(ui, "tip_bolota", "Leve as bolotas até o fundo do tabuleiro.", collect_lbl.get_global_rect().get_center() + Vector2(0, 30), true)
		elif int(st.tochas) > 0:
			UiKit.tip(ui, "tip_tocha", "Junte peças ao lado das tochas. Com todas acesas, elas atiram fogo!", ui.get_meta("tocha_chip").get_global_rect().get_center() + Vector2(0, 30), true)
		elif int(st.cipos) > 0:
			if int(st.esporos) == 0:
				UiKit.tip(ui, "tip_cipo", "Corte os cipós juntando peças ao lado. Se nenhum for cortado, eles crescem.", ui.get_meta("cipo_chip").get_global_rect().get_center() + Vector2(0, 30), true)
		elif bool(st.hard):
			UiKit.tip(ui, "tip_moves", "Aqui as jogadas são contadas.", Vector2(700, Lay.top() + 100), true)
		elif int(enemy.get("every", 0)) > 0 and countdown <= 1 and not enemy.get("dead", false):
			UiKit.tip(ui, "tip_intent", "O número conta os turnos até o ataque.", Vector2(76, Lay.top() + FOE_Y + FOE_H), true)


## Os efeitos que ainda vão tirar saúde, no inimigo e em Arch: ícone com o número e o pedaço da barra que some.
func _mostra_estados(dead: bool) -> void:
	var li := []
	enemy_bar.previsto = []
	if not dead:
		if burn > 0 or int(laco[1]) > 0:
			var q := _dano_fogo()
			li.append({"id": "fogo", "art": "it_brasa", "txt": ("%d/%d  -%d" % [burn, GameData.carga_max("fogo"), int(q)]) if burn > 0 else "-%d ×%d" % [int(q), int(laco[1])], "cor": Color("ff8a3a")})
			enemy_bar.previsto = [[q, Color("ff9a2a"), 1]]
		if frost > 0:
			li.append({"id": "gelo", "art": "it_gelo_eterno", "txt": "%d/%d" % [frost, _frost_need()], "cor": Color("8fd8ff")})
		if raios > 0:
			li.append({"id": "raio", "art": "it_cristal", "txt": "%d/%d" % [raios, GameData.carga_max("raio")], "cor": Color("ffe85a")})
		if marca_t > 0:
			li.append({"id": "marca", "art": "ui_pata", "txt": "+15%", "cor": Color("6ae8ff")})
		if int(enemy.get("couraca", 0)) > 0:
			li.append({"id": "couraca", "art": "ui_gelo", "txt": "x%d" % int(enemy["couraca"]), "cor": Color("cfeaff")})
	est_foe.define(li)
	est_foe.custom_minimum_size = Vector2(minf(400.0 if not duo else 190.0, est_foe.largura()), 34)
	if duo and duo.atual != duo.alvo:
		return      # o que vai entrar em Arch é somado uma vez só, com o alvo
	var la := []
	hp_bar.previsto = []
	if cav and cav.bencao > 0:
		la.append({"id": "bencao", "art": "ui_oracao", "txt": "×%d" % cav.bencao, "cor": Color("ffd98a")})
	if poison > 0:
		var q := _dano_veneno()
		la.append({"id": "veneno", "art": "it_fungo", "txt": "-%d ×%d" % [int(q), poison], "cor": Color("9be36a")})
		hp_bar.previsto.append([minf(q * poison, GameData.hp), Color("8adf3a"), poison])
	# o próximo golpe já descontado do escudo, quando é na próxima jogada
	if duo and duo.seta or not duo and not dead and hooks and int(enemy.every) > 0 and countdown <= 1 and _golpe < 0 and not hooks.oculto() and not hooks.dormindo():
		var g: float = duo.golpe_previsto() if duo else _golpe_liquido()
		if g > 0.5:
			hp_bar.previsto.append([g, Color("ff4a3a"), 1])
			la.append({"id": "golpe", "art": "ui_espada", "txt": "-%d" % int(round(g)), "cor": Color("ff7a6a")})
	est_arch.define(la)
	est_arch.custom_minimum_size = Vector2(minf((172.0 if lobo_btn else 320.0) - (20.0 if cav else 0.0), est_arch.largura()), 34)


## Quanto o próximo golpe tira da saúde, com o escudo e a capa de agora.
func _golpe_liquido() -> float:
	if cav and cav.bencao > 0:
		return 0.0
	var d: float = hooks.attack_damage()
	if GameData.wears("capa_mar"):
		d = roundf(d * 0.9)
	if GameData.wears("capa_neve") and str(enemy.get("resiste", "")) == "gelo":
		d = roundf(d * 0.85)
	return maxf(0.0, d - minf(block * (0.5 if hooks.fura_escudo() else 1.0), d))


func _dano_veneno() -> float:
	return maxf(1.0, roundf(GameData.max_hp() * 0.03)) * (GameData.DESP_MULT if desp_t > 0 else 1.0)


func _dano_fogo() -> float:
	return roundf((burn * GameData.brasa_dmg() * _elem("fogo") + (float(laco[0]) if int(laco[1]) > 0 else 0.0)) * (GameData.DESP_MULT if desp_t > 0 else 1.0))


## Tudo o que mexe no dano de um elemento: fraqueza do bicho, Arco de Cristal e a postura elemental do lobo.
func _elem(el: String) -> float:
	return GameData.elem_mult(enemy, el) * (1.3 if GameData.wears("arco_cristal") else 1.0) * (1.05 if postura() == "elemental" else 1.0)


func magico() -> bool:
	return str(enemy.get("tipo", "fisico")) == "magico"


## Postura do Lobo da Serra nesta luta ("" = o lobo não está aqui ou ainda não aprendeu).
func postura() -> String:
	return GameData.postura_ativa() if lobo != null else ""


func _to_fx(screen_pos: Vector2) -> Vector2:
	return fx.to_local(screen_pos)


func _ctrl_pos(c: Control) -> Vector2:
	return _to_fx(c.get_global_rect().get_center())


func _board_top() -> Vector2:
	var bs: Vector2 = board.board_size()
	return fx.to_local(board.to_global(Vector2(bs.x * 0.5, 60)))


func _enemy_hit_pos() -> Vector2:
	var b := 1.1 if enemy.get("boss", false) else 1.0
	return fx.to_local(enemy_node.global_position + Vector2(-20, -90 * b) * ACTOR_S) if enemy_node else fx.to_local(ENEMY_POS)


func _hero_pos() -> Vector2:
	return fx.to_local(hero.global_position + Vector2(0, -110) * ACTOR_S)


# ---------------- efeitos de tela ----------------
# Câmera com "trauma" (deslocamento = max_px * trauma², decai linear), empurrão direcional,
# soco de zoom e controle único do tempo (hitstop / câmera lenta). Roda pelo sinal
# process_frame da árvore com tempo REAL, para o tremor continuar durante o hitstop.

func _setup_juice() -> void:
	_noise = FastNoiseLite.new()
	_noise.frequency = 1.0
	_noise.seed = randi()
	var el := CanvasLayer.new()
	el.layer = 9
	add_child(el)
	edge = CombatFx.EdgeFlash.new()
	el.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intent = CombatFx.Intent.new()
	world.add_child(intent)
	_last_tick_us = Time.get_ticks_usec()
	get_tree().process_frame.connect(_tick_clock)
	board.juice.connect(_on_juice)


## Compatível com o código antigo: `a` em pixels (0–30) vira trauma.
func add_shake(a: float, dir := Vector2.ZERO) -> void:
	add_trauma(clampf(a / 32.0, 0.0, 0.8), dir)


func add_trauma(tr: float, dir := Vector2.ZERO) -> void:
	if not bool(GameData.settings.shake) or tr <= 0.0:
		return
	trauma = minf(1.0, trauma + tr)
	if dir.length() > 0.01:
		_kick += dir.normalized() * 34.0 * tr


func zoom_punch(z: float, focus: Vector2) -> void:
	if z <= 0.0 or not bool(GameData.settings.shake):
		return
	if z >= _zoom:
		_zoom_focus = focus
	_zoom = minf(0.12, maxf(_zoom, z) + z * 0.25)


func hitstop(d: float) -> void:
	if d <= 0.0:
		return
	var ms := Time.get_ticks_msec() + int(d * 1000.0 / maxf(1.0, GameData.base_time_scale))
	hitstop_until = maxi(hitstop_until, ms)


func slowmo(d: float, sc: float) -> void:
	var ms := Time.get_ticks_msec() + int(d * 1000.0 / maxf(1.0, GameData.base_time_scale))
	if ms > _slow_until:
		_slow_until = ms
		_slow_scale = sc


func screen_flash(c: Color, a: float) -> void:
	if not bool(GameData.settings.flashes):
		a *= 0.25
	flash_rect.color = Color(c, a)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.35)


func edge_flash(c: Color, a: float, hold := 0.0) -> void:
	if edge == null:
		return
	if not bool(GameData.settings.flashes):
		a *= 0.35
	edge.pulse(c, a, hold)


func _tick_clock() -> void:
	var now_us := Time.get_ticks_usec()
	var rdt := clampf((now_us - _last_tick_us) / 1000000.0, 0.0, 0.1)
	_last_tick_us = now_us
	if not is_inside_tree():
		return
	var base := GameData.base_time_scale
	if get_tree().paused:
		Engine.time_scale = base
		return
	# tempo: hitstop > câmera lenta > normal
	var now := Time.get_ticks_msec()
	var f := 1.0
	if now < hitstop_until:
		f = 0.06
	elif now < _slow_until:
		f = _slow_scale
	Engine.time_scale = base * f
	# câmera
	var rt := rdt * maxf(1.0, base)
	_cam_t += rt
	trauma = maxf(0.0, trauma - 1.5 * rt)
	_kick = _kick * exp(-11.0 * rt)
	_zoom = _zoom * exp(-5.0 * rt)
	_zoom_hold = move_toward(_zoom_hold, _zoom_hold_target, rt * 0.5)
	var t2 := trauma * trauma
	var off := _kick
	var rot := 0.0
	if t2 > 0.0005:
		off += Vector2(_noise.get_noise_2d(_cam_t * 22.0, 0.0), _noise.get_noise_2d(_cam_t * 22.0, 77.0)) * 1.6 * 28.0 * t2
		rot = _noise.get_noise_2d(_cam_t * 18.0, 155.0) * 1.6 * 0.026 * t2
	var s := 1.0 + _zoom + _zoom_hold
	if s - 1.0 < 0.0005 and off.length() < 0.05 and absf(rot) < 0.0001:
		world.transform = Transform2D.IDENTITY
		return
	var focus := _zoom_focus if _zoom_hold < 0.001 else _zoom_hold_focus
	world.transform = Transform2D(rot, Vector2(s, s), 0.0, focus - focus.rotated(rot) * s + off)


## Evento da tabela de intensidade vindo do tabuleiro.
func _on_juice(ev: String, level: int, pos: Vector2, dir: Vector2) -> void:
	var j := Juice.ev(ev, level)
	Vibra.ev(ev, level)
	hitstop(float(j["hitstop"]))
	add_trauma(float(j["trauma"]), dir)
	zoom_punch(float(j["zoom"]), pos)
	var fl := float(j["flash"])
	if fl > 0.0:
		if ev == "cascade":
			var cols := [Color.WHITE, Color.WHITE, Color("bff0ff"), Color("ffe58a"), Color("ffb347"), Color("ff7ad9"), Color("c08cff"), Color("ff5a5a")]
			edge_flash(cols[mini(level, cols.size() - 1)], fl * 3.0)
		elif ev == "combo" or ev == "mega" or ev == "cross3":
			screen_flash(Color(1, 0.9, 0.6), fl)
			edge_flash(Color(1, 0.8, 0.4), fl * 2.5)
		else:
			screen_flash(Color(1, 0.97, 0.88), fl * 0.8)
			edge_flash(Color(1, 0.95, 0.8), fl * 2.0)


func _process(delta: float) -> void:
	if intro_done and not ended:
		game_time += delta
	if _fila != "" and intro_done and not board.busy and not board.locked and not enemy.get("dead", false):
		var f := _fila
		_fila = ""
		if not ended:
			match f:
				"arco": _on_skill()
				"lobo": _on_lobo()
				"cavaleiro": cav.toque()
				"despertar": _on_despertar()
		_update_ui()
	var robo := GameData.args.has("robo") and get_tree().root.find_children("*", "CanvasLayer", true, false).filter(func(c): return c.layer >= 30 and c.layer < 100 and c.visible).is_empty()
	if (GameData.autotest or robo) and not _demo and intro_done and not ended and not board.busy and not board.locked:
		auto_t += delta
		if auto_t > (1.3 if robo else 0.2) + (3.5 if robo and board.demo_on else 0.0):
			auto_t = 0.0
			if desp_bar and desp_bar.pronto() and countdown >= 2 and not enemy.get("dead", false):
				_on_despertar()
			elif lobo_btn and lobo_meter >= CHEIO and not enemy.get("dead", false):
				_on_lobo()
			elif cav and not enemy.get("dead", false) and cav.robo_usa():
				cav.toque()
			elif skill_btn.ready_to_fire():
				_on_skill()
			else:
				board.auto_move()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		toggle_pause()


func _exit_tree() -> void:
	Engine.time_scale = GameData.base_time_scale


# ---------------- tabuleiro → combate ----------------

func _kind_value(kind: int) -> float:
	match kind:
		0: return GameData.arrow_dmg()
		1: return GameData.shield_val()
		2: return GameData.herb_val()
		3: return GameData.feather_charge()
		4: return GameData.ouro_peca(n)
		5: return GameData.paw_charge()
		6: return 1.0
	return 0.0


func _kind_target(kind: int) -> Vector2:
	match kind:
		0: return _enemy_hit_pos()
		1: return _ctrl_pos(shield_icon)
		2: return _ctrl_pos(hp_bar)
		3: return _ctrl_pos(skill_btn)
		4: return _ctrl_pos(coin_icon)
		5: return _ctrl_pos(lobo_btn) if lobo_btn else _hero_pos()
		6: return cav.topo() if cav else _hero_pos()
	return Vector2.ZERO


var _carga_cav := 0.0


func _on_cleared(entries: Array) -> void:
	var by_kind := {}
	for e in entries:
		if not by_kind.has(e.kind):
			by_kind[e.kind] = []
		by_kind[e.kind].append(e)
	var cap: int = ORB_CAP[clampi(int(GameData.settings.fx_quality), 0, 3)]
	for kind in by_kind:
		var list: Array = by_kind[kind]
		var total := 0.0
		var n_crit := 0
		for e in list:
			total += _kind_value(kind) * float(e.mult)
			if bool(e.get("crit", false)):
				n_crit += 1
		var n_orbs := mini(list.size(), cap)
		if kind == GameData.CAVALEIRO:
			# peças levadas por especiais carregam o círculo mais depressa
			_carga_cav = GameData.cav_carga() * (list.size() + 0.7 * n_crit) / n_orbs
		var per := total / n_orbs
		var col: Color = GameData.KIND_COLORS[kind]
		if kind == 3:
			penas_move += list.size()
		elif kind == 1:
			escudos_move += list.size()
		if kind == 0:
			arrows_move += list.size()
			_hero_shoot(minf(1.0, list.size() / 8.0))
		elif _despertar and kind <= 5:
			var ouro := GameData.arrow_dmg() * list.size() * 0.9
			in_flight += 1
			_hero_shoot(0.8)
			fx.orb(list[0].pos, _enemy_hit_pos(), Color("ffe27a"), 0.08, 0.36, _land.bind(0, ouro, true), 1, 14.0)
			if cena100:
				cena100.tiro_desperto(list[0].pos)
		var plan := []
		for i in n_orbs:
			var e: Dictionary = list[int(i * list.size() / float(n_orbs))]
			in_flight += 1
			var dur := randf_range(0.42, 0.6)
			var style := 1 if kind == 0 else 0
			var delay := float(e.delay) + 0.12 + i * 0.035
			if kind == 0 and desp_t > 0:
				col = Color("ffd45a")       # desperto: flechas de luz
			var crit: bool = kind == 0 and n_crit * 2 >= list.size() and bool(e.get("crit", false))
			if kind == GameData.CAVALEIRO:
				fx.orb(e.pos, _kind_target(kind), col.lightened(0.35), delay, dur, _land_cav.bind(per, _carga_cav, bool(e.get("crit", false))), 0, 12.0)
				continue
			fx.orb(e.pos, _kind_target(kind), col.lightened(0.25), delay, dur, _land.bind(kind, per, crit), style, 16.0 if kind == 0 and desp_t > 0 else 11.0)
			if kind == 0:
				plan.append(delay + dur)
		if kind == 0:
			_plan_final_blow(plan, per)


## Peggle: se uma das flechas desta jogada vai ser letal, a câmera desacelera e
## aproxima um instante antes de ela chegar.
func _plan_final_blow(arrivals: Array, per: float) -> void:
	if enemy.is_empty() or enemy.get("dead", false) or _final_armed or (_enemy_id == "sombra_final" and not _despertar):
		return
	arrivals.sort()
	var hp_left := float(enemy.hp_cur) - _incoming
	_incoming += per * arrivals.size()
	for t in arrivals:
		hp_left -= per
		if hp_left <= 0.0:
			_final_armed = true
			var tw := create_tween()
			tw.tween_interval(maxf(0.0, float(t) - 0.16))
			tw.tween_callback(_final_approach)
			return


func _final_approach() -> void:
	if enemy.is_empty() or enemy.get("dead", false):
		return
	var boss: bool = enemy.get("boss", false)
	slowmo(0.45 if boss else 0.3, 0.3)
	_zoom_hold_focus = _enemy_hit_pos()
	_zoom_hold_target = 0.07 if boss else 0.045
	edge_flash(Color(1, 0.85, 0.5), 0.35, 0.15)
	Sfx.play("drum", 1.0 if boss else 1.2, -2.0)
	if enemy_node and enemy_node.has_method("anticipate"):
		enemy_node.anticipate(false)


func _hero_shoot(strength := 0.5) -> void:
	if hero.has_method("shoot_pose"):
		hero.shoot_pose(strength)
	else:
		var tw := hero.create_tween()
		tw.tween_property(hero, "pull", 1.0, 0.1)
		tw.tween_property(hero, "pull", 0.0, 0.08)
	if hero.has_method("look_at_point") and enemy_node:
		hero.look_at_point(enemy_node.global_position)
	Sfx.play("arrow", randf_range(0.9, 1.15), -4.0, 0.05)


func _land_cav(partes: float, carga: float, crit: bool) -> void:
	in_flight = maxi(0, in_flight - 1)
	if cav:
		cav.peca(partes, carga, crit)
	_update_ui()


func _land(kind: int, v: float, crit := false) -> void:
	in_flight = maxi(0, in_flight - 1)
	match kind:
		0:
			_incoming = maxf(0.0, _incoming - v)
			_damage_enemy(v * (1.5 if _despertar else 1.0), false, crit)
		1:
			block = minf(block + v, GameData.max_hp() * 0.75)
			var p := _ctrl_pos(shield_icon)
			fx.sparks(p, Color("8fc0ff"), 4, 420, 0.25)
			_agg_text("shield", p + Vector2(60, -10), v, Color("a9cdff"), 26)
			shield_icon.bump()
			Sfx.play("shield", randf_range(0.95, 1.1), -6.0, 0.05)
		2:
			var mh := GameData.max_hp()
			var before := GameData.hp
			GameData.hp = minf(mh, GameData.hp + v)
			var p := _ctrl_pos(hp_bar)
			fx.sparkles(p + Vector2(randf_range(-120, 120), 0), Color("7dff8f"), 4, 20)
			if GameData.hp > before + 0.05:
				_agg_text("heal", p + Vector2(0, -34), GameData.hp - before, Color("7dff8f"), 26)
			Sfx.play("heal", randf_range(0.95, 1.1), -8.0, 0.08)
		3:
			if not Unlocks.has("disparo"):
				_update_ui()
				return
			var was_ready: bool = meter >= CHEIO
			var antes := meter
			meter = minf(2.0, meter + v)
			if meter >= CHEIO and meter < 1.0:
				meter = 1.0
			if antes < 1.0 and meter > 1.0 and not was_ready:
				pass
			elif antes >= 1.0 and int(antes * 4.0) != int(meter * 4.0):
				fx.text(_ctrl_pos(skill_btn) + Vector2(0, -100), tr("Reserva +%d%%") % int(round((meter - 1.0) * 100)), Color("c9a6ff"), 24, 0.9, Vector2(0, -50), 0.6)
			fx.sparkles(_ctrl_pos(skill_btn), Color("c9a6ff"), 3, 40)
			Sfx.play("sparkle", 1.0 + meter * 0.8, -10.0, 0.05)
			if not was_ready and meter >= CHEIO:
				fx.text(_ctrl_pos(skill_btn) + Vector2(0, -110), "Disparo Certeiro pronto!", Color("f2c94c"), 30, 1.4, Vector2(0, -70), 1.0, 0.0, Color(0.9, 0.7, 0.2, 0.35))
				fx.ring(_ctrl_pos(skill_btn), Color("f2c94c"), 120, 10, 0.5)
				fx.converge(_ctrl_pos(skill_btn), Color("f2c94c"), 14, 160, 0.4, 6.0)
				Sfx.play("fanfare", 1.2, -4.0)
		4:
			coin_acc += v
			var add := int(coin_acc)
			coin_acc -= add
			coins_gained += add
			coin_icon.bump()
			Sfx.play("coin", randf_range(1.0, 1.2), -9.0, 0.04)
		5:
			if lobo_btn:
				var pronto_antes := lobo_meter >= CHEIO
				lobo_meter = minf(1.0, lobo_meter + v * (2.0 if desp_t > 0 and GameData.pet >= 5 else 1.0))
				if lobo_meter >= CHEIO:
					lobo_meter = 1.0
				fx.sparkles(_ctrl_pos(lobo_btn), Color("f0c08a"), 3, 36)
				Sfx.play("sparkle", 0.8 + lobo_meter * 0.6, -11.0, 0.05)
				if not pronto_antes and lobo_meter >= CHEIO:
					fx.text(_ctrl_pos(lobo_btn) + Vector2(0, -100), "O lobo está pronto!", Color("ffd39a"), 28, 1.4, Vector2(0, -60), 1.0)
					fx.ring(_ctrl_pos(lobo_btn), Color("ffcf8a"), 110, 10, 0.5)
					if lobo:
						lobo.celebrate(true)
					Sfx.play("roar", 1.6, -8.0)
	_update_ui()


## Número agregado: golpes que chegam juntos somam num número só que cresce e "tica".
func _agg_text(key: String, pos: Vector2, v: float, col: Color, size: int, crit := false) -> void:
	var a: Dictionary = _aggs.get(key, {})
	var now := Time.get_ticks_msec()
	var window := int(450.0 / maxf(1.0, GameData.base_time_scale))
	if not a.is_empty() and now - int(a["t"]) < window and fx.text_alive(a["p"]):
		a["v"] = float(a["v"]) + v
		a["t"] = now
		a["n"] = int(a["n"]) + 1
		var p: Dictionary = a["p"]
		var n: int = a["n"]
		if crit and not bool(a["crit"]):
			a["crit"] = true
		var is_crit: bool = a["crit"]
		var shown := maxi(1, int(round(float(a["v"]))))
		var pre := "+" if key != "dmg" else ""
		p["txt"] = pre + str(shown) + ("!" if is_crit else "")
		p["sz"] = mini(int(size * (1.5 if is_crit else 1.0)) + mini(n, 12) * 2, 96)
		p["color"] = Color("ffcf3a") if is_crit else col
		if is_crit:
			p["glowc"] = Color(1, 0.7, 0.15, 0.35)
		fx.retext(p, p["txt"], 0.35 if not is_crit else 0.55, 0.55)
		p["vel"] = Vector2(0, -30)
		return
	var txt := ("+" if key != "dmg" else "") + str(maxi(1, int(round(v)))) + ("!" if crit else "")
	var c := Color("ffcf3a") if crit else col
	var sz := int(size * (1.5 if crit else 1.0))
	var rot := randf_range(-0.14, 0.14) if crit else randf_range(-0.04, 0.04)
	var tp: Dictionary = fx.text(pos, txt, c, sz, 1.0, Vector2(randf_range(-20, 20), -80), 1.0, rot, Color(1, 0.7, 0.15, 0.35) if crit else Color(0, 0, 0, 0))
	_aggs[key] = {"p": tp, "v": v, "t": now, "n": 1, "crit": crit}


func _damage_enemy(v: float, big: bool, crit := false, puro := false) -> void:
	if enemy.is_empty():
		return
	if enemy.get("dead", false):
		# flechas que chegam depois do golpe final viram "EXCESSO" (só visual)
		if Time.get_ticks_msec() - _killed_at < int(1500.0 / maxf(1.0, GameData.base_time_scale)):
			_overkill += v
			_show_overkill()
		return
	if hooks and not puro:
		v = hooks.filter_damage(v, big, crit)
	if desp_t > 0:
		v *= GameData.DESP_MULT
	if marca_t > 0:
		v *= 1.15
	if cav and cav.bencao > 0:
		v *= GameData.BENCAO_DANO
	if not big and not crit and not puro:
		flechas_dano += v
	var before := float(enemy.hp_cur)
	enemy.hp_cur = maxf(0.0, before - v)
	if _enemy_id == "sombra" and enemy.hp_cur < 1.0:
		# a Sombra não cai: a cena continua quando a jogada terminar
		enemy.hp_cur = 1.0
		if _cena50 == 0:
			_cena50 = 1
	if _enemy_id == "sombra_final" and not _despertar and enemy.hp_cur < 1.0:
		# fase 100: nada derruba a Sombra antes do Golpe do Inverno e do sacrifício de Bram
		enemy.hp_cur = 1.0
	total_damage += v
	enemy_bar.set_value(enemy.hp_cur)
	var lethal: bool = enemy.hp_cur <= 0.0
	var base := _enemy_hit_pos()
	var p := base + Vector2(randf_range(-40, 40), randf_range(-30, 30))
	var dir := Vector2(1, -0.15)
	var ev := "skill" if big else ("crit" if crit else "hit")
	var j := Juice.ev(ev)
	var k := float(j["parts"])
	# número
	if big:
		fx.text(base + Vector2(0, -90), str(maxi(1, int(round(v)))) + "!", Color("ffd84a"), 96, 1.6, Vector2(0, -60), 1.4, randf_range(-0.08, 0.08), Color(1, 0.6, 0.9, 0.45))
	else:
		_agg_text("dmg", base + Vector2(0, -70), v, Color("fff1d6"), 34, crit)
	# partículas (família: estrelas, poeira e penas — nada de sangue)
	var deb: Color = ENEMY_DEBRIS.get(_enemy_id, Color("d9c7a8"))
	fx.sparks(p, Color(1, 0.95, 0.75), 5 * k, 480, 0.25, -dir, 0.9)
	match _enemy_id:
		"corvo", "gaivota":
			fx.feathers(p, deb.lightened(0.15), 2 * k, 190, 10, 1.0)
		"alvo", "alvo_movel":
			fx.feathers(p, Color("ecc65e"), 3 * k, 240, 8, 0.8)
		_:
			fx.dust(p, 2 * k, 46, 20, 0.45, Color(deb.lightened(0.4), 0.75), 50)
	fx.glow_flash(p, Color(1, 0.95, 0.8, 0.8), 34 * k, 0.12)
	if crit:
		fx.sparkles(p, Color(1, 0.85, 0.3), 4, 40, 0.5)
	# reação do alvo. Na fase 50 nada encosta: a flecha passa direto e a Sombra só ondula
	if _atravessa and _enemy_id == "sombra":
		fx.orb(p, p + Vector2(520, randf_range(-90, 60)), Color(1, 0.95, 0.8, 0.7), 0.0, 0.28, Callable(), 1, 10.0, 0.0)
		var tw_s := enemy_node.create_tween()
		tw_s.tween_property(enemy_node, "modulate:a", 0.55, 0.05)
		tw_s.tween_property(enemy_node, "modulate:a", 1.0, 0.25)
	else:
		_actor_hit(enemy_node, 1.0 if big else (0.6 if crit else 0.32))
	# som em camadas
	if big:
		Sfx.play("bighit", 0.9, 0.0)
		Sfx.impact(1.0, 0.85, 0.0)
	elif crit:
		Sfx.play("crit", randf_range(0.95, 1.08), -5.0, 0.06)
		Sfx.impact(0.55, 1.0)
	else:
		Sfx.play("hit", randf_range(0.9, 1.15), -6.0, 0.035)
		Sfx.impact(0.25, 1.1, 0.05)
	if not lethal:
		hitstop(float(j["hitstop"]))
	add_trauma(float(j["trauma"]), dir)
	zoom_punch(float(j["zoom"]), base)
	if lethal:
		_overkill = maxf(0.0, v - before)
		_enemy_defeated()
		if _overkill >= 1.0:
			_show_overkill()
	elif hooks:
		hooks.on_enemy_damaged(v, big, crit)


func _show_overkill() -> void:
	var p := _enemy_hit_pos() + Vector2(10, -30)
	var txt := tr("EXCESSO +%d") % maxi(1, int(round(_overkill)))
	if fx.text_alive(_overkill_txt):
		fx.retext(_overkill_txt, txt, 0.45, 0.6)
		_overkill_txt["sz"] = mini(int(_overkill_txt["sz"]) + 1, 52)
	else:
		_overkill_txt = fx.text(p, txt, Color("ff9a3a"), 38, 1.4, Vector2(0, -40), 1.2, -0.06, Color(1, 0.4, 0.1, 0.4))
		Sfx.play("overkill", 1.0, -4.0, 0.3)


func _set_flash(v: float, node: CanvasItem, col: Color) -> void:
	Flash.apply(node, v, col)


func _flash_node(node: CanvasItem, col: Color, amount: float, dur: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var tw := node.create_tween()
	tw.tween_method(_set_flash.bind(node, col), amount, 0.0, dur).set_ease(Tween.EASE_IN)


## strength 0..1. Flash branco real (shader) + reação do ator.
func _actor_hit(a: Node2D, strength = 0.4) -> void:
	if a == null or not is_instance_valid(a):
		return
	var s := 1.0 if typeof(strength) == TYPE_BOOL and strength else (0.4 if typeof(strength) == TYPE_BOOL else float(strength))
	_flash_node(a, Color(1, 0.96, 0.86) if a != hero else Color(1, 0.4, 0.34), 0.42 + 0.38 * s, 0.08 + 0.08 * s)
	if a.has_method("hurt"):
		a.hurt(s)
		return
	var tw2 := a.create_tween()
	a.squash = Vector2(1.0 + 0.2 * s, 1.0 - 0.2 * s)
	tw2.tween_property(a, "squash", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _on_group(shape: String, kind: int, center: Vector2, count: int, combo: int) -> void:
	var col: Color = GameData.KIND_COLORS[kind]
	var light := col.lightened(0.35)
	match shape:
		"4":
			fx.text(center + Vector2(0, -20), "Perfurante!", light, 32, 0.75, Vector2(0, -60), 0.7, -0.05, Color(col, 0.3))
		"L":
			fx.text(center + Vector2(0, -20), "Explosiva!", Color(1, 0.8, 0.45), 36, 0.8, Vector2(0, -60), 0.9, 0.05, Color(1, 0.6, 0.2, 0.35))
		"5":
			fx.text(center + Vector2(0, -20), "Peça de cores!", Color("fff0b0"), 42, 1.0, Vector2(0, -50), 1.1, -0.04, Color(1, 0.8, 1.0, 0.4))
			fx.sparkles(center, Color("ffd9f0"), 14, 90, 0.9)
		"Q":
			brilhos.quadrado(center, kind)
			var com_lobo := lobo != null and kind in [0, GameData.PATA]
			fx.text(Vector2(clampf(center.x, 230.0, 670.0) if com_lobo else center.x, center.y - 20), "Quadrado! O lobo ataca!" if com_lobo else "Quadrado!", light, 32, 0.9, Vector2(0, -60), 0.8, 0.0, Color(col, 0.35))
			if com_lobo:
				_bote_lobo()
		"cor":
			fx.text(center + Vector2(0, -20), tr("Todas as %s!") % tr(PLURAL[mini(kind, PLURAL.size() - 1)]), light, 42, 0.95, Vector2(0, -50), 1.1, -0.04, Color(col, 0.4))
		_:
			if shape.begins_with("combo:"):
				fx.text(center + Vector2(0, -20), shape.substr(6), Color(1, 0.9, 0.5), 54, 1.3, Vector2(0, -40), 1.2, 0.0, Color(1, 0.6, 0.2, 0.45))


func _on_cascade(c: int) -> void:
	best_combo = maxi(best_combo, c)
	combo_move = maxi(combo_move, c)
	if c < 3:
		return
	var word: String = PRAISE[mini(c, PRAISE.size() - 1)]
	var cols := [Color.WHITE, Color.WHITE, Color("bff0ff"), Color("ffe58a"), Color("ffb347"), Color("ff7ad9"), Color("c08cff"), Color("ff5a5a")]
	var col: Color = cols[mini(c, cols.size() - 1)]
	var txt := tr(word) if word != "" else tr("COMBO x%d") % c
	var rot := (0.06 if c % 2 == 0 else -0.06) * minf(1.0, c / 4.0)
	fx.text(_board_top() + Vector2(0, 10 + (c % 2) * 6), txt, col, 40 + mini(c, 8) * 5, 0.8, Vector2(0, -24), 1.0 + 0.1 * mini(c, 6), rot, Color(col, 0.18 + 0.04 * mini(c, 6)))
	if c >= 3:
		fx.sparkles(_board_top(), col, 6 + c * 2, 200)
	if c >= 4:
		Sfx.play("fanfare", 0.9 + 0.05 * c, -6.0)


func _on_move() -> void:
	_alvo_jogada = enemy
	turn_start_hp = GameData.hp
	moves_used += 1
	arrows_move = 0
	combo_move = 0
	penas_move = 0
	escudos_move = 0
	flechas_dano = 0.0
	_final_armed = false
	if moves_left > 0:
		moves_left -= 1
		_update_ui()
		if moves_panel:
			moves_panel.pivot_offset = moves_panel.size * 0.5
			var tw := moves_panel.create_tween()
			moves_panel.scale = Vector2(1.2, 1.2)
			tw.tween_property(moves_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		if moves_left <= 5 and moves_left > 0:
			Sfx.play("click", 0.7, -2.0)


func _on_ice(pos: Vector2, broken: bool) -> void:
	if broken and ice_icon:
		in_flight += 1
		fx.orb(pos, _ctrl_pos(ice_icon), Color("cfeaff"), 0.05, 0.5, _ice_landed, 0, 9.0)


func _ice_landed() -> void:
	in_flight = maxi(0, in_flight - 1)
	ice_icon.bump()
	_update_ui()
	if board.ice_left() == 0:
		fx.text(_ctrl_pos(ice_lbl) + Vector2(40, 40), "Todo o gelo quebrado!", Color("cfeaff"), 28, 1.3)
		Sfx.play("star", 1.1)


func _on_collect(pos: Vector2) -> void:
	in_flight += 1
	Sfx.play("star", 1.2, -4.0)
	fx.orb(pos, _ctrl_pos(collect_icon) if collect_icon else pos, Color("f2c037"), 0.05, 0.6, _collect_landed, 0, 14.0)


func _collect_landed() -> void:
	in_flight = maxi(0, in_flight - 1)
	collected += 1
	if collect_icon:
		collect_icon.bump()
		fx.sparkles(_ctrl_pos(collect_icon), Color("f2c037"), 6, 40)
	Sfx.play("coin", 0.8, -4.0)
	_update_ui()
	if collected >= int(st.collect):
		fx.text(_ctrl_pos(collect_lbl) + Vector2(40, 40), "Todas as bolotas!", UiKit.GOLD, 28, 1.3)


# ---------------- inimigos ----------------

func _spawn_enemy(i: int, animated: bool) -> void:
	wave = i
	var id: String = st.enemies[i]
	_enemy_id = id
	enemy = GameData.enemy_stats(id, n)
	countdown = int(enemy.every)
	burn = 0
	frost = 0
	raios = 0
	laco = [0.0, 0]
	marca_t = 0
	if reacoes:
		reacoes.limpa()
	if poderes:
		poderes.solta_corda()
	_incoming = 0.0
	_final_armed = false
	if enemy_node:
		enemy_node.queue_free()
	enemy_node = Actor.new()
	enemy_node.look = enemy.look
	enemy_node.big = 1.1 if enemy.get("boss", false) else 1.0
	enemy_node.scale = Vector2(ACTOR_S, ACTOR_S)
	# bote curto: herói e inimigo ficam mais perto um do outro no retrato
	enemy_node.attack_reach = maxf(60.0, (ENEMY_POS.x - HERO_POS.x) / (ACTOR_S * enemy_node.big) - 150.0)
	world.add_child(enemy_node)
	world.move_child(enemy_node, hero.get_index() + 1)
	enemy_bar.max_v = enemy.hp
	enemy_bar.set_value(enemy.hp, true)
	if animated:
		enemy_node.position = ENEMY_POS + Vector2(400, 0)
		var tw := enemy_node.create_tween()
		tw.tween_property(enemy_node, "position", ENEMY_POS, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_enemy_landed)
		Sfx.play("roar", randf_range(0.9, 1.2), -6.0)
		fx.text(_to_fx(ENEMY_POS + Vector2(0, -280) * ACTOR_S), tr(enemy.name) + "!", Color("ffcfa8"), 34, 1.2)
	else:
		enemy_node.position = ENEMY_POS
	_refresh_intent()
	_update_ui()


func _enemy_landed() -> void:
	fx.dust(_to_fx(ENEMY_POS), 8, 80, 30, 0.7)
	add_trauma(0.18, Vector2(-1, 0))
	Sfx.play("land", 0.7, -4.0)


## Ícone de intenção + pose de antecipação no turno anterior ao ataque.
func _refresh_intent() -> void:
	if duo and duo.seta and not duo.ocupado:
		duo.cada(_refresh_intent_um)
	else:
		_refresh_intent_um()


func _refresh_intent_um() -> void:
	if intent == null:
		return
	var alive: bool = not enemy.is_empty() and not enemy.get("dead", false) and int(enemy.get("every", 0)) > 0 and not ended
	var b := 1.1 if enemy.get("boss", false) else 1.0
	intent.big = b
	if enemy_node:
		intent.position = enemy_node.position + Vector2(-30, -250 * b - (40 if enemy.get("look", "") == "corvo" else 0)) * ACTOR_S
		var lim := Lay.top() + FOE_Y + FOE_H + 40.0
		# tela curta: sem espaço acima do inimigo, a placa do topo já mostra dano e turnos
		if lim - intent.position.y > 46.0:
			alive = false
		intent.position.y = maxf(intent.position.y, lim)
	var attacks: bool = not enemy.is_empty() and not enemy.get("dead", false) and int(enemy.get("every", 0)) > 0 and not ended
	var was: bool = intent.urgent
	var some: bool = hooks != null and (hooks.oculto() or hooks.dormindo())
	intent.set_state(int(_enemy_ability_preview()["dmg"]) if hooks else int(round(float(enemy.get("atk", 0)))), countdown, alive and not some and not duo)
	if enemy_node and enemy_node.has_method("anticipate"):
		enemy_node.anticipate(attacks and countdown <= 1 and not some)
	if intent.urgent and not was:
		Sfx.play("intent", 1.0, -4.0)
		fx.ring(fx.to_local(intent.global_position), Color(1, 0.35, 0.25), 80, 6, 0.35)


## Ainda há inimigo depois deste?
func _resta() -> bool:
	return duo.vivo(1 - duo.atual) if duo else wave + 1 < st.enemies.size()


func _enemy_defeated() -> void:
	enemy.dead = true
	_killed_at = Time.get_ticks_msec()
	var boss: bool = enemy.get("boss", false)
	var drop: String = enemy.drop
	var amt: int = hooks.on_enemy_defeated() if hooks else 1
	drops[drop] = int(drops.get(drop, 0)) + amt
	var extra: Dictionary = enemy.get("extra", {})
	for k in extra:
		drops[k] = int(drops.get(k, 0)) + int(extra[k])
	if poderes:
		poderes.solta_corda()
	var p := _enemy_hit_pos()
	var j := Juice.ev("boss" if boss else "kill")
	Vibra.ev("boss" if boss else "kill")
	var k := float(j["parts"])
	# Peggle: congela, câmera lenta e zoom no golpe final
	hitstop(float(j["hitstop"]))
	slowmo(0.7 if boss else 0.45, 0.32)
	add_trauma(float(j["trauma"]), Vector2(1, -0.2))
	zoom_punch(float(j["zoom"]), p)
	_zoom_hold_focus = p
	_zoom_hold_target = 0.06 if boss else 0.035
	var tw_z := create_tween()
	tw_z.tween_interval(0.5 if boss else 0.3)
	tw_z.tween_callback(_release_zoom_hold)
	edge_flash(Color(1, 0.9, 0.6), float(j["flash"]) * 2.5, 0.1)
	screen_flash(Color(1, 0.95, 0.8), float(j["flash"]))
	_flash_node(enemy_node, Color.WHITE, 1.0, 0.35)
	var deb: Color = ENEMY_DEBRIS.get(_enemy_id, Color("d9c7a8"))
	fx.glow_flash(p, Color(1, 0.92, 0.7), 130 * k, 0.24)
	fx.ring(p, Color("ffe2a0"), 250 if boss else 200, 16, 0.42)
	fx.onda(p, 330.0 if boss else 250.0, 0.42)
	fx.sparkles(p, Color("ffe08a"), 16 * k, 120, 1.0)
	fx.shards(p, deb, 14 * k, 520, 11, 0.8)
	fx.feathers(p, deb.lightened(0.2), 6 * k, 280, 12, 1.5)
	fx.sparks(p, Color(1, 0.95, 0.7), 20 * k, 800, 0.45)
	fx.dust(_to_fx(ENEMY_POS), 10 * k, 120, 34, 0.9)
	var luto := n == 100     # a Sombra cai, mas Bram também caiu: ninguém comemora
	var sobrio: bool = n in GameData.SEM_FESTA       # vitórias que a história não comemora
	if not luto:
		fx.text(p + Vector2(0, -130), GameData.FIM_TXT.get(n, "EXPULSO!" if boss else "Derrotado!") if not _resta() else "Derrotado!", Color("ffe08a"), 60 if boss else 48, 1.6, Vector2(0, -40), 1.3, -0.05, Color(1, 0.75, 0.2, 0.4))
	fx.text(p + Vector2(0, 40), "+%d %s" % [amt, tr(GameData.MATERIALS[drop].name)], GameData.MATERIALS[drop].color.lightened(0.3), 26, 1.6, Vector2(0, -30), 0.5)
	Sfx.play("bighit", 0.8)
	Sfx.play("drum", 0.9, -2.0)
	if not luto:
		Sfx.play("fanfare", 1.0, -2.0)
	var ouro := GameData.ouro_inimigo(n, boss)
	var bolsas := 8 if not boss else 16
	for i in bolsas:
		in_flight += 1
		fx.orb(p, _ctrl_pos(coin_icon), Color("f2c037"), 0.35 + i * 0.05, 0.6, _bonus_coin.bind(i, ouro / bolsas + (1 if i < ouro % bolsas else 0)), 0, 10.0)
	_refresh_intent()
	var en := enemy_node
	var used_actor := false
	if GameData.FIM_TXT.has(n) and not _resta():
		# Íris, Teodor e Bram não fogem: param de lutar e a conversa vem depois
		_rende(en)
		used_actor = true
	elif en.has_method("defeat"):
		var d = en.defeat(boss)
		used_actor = d != null
	if not used_actor:
		var tw := en.create_tween()
		if boss:
			en.face = -1.0
			tw.tween_interval(0.4)
			tw.tween_property(en, "position", en.position + Vector2(600, 30), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			en.squash = Vector2(0.8, 1.25)
			tw.tween_property(en, "squash", Vector2(1.35, 0.2), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(en, "modulate:a", 0.0, 0.35)
			tw.tween_callback(_poof.bind(p))
	if luto:
		_luto()
	elif sobrio and not _resta():
		hero.mood = -0.6
		hero.look_at_point(enemy_node.global_position)
	elif hero.has_method("celebrate") and not _resta():
		var twc := create_tween()
		twc.tween_interval(0.5)
		twc.tween_callback(hero.celebrate)
		if cav:
			twc.tween_callback(cav.ator.celebrate)
	_update_ui()
	if duo and _resta():
		duo.caiu()
	elif not duo and _resta():
		var tw2 := create_tween()
		tw2.tween_interval(0.9)
		tw2.tween_callback(_spawn_enemy.bind(wave + 1, true))
	else:
		victory_pending = true


## Quem para de lutar sem fugir: sente o golpe, baixa a guarda e fica.
func _rende(en: Node2D) -> void:
	en.hurt(1.0)
	en.anticipate(false)
	var tw := en.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(en, "squash", Vector2(1.05, 0.88), 0.4).set_trans(Tween.TRANS_SINE)
	if n == 70:
		# o frio sai de Teodor
		var p := _enemy_hit_pos()
		fx.feathers(p, Color("dff2ff"), 22, 260, 13, 2.0)
		fx.sparkles(p, Color("eaf8ff"), 30, 170, 1.6)
		tw.tween_property(en, "modulate", Color(0.86, 0.92, 1.05), 0.8)


## Fim da fase 100: Arch vai até o tio e se ajoelha, o lobo deita ao lado. A música cala.
func _luto() -> void:
	Sfx.play_music("calm")
	desp_t = 0
	_despertar = false
	hero.mood = -1.0
	hero.celebrate(false)
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(hero, "modulate", Color(0.80, 0.84, 0.95), 1.0)
	if bram and is_instance_valid(bram):
		hero.look_at_point(bram.global_position)
		var alvo := bram.position + Vector2(70, 0) * ACTOR_S
		var tw2 := hero.create_tween()
		tw2.tween_interval(0.5)
		tw2.tween_property(hero, "position", alvo, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw2.tween_property(hero, "squash", Vector2(1.07, 0.84), 0.5).set_trans(Tween.TRANS_SINE)
	if lobo:
		lobo.mood = -1.0
		lobo.celebrate(false)
		lobo.create_tween().tween_property(lobo, "squash", Vector2(1.08, 0.80), 1.2).set_trans(Tween.TRANS_SINE)


func _release_zoom_hold() -> void:
	_zoom_hold_target = 0.0


func _poof(p: Vector2) -> void:
	fx.dust(p + Vector2(0, 60), 10, 70, 36, 0.8, Color(1, 1, 1, 0.6), 120)
	fx.sparkles(p, Color(1, 1, 0.85), 8, 70, 0.7)
	Sfx.play("whoosh", 0.8, -6.0)


func _bonus_coin(i := 0, v := 1) -> void:
	in_flight = maxi(0, in_flight - 1)
	coins_gained += v
	coin_icon.bump()
	Sfx.play("coin", 1.05 + 0.04 * mini(i, 14), -10.0, 0.03)
	_update_ui()


func _wait_flight() -> void:
	var t0 := Time.get_ticks_msec()
	while in_flight > 0 and Time.get_ticks_msec() - t0 < 3500:
		await get_tree().process_frame
	in_flight = 0
	_incoming = 0.0


func _on_settled(_c: int) -> void:
	board.locked = true
	await _wait_flight()
	_zoom_hold_target = 0.0
	if ended:
		return
	if victory_pending:
		_victory()
		return
	if _cena50 == 1:
		_cena_sombra()
		return
	await _fim_da_jogada()
	if ended:
		return
	if victory_pending:
		_victory()
		return
	if _cena50 == 1:
		_cena_sombra()
		return
	if ended:
		return
	if duo:
		await duo.turno()
	else:
		await _turno_inimigo()
	if victory_pending and GameData.hp > 0.0:
		_victory()
		return
	if GameData.hp <= 0.0:
		_update_ui()
		_defeat(false)
		return
	if cav:
		cav.passa_jogada()
	if desp_t > 0:
		desp_t -= 1
		if desp_t == 0:
			_fim_desperto()
	if poderes.aperto > 0.0:
		_corda_t -= 1
		if _corda_t <= 0:
			poderes.solta_corda()
	_refresh_intent()
	_update_ui()
	if GameData.hp <= 0.0:
		_defeat(false)
		return
	if moves_left == 0:
		_defeat(true)
		return
	if GameData.hp < turn_start_hp - 0.5 and GameData.hp < GameData.max_hp() * 0.25:
		fx.text(_ctrl_pos(hp_bar) + Vector2(0, -60), "Saúde baixa! Junte Ervas e Escudos", Color("ff8a7a"), 26, 1.6)
	await board.garante_jogada()
	board.locked = false
	if cav:
		await cav.ensina_poder()
	_ensina_reacao()


## A vez de um inimigo: o que ele faz todo turno, a contagem e, se zerar, o ataque.
func _turno_inimigo() -> void:
	if not enemy.get("dead", false) and int(enemy.every) > 0 and _golpe < 0:
		hooks.on_turn_end()
		if GameData.hp <= 0.0:
			return
		if not hooks.dormindo():
			countdown -= 1
		if countdown <= 0:
			await _enemy_attack()
			countdown = int(enemy.every)
	if marca_t > 0:
		marca_t -= 1


## Depois da jogada e antes do inimigo: tochas atiram, cipós crescem, o lobo morde.
func _fim_da_jogada() -> void:
	if int(st.tochas) > 0 and board.tochas > 0 and board.tochas_apagadas() == 0:
		if not _tochas_ok:
			_tochas_ok = true
			fx.text(_board_top() + Vector2(0, 110), "Todas as tochas acesas!", Color("ffc070"), 40, 1.5, Vector2(0, -20), 0.9)
		await _fogo()
	if int(st.cipos) > 0:
		if board.cresce_cipo():
			fx.text(_board_top() + Vector2(0, 60), "Os esporos se espalharam!" if board.esporo else "Os cipós cresceram!", Color("dcbaff") if board.esporo else Color("b8f08a"), 30, 1.1, Vector2(0, -16), 0.7)
			if board.esporo and not (cav and cav.bencao > 0):
				poison = maxi(poison, 1)
			if board.find_moves().is_empty():
				await board._shuffle()
		board.cortou = false
		_update_ui()
	board.passa_jogada()
	if not enemy.get("dead", false) and not victory_pending:
		await _elementos()
	if duo and not victory_pending:
		await duo.queima_outro()
	if n == 100 and not enemy.get("dead", false) and not victory_pending:
		await _final_turno()
	if int(st.vento) > 0 and moves_used % 3 == 0 and not enemy.get("dead", false) and not victory_pending:
		if board.vento():
			fx.text(_board_top() + Vector2(0, 60), "O vento empurrou uma linha!", Color("e6f6ff"), 30, 1.2, Vector2(0, -14), 0.7)
			await get_tree().create_timer(0.45).timeout
	if poison > 0 and not ended:
		var perda := _dano_veneno() if not (cav and cav.bencao > 0) else 0.0
		poison -= 1
		if perda <= 0.0:
			_update_ui()
			return
		_perde_vida(minf(perda, GameData.hp - 1.0))
		GameData.hp = maxf(1.0, GameData.hp - perda)
		fx.text(_hero_pos() + Vector2(30, -180), "-%d" % int(perda), Color("b8f07a"), 30, 1.0)
		fx.sparkles(_hero_pos(), Color("9be36a"), 6, 50, 0.6)
		_update_ui()


## O Despertar enche com a saúde que sai (o escudo não conta) e não volta atrás com a cura.
func _perde_vida(v: float) -> void:
	if v <= 0.0 or not desp_bar or desp_t > 0:
		return
	var antes := desp
	desp = minf(1.0, desp + v / (GameData.max_hp() * GameData.DESP_PERDA))
	fx.sparkles(_ctrl_pos(desp_bar), Color("ffd36a"), 6, 120, 0.7)
	if antes < 1.0 and desp >= 0.999:
		desp = 1.0
		var c := _ctrl_pos(desp_bar)
		fx.text(c + Vector2(0, -150), "O Despertar está pronto!", Color("ffe27a"), 34, 1.8, Vector2(0, -40), 1.2, 0.0, Color(1, 0.6, 0.1, 0.45))
		fx.ring(c, Color("ffd36a"), 260, 16, 0.6)
		fx.converge(c, Color("ffe7a0"), 24, 260, 0.5, 8.0)
		Sfx.play("chime", 0.7)
		Sfx.play("fanfare", 0.8, -4.0)
		Vibra.ev("star")


## Toque na barra cheia: 3 jogadas com o dobro de dano, causado e recebido. Não gasta jogada.
func _on_despertar() -> void:
	if ended or not desp_bar or desp < 0.999 or desp_t > 0 or _despertar:
		return
	if board.busy or board.locked or enemy.get("dead", false):
		_fila = "despertar"
		return
	board.locked = true
	desp = 0.0
	desp_t = GameData.DESP_JOGADAS
	GameData.count("despertar")
	var p := _hero_pos()
	poderes.apaga(1.0, 0.2)
	Sfx.play("charge", 0.7)
	fx.converge(p, Color("ffe27a"), 44, 380, 0.5, 10.0)
	_zoom_hold_focus = p
	_zoom_hold_target = 0.05
	await get_tree().create_timer(0.5).timeout
	slowmo(0.5, 0.35)
	hitstop(0.08)
	screen_flash(Color(1, 0.9, 0.5), 0.8)
	edge_flash(Color(1, 0.75, 0.2), 1.0, 0.9)
	fx.onda(p, 480.0, 0.6)
	fx.glow_flash(p, Color(1, 0.88, 0.45), 420, 0.7)
	for i in 14:
		var a := TAU * i / 14.0
		fx.lance(p, p, p + Vector2.from_angle(a) * 340, Color(1, 0.88, 0.45), 32, 0.6)
	fx.feathers(p, Color("cfd8ea"), 18, 420, 15, 1.8)
	add_trauma(0.5)
	Sfx.play("fanfare", 0.75)
	Sfx.play("roar", 1.4, -2.0)
	Vibra.ev("chest")
	fx.text(_board_top() + Vector2(0, 40), "DESPERTAR!", Color("ffe27a"), 72, 1.8, Vector2(0, -10), 1.6, 0.0, Color(1, 0.6, 0.1, 0.6))
	fx.text(_board_top() + Vector2(0, 116), "Dobro de dano por 3 jogadas. O dele também!", Color("fff0c0"), 28, 2.0)
	if lobo:
		lobo.celebrate(true)
	_refresh_intent()
	_update_ui()
	await get_tree().create_timer(0.45).timeout
	if lobo:
		lobo.celebrate(false)
	_zoom_hold_target = 0.0
	poderes.apaga(0.0, 0.3)
	if not ended:
		board.locked = false


func _fim_desperto() -> void:
	var p := _hero_pos()
	fx.ring(p, Color("ffd36a"), 40, 14, 0.5, 260.0)
	fx.text(p + Vector2(40, -210), "O Despertar passou", Color("ffe7b0"), 28, 1.3)
	Sfx.play("whoosh", 0.6, -4.0)


func desperto() -> bool:
	return desp_t > 0 or _despertar


## Cenas que pintam o inimigo por conta própria (a Sombra da fase 50).
func _cena_corre() -> bool:
	return n == 50 or _cena50 > 0


## Geada necessária para o inimigo perder um turno (o grau de Gelo diminui).
func _frost_need() -> int:
	return GameData.geada_cheia()


## Depois da jogada: as Flechas deixam cargas no inimigo e cada elemento faz o seu (Fogo queima, Gelo atrasa, Raio cai do céu).
func _elementos() -> void:
	# as cargas ficam em quem levou as flechas, não no próximo da fila
	if not GameData.tree_open() or enemy.is_empty() or not is_same(_alvo_jogada, enemy):
		return
	var p := _enemy_hit_pos()
	var r := GameData.tree_rank("fogo")
	if r > 0 or int(laco[1]) > 0:
		if r > 0 and arrows_move >= 3:
			burn = mini(burn + 1, GameData.carga_max("fogo"))
		if burn > 0 or int(laco[1]) > 0:
			# _damage_enemy já dobra no Despertar
			_queima_brasas()
			if enemy.get("dead", false):
				return
			await get_tree().create_timer(0.2).timeout
	r = GameData.tree_rank("gelo")
	if r > 0 and arrows_move >= 3:
		var em := GameData.elem_mult(enemy, "gelo")
		frost += 2 if em > 1.0 else (1 if em == 1.0 or moves_used % 2 == 0 else 0)
		if frost >= _frost_need() and int(enemy.get("every", 0)) > 0:
			frost = 0
			countdown += GameData.gelo_turnos()
			reacoes.congelou()
			fx.ring(p, Color("bfe8ff"), 170, 14, 0.5)
			fx.shards(p, Color("dff4ff"), 16, 520, 11, 0.7)
			fx.text(p + Vector2(0, -200), "Congelado! +1 turno" if GameData.gelo_turnos() == 1 else tr("Congelado! +%d turnos") % GameData.gelo_turnos(), Color("bfe8ff"), 32, 1.3)
			_flash_node(enemy_node, Color("bfe8ff"), 0.8, 0.5)
			Sfx.play("ice", 0.8)
			_refresh_intent()
	r = GameData.tree_rank("raio")
	if r > 0:
		if arrows_move >= 3:
			raios = mini(raios + 1, GameData.carga_max("raio"))
		if combo_move >= 3:
			var d := roundf(GameData.raio_dmg(combo_move) * _elem("raio"))
			fx.bolt(p + Vector2(randf_range(-80, 80), -760), p, Color("fff36a"), 0.4, 30.0)
			fx.bolt(p + Vector2(randf_range(-80, 80), -760), p, Color("fffbe0"), 0.3, 18.0)
			fx.glow_flash(p, Color(1, 1, 0.6), 180, 0.25)
			screen_flash(Color(1, 1, 0.8), 0.15)
			Sfx.play("zap", 0.8)
			reacoes.choque()
			_damage_enemy(d, false, true, true)
	_update_ui()


## Brasas e laço queimam quem está com eles (_damage_enemy já dobra no Despertar).
func _queima_brasas() -> void:
	var p := _enemy_hit_pos()
	var d := _dano_fogo() / (GameData.DESP_MULT if desp_t > 0 else 1.0)
	laco[1] = maxi(0, int(laco[1]) - 1)
	hooks.racha_couraca(1)
	fx.sparks(p, Color(1, 0.6, 0.2), 12, 520, 0.55, Vector2(0, -1), 1.0)
	fx.glow_flash(p, Color(1, 0.55, 0.2), 120, 0.25)
	Sfx.play("fuse", 1.4, -8.0)
	_damage_enemy(d, false, false, true)


func cargas(el: String) -> int:
	return {"fogo": burn, "gelo": frost, "raio": raios}.get(el, 0)


func _zera_cargas(el: String) -> void:
	match el:
		"fogo": burn = 0
		"gelo": frost = 0
		"raio": raios = 0


## O poder do arco cobra todas as cargas, um elemento de cada vez. O efeito muda com o poder (GameData.REACOES).
func _reage(poder: String) -> void:
	# desperto, quem tiver 3 cargas ou mais vira golpe novo; cada elemento forte a mais aumenta o seguinte
	var fortes := []
	if desp_t > 0:
		fortes = GameData.TREE_ORDER.filter(func(e): return cargas(e) >= GameData.DESP_CARGAS)
	var feitos := 0
	var soma := 0.0
	for el: String in GameData.TREE_ORDER:
		var c := cargas(el)
		if c <= 0 or enemy.get("dead", false) or victory_pending:
			continue
		_zera_cargas(el)
		GameData.count("reacao")
		var d: Dictionary = GameData.REACOES[el][poder]
		_update_ui()
		if el in fortes:
			d = GameData.DESPERTOS[el][poder]
			soma += GameData.reacao_dmg(el) * _elem(el) * c
			GameData.count("desperto")
			await golpes_desp.combo(el, poder, c, 1.0 + 0.18 * (c - GameData.DESP_CARGAS) + 0.35 * feitos, _reacao_bate.bind(el, poder, c, true))
			feitos += 1
			await _wait_flight()
			if feitos == 3 and not enemy.get("dead", false):
				await golpes_desp.convergencia(1.0 + 0.1 * c, _convergencia_bate.bind(soma))
				await _wait_flight()
			if fortes.size() == 1 and not GameData.seen_story.has("desp_%s_%s" % [el, poder]):
				GameData.seen_story["desp_%s_%s" % [el, poder]] = true
				fx.text(_board_top() + Vector2(0, 150), str(d["desc"]), Color("ffe7a0"), 27, 2.6, Vector2(0, -6), 0.8)
			continue
		await detona.reacao(el, poder, c, _reacao_bate.bind(el, poder, c))
		await _wait_flight()
		if not GameData.seen_story.has("reac_%s_%s" % [el, poder]):
			GameData.seen_story["reac_%s_%s" % [el, poder]] = true
			fx.text(_board_top() + Vector2(0, 150), str(d["desc"]), Color("fff1d6"), 26, 2.2, Vector2(0, -6), 0.8)


## O instante em que a reação acerta (chamado por detona.gd).
func _convergencia_bate(soma: float) -> void:
	fx.text(_board_top() + Vector2(0, 40), "CONVERGÊNCIA!", Color("fff4d0"), 78, 2.2, Vector2(0, -10), 1.7, 0.0, Color(1, 0.6, 0.2, 0.7))
	_damage_enemy(roundf(soma * 0.8), true, true, true)
	_update_ui()


func _reacao_bate(el: String, poder: String, c: int, forte := false) -> void:
	var p := _enemy_hit_pos()
	var cheio := GameData.reacao_dmg(el) * _elem(el) * c * ((1.5 + 0.1 * (c - GameData.DESP_CARGAS)) if forte else 1.0)
	var d: Dictionary = (GameData.DESPERTOS if forte else GameData.REACOES)[el][poder]
	if forte:
		fx.text(_board_top() + Vector2(0, 40), tr(str(d["name"])) + "!", (GameData.TREE[el]["cor"] as Color).lightened(0.45), 66 + 3 * mini(c, 8), 1.35, Vector2(0, -10), 1.6, 0.0, Color(GameData.TREE[el]["cor"], 0.6))
		_bonus_desperto(el + "_" + poder)
	if not forte:
		fx.text(p + Vector2(0, -250), tr(str(d["name"])) + "!", (GameData.TREE[el]["cor"] as Color).lightened(0.35), 46, 1.5, Vector2(0, -30), 1.3, -0.04, Color(GameData.TREE[el]["cor"], 0.45))
	Vibra.ev("skill")
	hooks.acorda()
	var dano := cheio
	match el + "_" + poder:
		"fogo_mira":
			hooks.racha_couraca(2)
		"fogo_corda":
			dano = cheio * 0.4
			laco = [roundf(cheio * 0.32), 4 if forte else 3]
		"fogo_solar":
			dano = cheio * 0.7
			_cura(GameData.max_hp() * 0.025 * c)
		"gelo_mira":
			hooks.quebra_defesas()
		"gelo_corda":
			dano = cheio * 0.5
			if c >= 2 and int(enemy.get("every", 0)) > 0:
				countdown += 1
				reacoes.congelou()
				_refresh_intent()
		"gelo_solar":
			dano = cheio * 0.5
			block = minf(block + GameData.max_hp() * 0.04 * c, GameData.max_hp() * 0.75)
			shield_icon.bump()
			_agg_text("shield", _ctrl_pos(shield_icon) + Vector2(60, -10), GameData.max_hp() * 0.04 * c, Color("a9cdff"), 30)
		"raio_corda":
			dano = cheio * 0.5
			meter = minf(2.0, meter + 0.07 * c)
			fx.text(_ctrl_pos(skill_btn) + Vector2(0, -100), "+%d%%" % (7 * c), Color("ffe85a"), 30, 1.1)
		"raio_solar":
			dano = cheio * 0.6
			hooks.cria_perfurantes(maxi(1, c / 2))
	if el == "raio":
		reacoes.choque()
	_damage_enemy(roundf(dano), true, true, true)
	_update_ui()


## O que cada golpe do Despertar dá além do dano (a reação comum do par também vale).
func _bonus_desperto(par: String) -> void:
	match par:
		"fogo_mira":
			_cura(GameData.max_hp() * 0.12)
		"fogo_solar":
			burn = mini(burn + 2, GameData.carga_max("fogo"))
		"gelo_mira":
			if int(enemy.get("every", 0)) > 0:
				countdown += 2
				reacoes.congelou()
				_refresh_intent()
		"gelo_corda":
			marca_t = maxi(marca_t, 2)
			if int(enemy.get("every", 0)) > 0:
				countdown += 1
				_refresh_intent()
		"gelo_solar":
			poison = 0
			block = minf(block + GameData.max_hp() * 0.15, GameData.max_hp() * 0.75)
			shield_icon.bump()
		"raio_corda":
			meter = minf(2.0, meter + 0.6)
		"raio_solar":
			hooks.cria_perfurantes(4)


func _cura(v: float) -> void:
	var antes := GameData.hp
	GameData.hp = minf(GameData.max_hp(), GameData.hp + v)
	if GameData.hp > antes + 0.5:
		fx.text(_hero_pos() + Vector2(-40, -190), "+%d" % int(round(GameData.hp - antes)), Color("7dff8f"), 36, 1.2)
		fx.sparkles(_hero_pos(), Color("7dff8f"), 14, 90, 0.9)


## Combinação rara: câmera lenta, fundo escurece, nome grande e, na primeira vez, a conquista secreta.
func _on_secret(id: String, _pos: Vector2) -> void:
	var first := not GameData.secrets.has(id)
	var rew := GameData.secret_found(id)
	GameData.count("segredo")
	var d: Dictionary = GameData.SECRETS.get(id, {})
	slowmo(Board.SEGREDO_PAUSA + 0.4, 0.6)
	var m0: Color = bg.modulate
	var tw := create_tween()
	tw.tween_property(bg, "modulate", m0 * Color(0.35, 0.35, 0.45), 0.25)
	tw.tween_interval(Board.SEGREDO_PAUSA + 0.6)
	tw.tween_property(bg, "modulate", m0, 0.5)
	edge_flash(Color(1, 0.85, 0.4), 0.6, 0.7)
	Vibra.ev("chest")
	Sfx.play("fanfare", 0.85)
	Sfx.play("chime", 0.6, -2.0)
	var top := _board_top()
	fx.text(top + Vector2(0, 30), tr(str(d.get("name", id))) + "!", Color("ffe7a0"), 64, 2.2, Vector2(0, -10), 1.5, 0.0, Color(1, 0.6, 0.15, 0.55))
	if first:
		await get_tree().create_timer(0.35).timeout
		fx.text(top + Vector2(0, 112), "Conquista secreta descoberta!", Color("dcc2ff"), 32, 2.4, Vector2(0, -6), 1.0, 0.0, Color(0.6, 0.3, 1, 0.4))
		var parts := []
		for k in rew:
			parts.append(("+%d " % int(rew[k])) + (tr("moedas") if k == "coins" else tr(str(GameData.MATERIALS[k]["name"]))))
		if not parts.is_empty():
			fx.text(top + Vector2(0, 168), ", ".join(parts), Color("bff0a0"), 26, 2.4, Vector2(0, -6), 0.8)
		Sfx.play("star", 1.2)


## Arch caiu: uma vez por fase, um anúncio (na versão de teste, de graça) o traz de volta com metade da saúde.
func _offer_revive() -> bool:
	if revived or n == 100 or not Unlocks.has("vila"):
		return false
	var com_anuncio := Ads.ready()
	if not com_anuncio and not GameData.beta():
		return false
	revived = true
	board.locked = true
	var layer := CanvasLayer.new()
	layer.layer = 22
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.62)
	var win := UiKit.window("Arch caiu!", 760, "danger", 32)
	UiKit.center_in(root, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 16)
	v.add_child(Art.rect("ui_saude", Vector2(150, 150)))
	v.add_child(UiKit.ink("Voltar à luta com metade da saúde?", 22, UiKit.INK))
	var out := [0]
	var ad: Button
	if com_anuncio:
		ad = UiKit.video_button("Voltar à luta", Vector2(560, 84))
	else:
		ad = UiKit.button("Voltar à luta", Vector2(560, 84), true, 28)
	ad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ad.name = "VoltarALuta"
	ad.pressed.connect(func(): out[0] = 1)
	v.add_child(ad)
	v.add_child(UiKit.ink("1 anúncio. É opcional." if com_anuncio else "Grátis na versão de teste.", 18, UiKit.INK_SOFT))
	var no := UiKit.button("Recuar", Vector2(420, 66), false, 23)
	no.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	no.pressed.connect(func(): out[0] = 2)
	v.add_child(no)
	UiKit.keys(win, {KEY_ESCAPE: no})
	UiKit.pop_in(win)
	while out[0] == 0:
		await get_tree().process_frame
	var ok := false
	if out[0] == 1:
		ad.disabled = true
		ok = (await Ads.rewarded("reviver")) if com_anuncio else true
	layer.queue_free()
	if ok:
		GameData.hp = GameData.max_hp() * 0.5
		hero.modulate = Color.WHITE
		_update_ui()
		hp_bar.set_value(GameData.hp, true)
		var hpos := _hero_pos()
		fx.glow_flash(hpos, Color(1, 0.95, 0.7), 260, 0.5)
		fx.sparkles(hpos, Color("7dff8f"), 24, 120, 1.0)
		fx.text(hpos + Vector2(60, -260), "Arch voltou!", UiKit.GOLD, 54, 1.6)
		Sfx.play("heal", 1.0)
		Sfx.play("fanfare", 1.1, -4.0)
		board.locked = false
	return ok


func _fogo() -> void:
	Sfx.play("charge", 1.2, -4.0)
	var dmg := GameData.arrow_dmg() * FOGO
	var i := 0
	for c in board.casas_tocha():
		in_flight += 1
		fx.glow_flash(board.wpos(c), Color(1, 0.7, 0.3), 130, 0.3)
		fx.orb(board.wpos(c), _enemy_hit_pos() + Vector2(randf_range(-30, 30), randf_range(-40, 30)), Color("ff9a3a"), 0.12 * i, 0.45, _fogo_bate.bind(dmg), 2, 16.0)
		i += 1
	await _wait_flight()
	board.apaga_tochas()
	_update_ui()
	await get_tree().create_timer(0.25).timeout


func _fogo_bate(dmg: float) -> void:
	in_flight = maxi(0, in_flight - 1)
	var p := _enemy_hit_pos()
	fx.glow_flash(p, Color(1, 0.6, 0.2), 170, 0.25)
	fx.sparks(p, Color(1, 0.7, 0.3), 16, 760, 0.4)
	Sfx.play("bomb", 1.5, -8.0)
	hooks.racha_couraca(1)
	_damage_enemy(dmg, false, true)


# ---------------- fase 100: Bram, o Golpe do Inverno e o Despertar ----------------

func _poe_bram() -> void:
	bram = Actor.new()
	bram.look = "bram"
	bram.position = HERO_POS + Vector2(-92.0 * ACTOR_S, -26.0)
	bram.scale = Vector2(-ACTOR_S * 0.88, ACTOR_S * 0.88)     # gente olha para a esquerda no desenho
	bram.modulate = Color(0.92, 0.92, 0.96)                  # um passo atrás de Arch
	world.add_child(bram)
	world.move_child(bram, hero.get_index())


## Cada jogada: Bram atira a cada 3; com metade da saúde a Sombra começa a acumular o golpe.
func _final_turno() -> void:
	if bram and is_instance_valid(bram) and not bram.get("dead"):
		_bram_t -= 1
		if _bram_t <= 0:
			_bram_t = 3
			var a := _to_fx(bram.position + Vector2(40, -120) * ACTOR_S)
			Sfx.play("arrow", 0.85, -3.0)
			in_flight += 1
			fx.orb(a, _enemy_hit_pos(), Color("e8e0c8"), 0.0, 0.34, _land.bind(0, GameData.arrow_dmg() * 3.0, false), 1, 11.0)
			fx.text(a + Vector2(0, -60), "Bram!", Color("e8e0c8"), 24, 0.8)
			await _wait_flight()
	if enemy.get("dead", false) or victory_pending:
		return
	var metade := float(enemy.hp_cur) <= float(enemy.hp) * 0.5
	if _golpe < 0 and metade and not _despertar:
		_golpe = 3
		if not GameData.autotest and not GameData.seen_story.has("x100"):
			await main.show_story("x100")
		enemy_node.anticipate(true)
		edge_flash(Color(0.6, 0.8, 1.0), 0.7, 0.6)
		Sfx.play("charge", 0.5)
		fx.text(_board_top() + Vector2(0, 40), "GOLPE DO INVERNO", Color("cfe8ff"), 58, 2.2, Vector2(0, -10), 1.4, 0.0, Color(0.4, 0.6, 1, 0.5))
		fx.text(_board_top() + Vector2(0, 110), "Impossível defender! Ela não cai enquanto o frio crescer!", Color("ffd0d0"), 26, 2.4)
		cena100.metade()
		if float(enemy.hp_cur) <= 1.5:
			# caiu da metade ao fim de uma vez só: o golpe vem agora
			await get_tree().create_timer(1.2).timeout
			_golpe = 0
			await _cena_bram()
	elif _golpe > 0:
		_golpe = _golpe - 1 if float(enemy.hp_cur) > 1.5 else 0
		cena100.contagem(_golpe)
		var p := _enemy_hit_pos()
		fx.converge(p, Color("bfe0ff"), 22, 300, 0.5, 8.0)
		add_trauma(0.15 + 0.1 * (3 - _golpe))
		Sfx.play("drum", 0.7 + 0.1 * (3 - _golpe), -2.0)
		if _golpe == 0:
			fx.text(p + Vector2(0, -260), "!", Color("cfe8ff"), 90, 0.9, Vector2(0, -20), 1.6)
		if _golpe == 0:
			await _cena_bram()
	_update_ui()


func _cena_bram() -> void:
	board.locked = true
	var tw := create_tween()
	tw.tween_property(dim_rect, "color:a", 0.5, 0.5)
	slowmo(0.6, 0.4)
	# Bram corre para a frente de Arch
	if bram and is_instance_valid(bram):
		world.move_child(bram, enemy_node.get_index())
		var tb := bram.create_tween()
		tb.tween_property(bram, "position", HERO_POS + Vector2(110.0 * ACTOR_S, -4.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fx.text(_to_fx(HERO_POS + Vector2(60, -300) * ACTOR_S), "NÃO!", Color("ffe0a0"), 54, 1.0)
	await get_tree().create_timer(0.4).timeout
	enemy_node.anticipate(true)
	await get_tree().create_timer(0.3).timeout
	var acertou := [false]
	var no_golpe := func():
		acertou[0] = true
		_golpe_em_bram()
	enemy_node.hit_frame.connect(no_golpe, CONNECT_ONE_SHOT)
	enemy_node.play_attack()
	await get_tree().create_timer(enemy_node.attack_lead() + 0.9).timeout
	if not acertou[0]:
		_golpe_em_bram()
	await get_tree().create_timer(0.8).timeout
	if not GameData.autotest and not GameData.seen_story.has("y100"):
		await main.show_story("y100")
	await _desperta()


func _golpe_em_bram() -> void:
	var p := _to_fx(bram.position + Vector2(0, -140) * ACTOR_S) if bram else _hero_pos()
	cena100.golpe_em_bram(p)
	hitstop(0.25)
	add_trauma(1.0, Vector2(-1, 0.2))
	screen_flash(Color(0.85, 0.92, 1.0), 1.0)
	fx.onda(p, 520.0, 0.6)
	fx.shards(p, Color("bfe0ff"), 34, 900, 16, 1.0, Vector2(-1, -0.2), 1.6)
	Sfx.play("bighit", 0.5, 3.0)
	Sfx.play("ice", 0.6)
	if bram and is_instance_valid(bram):
		bram.hurt(1.5)
		var tw := bram.create_tween().set_parallel()
		tw.tween_property(bram, "position", bram.position + Vector2(-70, 14), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(bram, "rotation", -1.35, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(bram, "modulate", Color(0.7, 0.8, 0.95, 1.0), 0.8)
		bram.set("dead", true)


## A raiva de Arch: luz dourada nos olhos e no arco; cada conjunto vira um disparo.
func _desperta() -> void:
	_golpe = -2
	_despertar = true
	var hp_pos := _hero_pos()
	slowmo(0.8, 0.3)
	screen_flash(Color(1, 0.9, 0.5), 1.0)
	edge_flash(Color(1, 0.8, 0.3), 1.0, 1.4)
	fx.glow_flash(hp_pos, Color(1, 0.88, 0.45), 420, 0.8)
	fx.ring(hp_pos, Color("ffe27a"), 380, 22, 0.7)
	fx.converge(hp_pos, Color("ffe27a"), 40, 360, 0.6, 10.0)
	for i in 12:
		var a := TAU * i / 12.0
		fx.lance(hp_pos, hp_pos, hp_pos + Vector2(cos(a), sin(a)) * 300, Color(1, 0.9, 0.5), 30, 0.6)
	Sfx.play("fanfare", 0.7)
	Sfx.play("roar", 1.4, -2.0)
	Vibra.ev("chest")
	fx.text(_board_top() + Vector2(0, 40), "DESPERTAR!", Color("ffe27a"), 76, 2.4, Vector2(0, -10), 1.6, 0.0, Color(1, 0.6, 0.1, 0.6))
	fx.text(_board_top() + Vector2(0, 124), "Cada conjunto vira um disparo!", Color("fff0c0"), 30, 2.4)
	hero.modulate = Color(1.25, 1.12, 0.72)
	GameData.hp = maxf(GameData.hp, GameData.max_hp() * 0.6)
	cena100.despertar(hp_pos)
	# a parte final não pode acabar num tiro só: a Sombra puxa o frio de volta
	if float(enemy.hp_cur) < float(enemy.hp) * 0.25:
		enemy.hp_cur = roundf(float(enemy.hp) * 0.25)
		enemy_bar.set_value(enemy.hp_cur)
		var ps := _enemy_hit_pos()
		fx.converge(ps, Color("bfe0ff"), 30, 340, 0.6, 9.0)
		fx.text(ps + Vector2(0, -230), "Ela puxa o frio de volta!", Color("cfe8ff"), 30, 2.0)
	meter = 2.0
	enemy["every"] = 2
	countdown = 3
	_refresh_intent()
	var tw := create_tween()
	tw.tween_property(dim_rect, "color:a", 0.0, 0.6)
	_update_ui()
	board.locked = false


## Fim do Ato 2: a Sombra se desfaz em neve e fala com a voz do pai.
func _sombra_desfaz() -> void:
	board.locked = true
	var p := _enemy_hit_pos()
	slowmo(1.2, 0.3)
	if cena100:
		cena100.queda(p)
	# as penas pretas que viram neve são de cena100.queda
	fx.shards(p, Color("e8f2ff"), 40, 600, 12, 1.4, Vector2(0, -1), 1.0)
	fx.sparkles(p, Color.WHITE, 40, 260, 2.0)
	if is_instance_valid(enemy_node):
		var tw := enemy_node.create_tween()
		tw.tween_property(enemy_node, "modulate", Color(1, 1, 1, 0.0), 1.8)
	Sfx.play("whoosh", 0.5, -2.0)
	await get_tree().create_timer(1.6).timeout
	if not GameData.seen_story.has("w100") and not GameData.seen_story.has("z100"):
		await main.show_story("z100")
	if not GameData.seen_story.has("cine_fim100") and not GameData.args.has("qa"):
		await main.toca_cine("fim100")
	if not GameData.seen_story.has("w100"):
		await main.show_story("w100")


# ---------------- o lobo ----------------

func _poe_lobo() -> void:
	var d: Dictionary = GameData.PET[GameData.pet - 1]
	var s := ACTOR_S * float(d["scale"])
	lobo = Actor.new()
	lobo.look = d["look"]
	lobo.position = HERO_POS + Vector2(-64.0 * ACTOR_S, 20.0)
	lobo.scale = Vector2(-s, s)       # os bichos olham para a esquerda no desenho
	lobo.attack_reach = maxf(80.0, (ENEMY_POS.x - lobo.position.x) / s - 170.0)
	world.add_child(lobo)
	_lobo_t = int(d["every"])


## Botão do lobo: com a barra cheia, ele morde (dano), assusta (+1 turno, a partir do Lobo Jovem)
## e, no escuro da caverna, fareja: tudo fica claro por 3 jogadas.
func _on_lobo() -> void:
	if ended or lobo == null or lobo_meter < CHEIO:
		return
	if board.busy or board.locked or enemy.get("dead", false):
		_fila = "lobo"
		_update_ui()
		return
	board.locked = true
	lobo_meter = 0.0
	lobo.celebrate(false)
	_update_ui()
	if GameData.pet >= 5:
		hooks.quebra_defesas()
	var mordido := enemy
	GameData.count("mordida")
	await _morde()
	if GameData.pet >= 3:
		# Lobo Guardião: volta e protege Arch
		var esc := roundf(GameData.max_hp() * GameData.PET_ESCUDO)
		block = minf(block + esc, GameData.max_hp() * 0.75)
		brilhos.escudo_lobo(_hero_pos())
		_agg_text("shield", _ctrl_pos(shield_icon) + Vector2(60, -10), esc, Color("a9cdff"), 30)
		shield_icon.bump()
	await _wait_flight()
	# marca, susto e o resto só valem para quem levou a mordida (o próximo inimigo já pode estar em cena)
	if is_same(mordido, enemy) and not enemy.get("dead", false):
		hooks.acorda()
		if GameData.pet >= 4:
			marca_t = 2
			fx.text(_enemy_hit_pos() + Vector2(0, -250), "Marcado! +15% de dano", Color("8af0ff"), 30, 1.4)
		if GameData.pet >= 2 and int(enemy.get("every", 0)) > 0:
			countdown += 1
			hooks.cancela_investida()
			fx.text(_enemy_hit_pos() + Vector2(0, -200), "Assustado! +1 turno", Color("ffd39a"), 32, 1.3)
			_refresh_intent()
		if board.escuro > 0 or not board.tinta.is_empty():
			board.clareia_tudo(3)
			fx.text(_board_top() + Vector2(0, 80), "Faro do lobo! Tudo claro", Color("ffe7b0"), 32, 1.3)
	_depois_do_poder()


## Fim de um poder tocado (lobo, Cavaleiro): confere se a luta acabou e devolve o tabuleiro.
func _depois_do_poder() -> void:
	_refresh_intent()
	_update_ui()
	if ended:
		return
	if victory_pending:
		_victory()
		return
	if _cena50 == 1:
		_cena_sombra()
		return
	board.locked = false


## Conjunto 2x2 de Flechas ou Patas: o lobo salta e dá um bote curto. Não gasta a barra, não marca nem assusta.
func _bote_lobo() -> void:
	_botes += 1
	if _botes > 1 or lobo == null:
		return
	while _botes > 0 and not ended and is_instance_valid(lobo):
		in_flight += 1       # a jogada espera o lobo voltar
		if not enemy.get("dead", false):
			await _morde(GameData.BOTE)
		_botes -= 1
		in_flight = maxi(0, in_flight - 1)
	_botes = 0


## parte = 1 na mordida da barra cheia; menor no bote do 2x2.
func _morde(parte := 1.0) -> void:
	var d: Dictionary = GameData.PET[GameData.pet - 1]
	var forte := parte >= 1.0
	var quem := enemy
	world.move_child(lobo, enemy_node.get_index())
	Sfx.play("roar", (1.7 if forte else 1.9) - 0.2 * GameData.pet, -5.0 if forte else -9.0)
	lobo.anticipate(true)
	await get_tree().create_timer(0.22 if forte else 0.10).timeout
	lobo.anticipate(false)
	var hit := func():
		if not is_same(quem, enemy) or enemy.get("dead", false):
			return
		brilhos.mordida(_enemy_hit_pos(), forte)
		Sfx.play("slash", 0.9 if forte else 1.15)
		_damage_enemy(roundf(GameData.skill_dmg() * float(d["dmg"]) * parte * (1.25 if postura() == "ofensiva" else 1.0)), forte, true)
	lobo.hit_frame.connect(hit, CONNECT_ONE_SHOT)
	var dur: float = lobo.play_attack()
	await get_tree().create_timer(dur + 0.05).timeout
	if lobo.hit_frame.is_connected(hit):
		lobo.hit_frame.disconnect(hit)
	world.move_child(lobo, hero.get_index())


func _enemy_attack() -> void:
	var en := enemy_node
	var start := en.position
	_struck = false
	intent.set_state(int(_enemy_ability_preview()["dmg"]), 0, false)
	if en.has_method("anticipate"):
		en.anticipate(false)
	Sfx.play("roar", randf_range(0.85, 1.1), -2.0)
	if not (cav and cav.bencao > 0):
		await _defense_qte(en)
	else:
		qte = null
	if cav:
		cav.ator.look_at_point(en.global_position)
	if en.has_method("play_attack") and en.has_signal("hit_frame"):
		en.connect("hit_frame", _enemy_strike, CONNECT_ONE_SHOT)
		var d = en.play_attack()
		var dur: float = float(d) if d != null else 0.6
		if PROJETIL.has(_enemy_id):
			# o Armadilheiro joga a rede de verdade (rede.gd); os outros, uma flecha
			var rede := _enemy_id.begins_with("armadilheiro")
			var raiz := _enemy_id == "coracao_fungico"
			var voo := Actor.REDE_VOO if rede else 0.17
			get_tree().create_timer(maxf(0.01, en.attack_lead() - voo)).timeout.connect(func():
				if is_instance_valid(en) and raiz:
					_tentaculo_golpe()
				elif is_instance_valid(en) and rede:
					var r = preload("res://scripts/rede.gd").new()
					r.lanca(_enemy_hit_pos() + Vector2(-46, -84) * ACTOR_S, _hero_pos(), voo, ACTOR_S)
					fx.add_child(r)
					Sfx.play("whoosh", 0.8, -1.0)
				elif is_instance_valid(en):
					fx.orb(_enemy_hit_pos() + Vector2(-40, 0) * ACTOR_S, _hero_pos(), PROJETIL[_enemy_id], 0.0, voo, Callable(), 1, 15.0, 0.0)
					Sfx.play("arrow", 0.85, -3.0))
		var waited := 0.0
		while not _struck and waited < dur + 0.6:
			await get_tree().process_frame
			waited += get_process_delta_time()
		if not _struck:
			if en.is_connected("hit_frame", _enemy_strike):
				en.disconnect("hit_frame", _enemy_strike)
			_enemy_strike()
		if waited < dur:
			await get_tree().create_timer(dur - waited).timeout
		return
	# reserva: recua, segura, avança e só então o golpe
	var tw := en.create_tween()
	tw.tween_property(en, "position", start + Vector2(34, 0), 0.12).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(en, "squash", Vector2(1.12, 0.88), 0.12)
	tw.tween_interval(0.08)
	tw.tween_property(en, "position", start + Vector2(-190, 0), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(en, "squash", Vector2(0.9, 1.1), 0.13)
	await tw.finished
	_enemy_strike()
	var tw2 := en.create_tween()
	tw2.tween_property(en, "squash", Vector2.ONE, 0.2)
	tw2.parallel().tween_property(en, "position", start, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw2.finished


## O Coração Fúngico bate por baixo: o chão racha e um tentáculo sobe onde o grupo está.
func _tentaculo_golpe() -> void:
	var sp := Sprite2D.new()
	sp.texture = Art.tex("tentaculo")
	sp.centered = false
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height())
	var onde: Vector2 = (CAV_POS if cav else HERO_POS) + Vector2(66.0 * ACTOR_S, 16)
	sp.position = onde
	var k: float = 250.0 * ACTOR_S / sp.texture.get_height()
	sp.scale = Vector2(k * 1.2, 0.02)
	world.add_child(sp)
	world.move_child(sp, board.get_index())
	fx.dust(_to_fx(onde), 10, 90, 34, 0.8, Color(0.36, 0.26, 0.40, 0.8))
	Sfx.play("thud", 0.6)
	var tw := sp.create_tween()
	tw.tween_property(sp, "scale:y", k, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "rotation", -0.5, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(sp, "rotation", 0.05, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sp, "scale:y", 0.02, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(sp.queue_free)


## O instante do golpe (hit_frame): escudo absorve com efeito próprio, depois o dano.
func _enemy_strike() -> void:
	if _struck:
		return
	_struck = true
	var dmg: float = hooks.attack_damage() if hooks else float(enemy.atk)
	if cav and cav.bencao > 0:
		cav.protegeu(dmg)
		dmg = 0.0
	elif cav:
		cav.ator.ergue_guarda(0.45)
	var parte := _qte_block()
	var saved := roundf(dmg * parte)
	if saved > 0.0:
		dmg -= saved
		var dp := _hero_pos()
		fx.ring(dp, Color("9be3ff"), 190, 16, 0.4)
		fx.shards(dp + Vector2(70, 0), Color("cfefff"), 14, 420, 11, 0.6, Vector2(1, -0.4), 1.1)
		fx.text(dp + Vector2(150, -210), (tr("Defesa completa! -%d") if parte > Qte.BLOCK + 0.01 else tr("Defesa! -%d")) % int(saved), Color("b8ecff"), 38, 1.2, Vector2(0, -50), 1.2, -0.04, Color(0.3, 0.7, 1.0, 0.35))
		Sfx.play("shield", 1.25)
		if GameData.wears("capa_musgo"):
			var cura := GameData.max_hp() * 0.05
			GameData.hp = minf(GameData.max_hp(), GameData.hp + cura)
			fx.text(dp + Vector2(-60, -190), "+%d" % int(round(cura)), Color("7dff8f"), 32, 1.1)
	var had_block := block
	if GameData.wears("capa_mar"):
		dmg = roundf(dmg * 0.9)
	if GameData.wears("capa_neve") and str(enemy.get("resiste", "")) == "gelo":
		dmg = roundf(dmg * 0.85)
	var absorbed := minf(block * (0.5 if hooks and hooks.fura_escudo() else 1.0), dmg)
	block -= absorbed
	dmg -= absorbed
	var hp_pos := _hero_pos()
	var push := Vector2(-1, 0.1)
	if absorbed > 0.0:
		var sp := hp_pos + Vector2(60, 0)
		var jb := Juice.ev("block")
		Vibra.ev("block")
		fx.ring(sp, Color("a9d2ff"), 135, 14, 0.34)
		fx.shards(sp, Color("8fc0ff"), 10 * float(jb["parts"]), 380, 11, 0.6, Vector2(1, -0.3), 1.0)
		fx.sparks(sp, Color("dceaff"), 10, 600, 0.3, Vector2(1, 0), 1.0)
		fx.text(hp_pos + Vector2(130, -95), tr("Bloqueou %d") % int(round(absorbed)), Color("a9cdff"), 30, 1.1, Vector2(0, -70), 1.0, 0.05, Color(0.3, 0.55, 1.0, 0.3))
		shield_icon.bump()
		Sfx.play("shield", 0.8)
		if dmg > 0.0 or block <= 0.01:
			# o escudo quebrou: estilhaços azuis em todas as direções
			fx.shards(sp, Color("a9cdff"), 18, 520, 12, 0.8)
			fx.glow_flash(sp, Color(0.55, 0.75, 1.0), 120, 0.25)
			Sfx.play("shield_break", 1.0, -2.0)
			if had_block >= 3.0:
				fx.text(hp_pos + Vector2(130, -145), "Escudo quebrou!", Color("cfe2ff"), 26, 1.0, Vector2(0, -50), 0.8)
		hitstop(float(jb["hitstop"]))
		add_trauma(float(jb["trauma"]), push)
		edge_flash(Color(0.35, 0.6, 1.0), float(jb["flash"]) * 2.0)
	if dmg > 0.0:
		var jh := Juice.ev("hurt")
		_perde_vida(minf(dmg, GameData.hp))
		GameData.hp = maxf(0.0, GameData.hp - dmg)
		for k in 3:
			fx.bolt(hp_pos + Vector2(-70 + k * 40, -60), hp_pos + Vector2(-30 + k * 40, 60), Color(1, 0.5, 0.45), 0.25)
		fx.text(hp_pos + Vector2(-50, -30), "-%d" % int(round(dmg)), Color("ff6a5a"), 50, 1.1, Vector2(-30, -90), 1.1, -0.08, Color(1, 0.2, 0.1, 0.35))
		fx.sparks(hp_pos, Color(1, 0.8, 0.7), 10, 500, 0.3, push, 0.8)
		fx.sparkles(hp_pos, Color(1, 0.9, 0.6), 6, 60, 0.6)
		fx.dust(_to_fx(HERO_POS), 6, 60, 26, 0.6)
		_actor_hit(hero, minf(1.0, dmg / 25.0 + 0.3))
		if cav:
			_actor_hit(cav.ator, minf(0.7, dmg / 40.0 + 0.2))
		Vibra.ev("hurt")
		hitstop(float(jh["hitstop"]))
		add_trauma(float(jh["trauma"]), push)
		zoom_punch(float(jh["zoom"]), hp_pos)
		edge_flash(Color(1, 0.12, 0.08), float(jh["flash"]) * 1.6, 0.12)
		Sfx.play("slash")
		Sfx.play("hit", 0.8)
		Sfx.impact(0.8, 0.9, 0.0)
	_update_ui()
	if hooks:
		hooks.after_attack()


## Telegrafia: {"text", "dmg" (próximo ataque, antes do escudo), "ability", "warn"}.
func _enemy_ability_preview() -> Dictionary:
	if hooks == null:
		return {"text": "", "dmg": 0, "ability": "", "warn": false}
	return hooks.preview()


# ---------------- desafios de toque ----------------

## Opções > Desafios de toque: 0 = normal, 1 = fácil, 2 = desligado (metade do bônus, sem tocar).
func _qte_mode() -> int:
	return int(GameData.settings.get("touch_qte", 0))


func _qte_robot() -> bool:
	return GameData.autotest or _demo


func _start_qte(id: String, pos: Vector2, strike_lead: float, slow := 1.0) -> Node2D:
	var q = Qte.new()
	q.setup(id, strike_lead, _qte_mode() == 1, slow)
	q.position = pos
	if _qte_robot():
		q.robot = 1.0
	fx.get_parent().add_child(q)
	return q


## Explica o desafio na primeira vez, com o jogo parado.
func _qte_tutorial(key: String, title: String, text: String, art: String) -> bool:
	if GameData.seen_story.has(key) or _qte_robot() or _qte_mode() == 2 and key.begins_with("qte"):
		return false
	GameData.seen_story[key] = true
	GameData.save_game()
	var g = Guide.open(self, [{"title": title, "text": text, "art": Art.rect(art, Vector2(150, 150)), "ok": "Vamos lá!"}])
	await g.closed
	return true


func _defense_qte(en: Node2D) -> void:
	qte = null
	if _qte_mode() == 2 or (GameData.autotest and not GameData.args.has("qte")):
		return
	if not Unlocks.has("toques"):
		return
	var first: bool = await _qte_tutorial("qte_def", "Defenda-se!", "Toque na tela quando o anel dourado encostar no escudo: você bloqueia 20% do golpe. Errar não piora nada.", "p1")
	await _aviso_defesa()
	var lead := 0.45
	if en.has_method("attack_lead"):
		lead = en.attack_lead()
	qte = _start_qte(hooks.qte_id(), _hero_pos() + Vector2(20, -20), lead, 1.5 if first else 1.0)
	await qte.lead


## Meio segundo de aviso antes do anel: "!" sobre o bicho, brilho na borda e vibração.
func _aviso_defesa() -> void:
	if _qte_robot():
		return
	while board.busy:
		await get_tree().process_frame
	var top := _to_fx(ENEMY_POS + Vector2(0, -330) * ACTOR_S)
	fx.text(top, "!", Color("ffd24a"), 110, 0.7, Vector2(0, -20), 1.6, 0.0, Color(1, 0.5, 0.1, 0.5))
	fx.ring(top, Color("ffd24a"), 120, 10, 0.4)
	edge_flash(Color(1.0, 0.75, 0.2), 0.45, 0.25)
	Vibra.ev("block")
	Sfx.play("intent", 1.2, -2.0)
	fx.text(_hero_pos() + Vector2(60, -260), "Defenda!", Color("ffe7a0"), 40, 0.8, Vector2(0, -20), 1.0)
	await get_tree().create_timer(0.55).timeout


## Parte do golpe bloqueada pelo toque (0 = errou).
func _qte_block() -> float:
	if _qte_mode() == 2:
		return Qte.BLOCK * 0.5
	if qte and is_instance_valid(qte):
		qte.fecha()
		if qte.completo and qte.marks.size() >= 3:
			return Qte.BLOCK_TUDO
		return Qte.BLOCK if qte.ok else 0.0
	return 0.0


# ---------------- habilidade ----------------

func _on_skill() -> void:
	if ended or meter < CHEIO or not Unlocks.has("disparo"):
		return
	if board.busy or board.locked or enemy.get("dead", false):
		# o toque não se perde: dispara assim que as peças pararem
		_fila = "arco"
		_update_ui()
		return
	board.locked = true
	meter = maxf(0.0, meter - 1.0)
	hooks.on_skill()
	_update_ui()
	var id := GameData.power_id()
	# 1) cada poder tem a sua preparação (poderes.gd)
	await poderes.prepara(id)
	if "segura" in hero:
		hero.segura = true      # a corda só solta depois do toque
	# 2) mira: o toque no momento certo deixa o tiro mais forte (errar não tira nada)
	skill_mult = 1.0
	if _qte_mode() == 2:
		skill_mult = 1.15
	elif not GameData.autotest or GameData.args.has("qte"):
		var first: bool = await _qte_tutorial("qte_sk", "Disparo Certeiro", "Toque quando o anel encostar na mira. Quanto mais certeiro, mais forte a flecha!", "it_b_perf")
		var q := _start_qte("mira", _enemy_hit_pos(), 0.0, 1.5 if first else 1.0)
		q.color = {"corda": Color("f0c070"), "solar": Color("ffe27a")}.get(id, Color("c9a6ff"))
		await q.done
		skill_mult = [1.0, 1.2, 1.35][clampi(q.best, 0, 2)]
	if enemy_node and enemy_node.has_method("anticipate"):
		enemy_node.anticipate(false)
	# 3) o tiro; o dano entra no instante do impacto
	in_flight += 1
	await poderes.solta(id, _skill_hit.bind(id))
	await _wait_flight()
	await _reage(id)
	if "segura" in hero:
		hero.segura = false
	hero.pull = 0.0
	_zoom_hold_target = 0.0
	var tw3 := create_tween()
	tw3.tween_property(dim_rect, "color:a", 0.0, 0.3)
	if victory_pending:
		_victory()
		return
	if _cena50 == 1:
		_cena_sombra()
		return
	_refresh_intent()
	_update_ui()
	board.locked = false


func _skill_hit(id: String) -> void:
	in_flight = maxi(0, in_flight - 1)
	var p := _enemy_hit_pos()
	fx.dust(_to_fx(ENEMY_POS), 10, 120, 36, 0.9)
	_flash_node(enemy_node, Color.WHITE, 1.0, 0.3)
	var corda := id == "corda"
	var solar := id == "solar"
	var mult_poder := 0.6 if corda else (0.8 if solar else 1.0)
	hooks.acorda()
	hooks.racha_couraca(2 if solar else 1)
	if solar:
		# a luz do amuleto: dobro contra espectros (a Sombra resiste mais), desfaz a esquiva e clareia o escuro
		var luz_alvo := bool(enemy.get("espectro", false))
		if luz_alvo:
			mult_poder *= 1.6 if _enemy_id == "sombra_final" else 2.0
		enemy["dodge"] = 0
		board.clareia_tudo(3)
		fx.text(p + Vector2(0, -210), "Luz do amuleto!" if not luz_alvo else "A luz queima a sombra!", Color("fff0b0"), 36, 1.4)
	if desp_t > 0:
		golpes_desp.impacto(id)
	# desperto, cada poder ganha um efeito a mais (o da Corda é 1 turno extra)
	if desp_t > 0 and solar:
		var cura := GameData.max_hp() * 0.15
		GameData.hp = minf(GameData.max_hp(), GameData.hp + cura)
		fx.text(_hero_pos() + Vector2(-40, -190), "+%d" % int(round(cura)), Color("7dff8f"), 36, 1.2)
		fx.sparkles(_hero_pos(), Color("ffe27a"), 16, 90, 0.9)
	elif desp_t > 0 and not corda:
		meter = minf(2.0, meter + 0.4)
		fx.text(_ctrl_pos(skill_btn) + Vector2(0, -100), "+40%", Color("ffe27a"), 30, 1.1)
	var dmg := roundf(GameData.skill_dmg() * skill_mult * mult_poder)
	if corda and not enemy.get("dead", false) and int(enemy.get("every", 0)) > 0:
		var tur := 3 if desp_t > 0 else 2
		countdown += tur
		_corda_t = tur
		hooks.cancela_investida()
		fx.text(p + Vector2(0, -200), tr("Preso! +%d turnos") % tur, Color("ffe0a0"), 34, 1.4)
		_refresh_intent()
	if skill_mult > 1.0:
		fx.text(p + Vector2(0, -278), "Tiro perfeito! +35%" if skill_mult > 1.3 else tr("Boa mira! +%d%%") % int(round((skill_mult - 1.0) * 100)), Color("ffe08a"), 40, 1.3, Vector2(0, -40), 1.2, -0.03, Color(1, 0.75, 0.2, 0.4))
	var lethal := float(enemy.get("hp_cur", 0.0)) <= dmg
	_damage_enemy(dmg, true)
	if not lethal:
		Vibra.ev("skill")
		hitstop(float(Juice.ev("skill")["hitstop"]))


## Depuração (capturas): dispara sequências de efeitos sob demanda.
## "sk" = Disparo Certeiro; "win" = golpe final + vitória + Chuva de Flechas; "atk" = ataque inimigo com escudo.
func debug_demo(mode: String) -> void:
	_demo = true
	# começa junto com as capturas (que iniciam 2,2 s após o setup) e depois da introdução
	await get_tree().create_timer(1.95).timeout
	while not intro_done or board.busy:
		await get_tree().process_frame
	board.locked = true
	match mode:
		"sk", "win":
			if mode == "win":
				enemy.hp_cur = 6.0
				enemy_bar.set_value(enemy.hp_cur, true)
				moves_left = 6
			meter = 1.0
			board.locked = false
			board.busy = false
			_on_skill()
		"atk":
			block = 6.0
			countdown = 1
			_refresh_intent()
			_update_ui()
			await get_tree().create_timer(0.5).timeout
			await _enemy_attack()
			countdown = int(enemy.every)
			_refresh_intent()
			_update_ui()


# ---------------- fim de fase ----------------

func _victory() -> void:
	if ended:
		return
	ended = true
	board.locked = true
	_fila = ""
	_refresh_intent()
	await get_tree().create_timer(0.55).timeout
	if n == 100:
		# sem festa: a fase fecha em silêncio
		await get_tree().create_timer(1.6).timeout
		_fecha_fase()
		return
	var bonus_moves := 0
	# "Chuva de Flechas!" (Sugar Crush): pura celebração; moedas = as já previstas
	var mid: float = board.position.y + board.board_size().y * 0.35
	fx.text(Vector2(450, mid), "VITÓRIA!", UiKit.GOLD, 84, 1.6, Vector2(0, -12), 1.6, -0.03, Color(1, 0.75, 0.2, 0.45))
	Sfx.play("fanfare", 1.0, -2.0)
	edge_flash(Color(1, 0.85, 0.4), 0.4, 0.2)
	var n_rain := 3 + mini(3, best_combo / 2)
	if moves_left > 0:
		bonus_moves = moves_left
		n_rain = mini(bonus_moves, 14)
		fx.text(Vector2(450, mid + 110), tr("Chuva de Flechas! +%d moedas") % (bonus_moves * 3), Color("ffe08a"), 40, 2.0, Vector2(0, -20), 0.9, 0.0, Color(1, 0.7, 0.2, 0.3))
	else:
		fx.text(Vector2(450, mid + 110), "Chuva de Flechas!", Color("ffe08a"), 40, 1.6, Vector2(0, -20), 0.9, 0.0, Color(1, 0.7, 0.2, 0.3))
	var rain_t: float = board.finale_blast(n_rain)
	await get_tree().create_timer(minf(rain_t, 3.2) + 0.25).timeout
	if bonus_moves > 0:
		coins_gained += bonus_moves * 3
		_update_ui()
	_fecha_fase()


## Estrelas, prêmios e progresso da fase vencida; depois, a janela do resultado.
func _fecha_fase() -> void:
	var mh := GameData.max_hp()
	var hp_ratio := GameData.hp / mh
	var s := 1
	var reasons := [["", true]]
	var has_obj := int(st.ice) > 0 or int(st.collect) > 0
	if has_obj:
		var ok: bool = (board.ice_left() == 0 or int(st.ice) == 0) and collected >= int(st.collect)
		var txt := "Para mais uma estrela: quebre todo o gelo." if int(st.ice) > 0 else "Para mais uma estrela: leve todas as bolotas ao fundo."
		reasons.append([txt, ok])
		if ok:
			s += 1
	else:
		reasons.append(["Para mais uma estrela: faça um combo x3.", best_combo >= 3])
		if best_combo >= 3:
			s += 1
	if int(st.tochas) > 0 or int(st.cipos) > 0 or int(st.pedras) > 0:
		# fases com mecânica do lugar trocam o combo x3 pelo objetivo dela
		if not has_obj:
			reasons.pop_back()
			if best_combo >= 3:
				s -= 1
			var feito: bool
			var txt: String
			if int(st.tochas) > 0:
				feito = _tochas_ok
				txt = "Para mais uma estrela: acenda todas as tochas."
			elif int(st.cipos) > 0:
				feito = board.cipo_left() == 0
				txt = "Para mais uma estrela: limpe todos os esporos." if int(st.esporos) > 0 else "Para mais uma estrela: corte todos os cipós."
			else:
				feito = board.pedras_left() == 0
				txt = "Para mais uma estrela: quebre todas as pedras."
			reasons.append([txt, feito])
			if feito:
				s += 1
	reasons.append(["Para mais uma estrela: termine com 60% da saúde.", hp_ratio >= 0.6])
	if hp_ratio >= 0.6:
		s += 1
	hooks.on_victory(s)
	GameData.tally_add(n, 0, game_time)
	GameData.loss_row.erase(str(n))
	var first := GameData.stage_stars(n) == 0
	var reward_coins := coins_gained + GameData.ouro_fase(n, first)
	var heal := mh * 0.15
	var hp_before := GameData.hp
	GameData.hp = minf(mh, GameData.hp + heal)
	var act_end := n == 100          # fim do Ato 2: a Sombra se desfaz e a história segue para Alcor
	if act_end:
		GameData.hp = mh
	GameData.coins += reward_coins
	nivel_antes = GameData.hero_level()
	GameData.xp += GameData.XP_WIN if first else GameData.XP_AGAIN
	drops["palha"] = int(drops.get("palha", 0)) + GameData.palha_da_fase(n)
	star_extra = {}
	for k in drops:
		star_extra[k] = GameData.star_bonus(int(drops[k]), s)
		drops[k] = int(drops[k]) + int(star_extra[k])
	for k in drops:
		GameData.add_mat(k, drops[k])
	if collected > 0:
		GameData.add_mat("bolota", collected)
	# itens garantidos do lugar (ervas-lua, mel): sempre a mesma quantidade
	var fixo: Dictionary = GameData.STAGE_BONUS.get(n, {})
	for k in fixo:
		GameData.add_mat(k, int(fixo[k]))
		drops[k] = int(drops.get(k, 0)) + int(fixo[k])
	var new_unlock := n + 1 if (n + 1 > GameData.unlocked and n < GameData.stages.size()) else 0
	GameData.unlocked = maxi(GameData.unlocked, mini(n + 1, GameData.stages.size()))
	if n == GameData.stages.size():
		GameData.act_done = true
	GameData.stars[str(n)] = maxi(GameData.stage_stars(n), s)
	# primeira vitória num chefe paga selos para a guilda
	var gd = load("res://scripts/guilda.gd")
	selos_ganhos = int(gd.marco(n)) if first and gd.liberada() else 0
	GameData.best_combo = maxi(GameData.best_combo, best_combo)
	GameData.save_game()
	if act_end and not GameData.autotest:
		await _sombra_desfaz()
	if n == 100:
		Sfx.play("chime", 0.5, -4.0)
	else:
		Sfx.play("win")
	if GameData.autotest:
		print("AUTOTEST win stage=%d stars=%d moves=%d left=%d hp=%.0f/%.0f combo=%d coins=%d dmg=%.0f est_min=%.1f" % [n, s, moves_used, moves_left, hp_before, mh, best_combo, reward_coins, total_damage, (game_time + moves_used * 2.5) / 60.0])
	_show_result(true, s, reasons, reward_coins, GameData.hp - hp_before, new_unlock, act_end)


## Fase 50. A Sombra "cai" fácil, fala, abre as asas e derruba Arch com um golpe só. A fase conta como
## vencida: a história é que termina mal.
func _cena_sombra() -> void:
	_cena50 = 2
	ended = true
	board.locked = true
	enemy["every"] = 0
	_refresh_intent()
	var p := _enemy_hit_pos()
	slowmo(0.5, 0.35)
	_zoom_hold_focus = p
	_zoom_hold_target = 0.05
	enemy_node.hurt(1.0)
	fx.dust(_to_fx(ENEMY_POS), 12, 120, 36, 0.9, Color(0.3, 0.2, 0.5, 0.7))
	Sfx.play("drum", 0.7)
	await get_tree().create_timer(0.9).timeout
	if not GameData.autotest and not GameData.seen_story.has("x50"):
		await main.show_story("x50")
	# transformação
	enemy_node.modulate = Color.WHITE
	var tw := create_tween()
	tw.tween_property(dim_rect, "color:a", 0.4, 0.8)
	Sfx.play("charge", 0.6)
	for i in 5:
		fx.converge(p, Color("9a6aff"), 26, 320 + i * 30, 0.4, 9.0)
		add_trauma(0.12 + 0.05 * i)
		Sfx.play("drum", 0.8 + 0.12 * i, -3.0)
		await get_tree().create_timer(0.34).timeout
	screen_flash(Color(0.75, 0.55, 1.0), 0.9)
	fx.onda(p, 520.0, 0.6)
	fx.feathers(p, Color("4a3a8a"), 26, 620, 18, 2.2)
	fx.ring(p, Color("b48aff"), 420, 24, 0.6)
	Sfx.play("bighit", 0.6)
	Sfx.play("roar", 0.4, 3.0)
	_enemy_id = "sombra_alada"
	enemy_node.queue_free()
	enemy_node = Actor.new()
	enemy_node.look = "sombra_alada"
	enemy_node.big = 1.12
	enemy_node.scale = Vector2(ACTOR_S, ACTOR_S)
	enemy_node.position = ENEMY_POS + Vector2(10, -26)
	enemy_node.attack_reach = maxf(60.0, (ENEMY_POS.x - HERO_POS.x) / (ACTOR_S * 1.12) - 130.0)
	world.add_child(enemy_node)
	world.move_child(enemy_node, hero.get_index() + 1)
	create_tween().tween_property(dim_rect, "color:a", 0.16, 0.7)
	enemy_name_lbl.text = "???"
	count_lbl.text = ""
	enemy_bar.max_v = 9999.0
	create_tween().tween_method(func(v): enemy_bar.set_value(v), 1.0, 9999.0, 0.9)
	hero.look_at_point(enemy_node.head_point())
	await get_tree().create_timer(1.5).timeout
	# o golpe
	enemy_node.anticipate(true)
	edge_flash(Color(0.5, 0.2, 0.9), 0.7, 0.6)
	await get_tree().create_timer(0.5).timeout
	enemy_node.hit_frame.connect(_golpe_final, CONNECT_ONE_SHOT)
	enemy_node.play_attack()
	await get_tree().create_timer(enemy_node.attack_lead() + 0.9).timeout
	var preto := ColorRect.new()
	preto.color = Color(0.01, 0.0, 0.03, 0.0)
	preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cl := CanvasLayer.new()
	cl.layer = 18
	add_child(cl)
	cl.add_child(preto)
	var tw2 := preto.create_tween()
	tw2.tween_property(preto, "color:a", 1.0, 1.1)
	await tw2.finished
	Sfx.play("lose", 0.8, -4.0)
	await get_tree().create_timer(0.7).timeout
	if not GameData.autotest and not GameData.seen_story.has("w50"):
		await main.show_story("w50")
	GameData.hp = maxf(GameData.hp, GameData.max_hp() * 0.7)
	_fecha_fase()


func _golpe_final() -> void:
	var hp_pos := _hero_pos()
	hitstop(0.25)
	slowmo(0.9, 0.25)
	add_trauma(1.0, Vector2(-1, 0.2))
	screen_flash(Color(0.9, 0.8, 1.0), 1.0)
	fx.onda(hp_pos, 520.0, 0.6)
	fx.shards(hp_pos, Color("8a5aff"), 34, 900, 16, 1.0, Vector2(-1, -0.2), 1.6)
	fx.feathers(hp_pos, Color("4a3a8a"), 16, 520, 16, 1.8)
	fx.text(hp_pos + Vector2(20, -120), "-9999", Color("ff5a6a"), 92, 1.8, Vector2(-10, -50), 1.4, -0.08, Color(1, 0.1, 0.3, 0.45))
	Sfx.play("bighit", 0.5, 3.0)
	Sfx.play("shield_break", 0.7)
	hp_bar.set_value(0.0)
	hero.hurt(1.5)
	var tw := hero.create_tween().set_parallel()
	tw.tween_property(hero, "position", hero.position + Vector2(-60, 10), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(hero, "rotation", -1.35, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Acabaram as jogadas: um anúncio premiado vale +5 (uma vez por fase). Devolve true se continuar.
func _offer_moves() -> bool:
	if extra_used or not Ads.ready() or not Unlocks.has("vila"):
		return false
	extra_used = true
	board.locked = true
	var layer := CanvasLayer.new()
	layer.layer = 22
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.62)
	var win := UiKit.window("Acabaram as jogadas!", 760, "danger", 32)
	UiKit.center_in(root, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 16)
	v.add_child(Art.rect("ui_passos", Vector2(150, 150)))
	var out := [0]
	var ad := UiKit.video_button(tr("+%d jogadas") % 5, Vector2(560, 84))
	ad.pressed.connect(func(): out[0] = 1)
	v.add_child(ad)
	v.add_child(UiKit.ink("1 anúncio. É opcional.", 18, UiKit.INK_SOFT))
	var no := UiKit.button("Encerrar a fase", Vector2(420, 66), false, 23)
	no.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	no.pressed.connect(func(): out[0] = 2)
	v.add_child(no)
	UiKit.keys(win, {KEY_ESCAPE: no})
	UiKit.pop_in(win)
	while out[0] == 0:
		await get_tree().process_frame
	var ok := false
	if out[0] == 1:
		ad.disabled = true
		ok = await Ads.rewarded("jogadas")
	layer.queue_free()
	if ok:
		moves_left += 5
		_update_ui()
		board.locked = false
		Sfx.play("heal", 1.2)
		fx.text(_board_top() + Vector2(0, 120), tr("+%d jogadas") % 5, UiKit.GOLD, 60, 1.4)
	return ok


func _defeat(no_moves: bool) -> void:
	if ended:
		return
	if no_moves and not GameData.autotest and await _offer_moves():
		return
	if not no_moves and not GameData.autotest and await _offer_revive():
		return
	if ended:
		return
	ended = true
	board.locked = true
	Sfx.play("lose")
	var kept := maxi(coins_gained, 0) / 2
	hooks.on_defeat()
	GameData.tally_add(n, 1, game_time)
	GameData.pay_loss()
	_prepara_ajuda()
	GameData.coins += kept
	GameData.hp = maxf(GameData.hp, GameData.max_hp() * 0.7)
	GameData.save_game()
	if GameData.autotest:
		print("AUTOTEST lose stage=%d reason=%s enemy_hp=%.0f/%.0f wave=%d moves=%d" % [n, "moves" if no_moves else "hp", float(enemy.get("hp_cur", 0)), float(enemy.get("hp", 0)), wave, moves_used])
	var tw := hero.create_tween()
	tw.tween_property(hero, "modulate", Color(0.5, 0.5, 0.5, 1), 0.5)
	await get_tree().create_timer(0.8).timeout
	_show_result(false, 0, [["Acabaram as jogadas." if no_moves else "Arch precisou recuar.", false]], kept, 0.0, 0, false)


## Duas derrotas seguidas na mesma fase: um consumível de presente e uma melhoria que já dá para pagar.
func _prepara_ajuda() -> void:
	var k := str(n)
	GameData.loss_row[k] = int(GameData.loss_row.get(k, 0)) + 1
	_ajuda = {}
	if int(GameData.loss_row[k]) < 2 or not Unlocks.has("vila"):
		return
	if int(GameData.loss_row[k]) % 2 == 0 and Unlocks.has("consumiveis"):
		var id: String = ["b_capa", "b_perf", "b_cha", "b_isca"][(int(GameData.loss_row[k]) / 2 - 1) % 4]
		GameData.add_mat(id, 1)
		GameData.next_booster = id
		_ajuda["item"] = id
	var m := Meta.sugestao()
	if m != "":
		_ajuda["peca"] = m


## Resultado: estrelas, o que faltou (se faltou), o que ganhou e Continuar.
func _show_result(win: bool, s: int, reasons: Array, reward: int, _healed: float, new_unlock: int, act_end: bool) -> void:
	const Hud = preload("res://scripts/ui_hud.gd")
	Ads.battle_done()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var d := UiKit.dim(root, 0.0)
	var tw0 := d.create_tween()
	tw0.tween_property(d, "color:a", 0.66, 0.3)
	if win and n != 100:
		# os mesmos raios de luz do baú, nascendo atrás da janela
		var rays := ColorRect.new()
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var rm := ShaderMaterial.new()
		rm.shader = Shader.new()
		rm.shader.code = preload("res://scripts/reward_show.gd").RAYS.replace("uniform float clock = 0.0;", "").replace("clock *", "TIME *").replace("clock * ", "TIME * ")
		rm.set_shader_parameter("aspect", Lay.h() / 900.0)
		rm.set_shader_parameter("center", Vector2(0.5, 0.36))
		rays.material = rm
		root.add_child(rays)
		rays.create_tween().tween_method(func(v): rm.set_shader_parameter("power", v), 0.0, 1.15, 0.5)
	var titulo := "Vitória!"
	if act_end:
		titulo = "A Sombra caiu!"
	elif n == 50:
		titulo = "A Sombra escapou..."
	var panel := UiKit.window(titulo if win else "Quase!", 780, ("wood" if n == 100 else "gold") if win else "danger", 48)
	var cc := UiKit.center_in(root, panel)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(panel)
	v.add_theme_constant_override("separation", 16)
	var stars_w = Widgets.Stars.new()
	stars_w.count = 3
	stars_w.custom_minimum_size = Vector2(560, 180)
	stars_w.star_size = 68
	stars_w.anim = [1.0, 1.0, 1.0]
	stars_w.lit = 0
	var miss := reasons.filter(func(r): return not bool(r[1]))
	if win:
		v.add_child(stars_w)
		# só o que faltou para a estrela que não veio
		if not miss.is_empty():
			v.add_child(UiKit.wrap(UiKit.ink(str(miss[0][0]), 20, UiKit.INK_SOFT), 660.0))
	else:
		v.add_child(UiKit.wrap(UiKit.ink(str(reasons[0][0]), 24, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true), 660.0))
	if win and GameData.hero_level() > nivel_antes and Unlocks.has("obras"):
		v.add_child(UiKit.ink(tr("Arch subiu para o nível %d!") % GameData.hero_level(), 24, UiKit.P_ACTION, HORIZONTAL_ALIGNMENT_CENTER, true))
	# recompensas em quadros grandes
	var rew := UiKit.flow(12, 712.0)
	v.add_child(rew)
	var tiles := {}
	if Unlocks.has("vila") or not win:
		tiles["coins"] = Widgets.tile("coins", "+0", 0, 128.0, Callable(), true)
	var all_drops := {}
	var lado := 128.0 if drops.size() + (1 if collected > 0 else 0) <= 4 else 108.0
	if win and Unlocks.has("itens"):
		all_drops = drops.duplicate()
		if collected > 0:
			all_drops["bolota"] = collected
		for k in all_drops:
			tiles[k] = Widgets.tile(k, "+%d" % int(all_drops[k]), 0, lado, Callable(), true)
	if win and selos_ganhos > 0:
		tiles["selo"] = Widgets.tile("selo", "+%d" % selos_ganhos, 0, lado, Callable(), true)
	for k in tiles:
		rew.add_child(tiles[k])
	rew.visible = not tiles.is_empty()
	var coin_l: Label = tiles["coins"].get_child(1) if tiles.has("coins") else null
	# dobrar os itens com 1 anúncio
	if win and not all_drops.is_empty() and Ads.ready() and Unlocks.has("colheita"):
		var dbl := UiKit.video_button("Dobrar itens", Vector2(460, 74))
		dbl.pressed.connect(_double_drops.bind(dbl, all_drops, tiles))
		v.add_child(dbl)
	if not win and not _ajuda.is_empty():
		v.add_child(_bloco_ajuda())
	var primary: Button
	var btns := UiKit.hbox(16)
	if win:
		primary = UiKit.button("Continuar" if not act_end else "Ir para Alcor", Vector2(480, 88), true, 34)
		primary.pressed.connect(_leave.bind({"cidade": true} if act_end else {"unlocked": new_unlock, "open": n + 1 if n < GameData.stages.size() else 0}))
	else:
		var mapa := UiKit.button("Mapa", Vector2(220, 80), false, 26)
		mapa.pressed.connect(_leave.bind({}))
		btns.add_child(mapa)
		primary = UiKit.button("Tentar de novo", Vector2(440, 88), true, 30)
		primary.pressed.connect(func():
			if not GameData.can_play():
				Lives.open(self)
			else:
				main.goto_battle(n))
		UiKit.keys(root, {KEY_ESCAPE: mapa})
	btns.add_child(primary)
	v.add_child(btns)
	UiKit.keys(root, {KEY_ENTER: primary, KEY_SPACE: primary})
	UiKit.pop_in(panel)
	# as estrelas batem uma a uma; as moedas contam
	if win:
		stars_w.anim = [0.0, 0.0, 0.0]
		stars_w.lit = 3
		stars_w.queue_redraw()
		await get_tree().create_timer(0.25).timeout
		for i in 3:
			await get_tree().create_timer(0.3).timeout
			if i < s:
				var tws := stars_w.create_tween()
				tws.tween_method(_star_anim.bind(stars_w, i), 3.0, 0.82, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tws.tween_method(_star_anim.bind(stars_w, i), 0.82, 1.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				await get_tree().create_timer(0.16).timeout
				Sfx.play("star", 1.0 + i * 0.15)
				Vibra.ev("star")
				Sfx.play("thud", 1.2 + i * 0.1, -4.0)
				var sp := stars_w.get_global_rect().get_center() + Vector2((i - 1) * stars_w.star_size * 2.3, -stars_w.star_size * 0.3 if i == 1 else 0.0)
				_star_fx(root, sp)
			else:
				stars_w.lit = s
				var tws2 := stars_w.create_tween()
				tws2.tween_method(_star_anim.bind(stars_w, i), 0.4, 1.0, 0.2)
		stars_w.lit = s
		stars_w.queue_redraw()
	if coin_l:
		for i in 25:
			coin_l.text = "+" + UiKit.fmt_int(reward * i / 24.0)
			if i % 3 == 0:
				Sfx.play("coin", 1.0 + i * 0.02, -12.0)
			await get_tree().create_timer(0.025).timeout
	if win:
		UiKit.pulse(primary, 1.05, 1.1)
	if GameData.autotest and not GameData.args.has("shots"):
		await get_tree().create_timer(0.3).timeout
		main.autotest_next(n, win)


func _bloco_ajuda() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(UiKit.divider(640))
	if _ajuda.has("item"):
		var h := UiKit.hbox(14)
		v.add_child(h)
		h.add_child(Widgets.tile(_ajuda["item"], "+1", 1, 104.0, Callable(), true))
		var t := UiKit.wrap(UiKit.ink(tr("Presente da Vó Ilda: %s. Já está separado para a próxima tentativa.") % tr(str(GameData.MATERIALS[_ajuda["item"]]["name"])), 20, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT), 480.0)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
	if _ajuda.has("peca"):
		var id: String = _ajuda["peca"]
		var h := UiKit.hbox(14)
		v.add_child(h)
		h.add_child(Art.rect("eq_" + id, Vector2(84, 84)))
		var t := UiKit.wrap(UiKit.ink(tr("Você já pode melhorar: %s") % tr(str(GameData.upgrade_def(id)["name"])), 20, UiKit.P_BUY, HORIZONTAL_ALIGNMENT_LEFT, true), 270.0)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
		var b := UiKit.button("Melhorar", Vector2(220, 66), false, 23, "buy")
		b.name = "AjudaMelhorar"
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			if GameData.upg(id) < GameData.vila_teto():
				main.goto_village("equip")
			else:
				main.goto_city("treino"))
		h.add_child(b)
	return v


## Faíscas da estrela, por cima da janela (o fx da batalha fica atrás dela).
func _star_fx(root: Control, at: Vector2) -> void:
	var f = Fx.new()
	root.add_child(f)
	f.sparkles(at, UiKit.GOLD, 16, 60)
	f.burst(at, Color(1, 0.9, 0.5), 14, 420, 9, 0.6)
	f.ring(at, Color(1, 0.95, 0.7), 150, 10, 0.35)
	get_tree().create_timer(2.0).timeout.connect(func():
		if is_instance_valid(f):
			f.queue_free())


## Sai do resultado para o mapa. É o único lugar com intersticial (nunca antes de começar uma fase).
func _leave(params: Dictionary) -> void:
	if _leaving:
		return
	_leaving = true
	var key := "w%d" % n
	if n == 65 and params.has("unlocked") and not GameData.seen_story.has("cine_parede") and not GameData.args.has("qa") and not GameData.autotest:
		await main.toca_cine("parede")
	if params.has("unlocked") and GameData.STORY.has(key) and not GameData.seen_story.has(key):
		await main.show_story(key)
	else:
		await Ads.interstitial()
	# no teste, um convite para opinar depois de cada grande confronto (uma vez cada)
	if GameData.beta() and params.has("unlocked") and n in [5, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150] and not GameData.autotest and not GameData.seen_story.has("op%d" % n):
		GameData.seen_story["op%d" % n] = true
		GameData.save_game()
		await Opiniao.open(self, n, true).closed
	if params.get("cidade", false):
		main.goto_city("arvore" if GameData.awake_free() > 0 else "")
	else:
		main.goto_map(params)


var _leaving := false
var nivel_antes := 0


func _double_drops(b: Button, all_drops: Dictionary, tiles: Dictionary) -> void:
	b.disabled = true
	if not await Ads.rewarded("dobrar"):
		b.disabled = false
		return
	b.visible = false
	for k in all_drops:
		GameData.add_mat(k, int(all_drops[k]))
		var tl: Control = tiles[k]
		(tl.get_child(1) as Label).text = "+%d" % (int(all_drops[k]) * 2)
		tl.pivot_offset = tl.size * 0.5
		tl.scale = Vector2(1.4, 1.4)
		tl.create_tween().tween_property(tl, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	GameData.save_game()
	Sfx.play("fanfare", 1.2, -4.0)


func _star_anim(x: float, w: Control, i: int) -> void:
	w.anim[i] = x
	w.queue_redraw()


# ---------------- pausa ----------------

func toggle_pause() -> void:
	const Hud = preload("res://scripts/ui_hud.gd")
	if ended:
		return
	if pause_layer:
		_close_pause()
		return
	get_tree().paused = true
	Sfx.play("click", 0.8, -4.0)
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	pause_layer = Control.new()
	pause_layer.theme = UiKit.get_theme()
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(pause_layer)
	UiKit.dim(pause_layer, 0.62, _close_pause)
	var panel := UiKit.window("Pausado", 680, "wood", 34)
	UiKit.center_in(pause_layer, panel)
	var v := UiKit.body(panel)
	v.add_theme_constant_override("separation", 12)
	v.add_child(UiKit.ink(str(st.title), 20, UiKit.INK_SOFT))
	var b1 := UiKit.button("Continuar", Vector2(540, 74), true, 28)
	b1.pressed.connect(_close_pause)
	v.add_child(b1)
	UiKit.add_keycap(b1, "Esc")
	var b2 := UiKit.button("Opções", Vector2(540, 66), false, 24)
	b2.pressed.connect(func(): main.open_settings())
	v.add_child(b2)
	var bo := UiKit.button("Enviar opinião", Vector2(540, 66), false, 24)
	bo.pressed.connect(func(): Opiniao.open(self, n))
	v.add_child(bo)
	var b3 := UiKit.button("Desistir da fase", Vector2(540, 66), false, 24)
	Hud.arm_confirm(b3, "Toque de novo para desistir", _quit_stage)
	v.add_child(b3)
	if GameData.dev():
		var bd := UiKit.button("DEV: vencer agora", Vector2(540, 62), false, 22, "danger")
		bd.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		bd.pressed.connect(_dev_vencer)
		v.add_child(bd)
	UiKit.keys(pause_layer, {KEY_ESCAPE: b1, KEY_ENTER: b1, KEY_P: b1})
	UiKit.pop_in(panel)


## Modo desenvolvedor: fecha a fase como vencida, com as estrelas que a vida de agora der.
func _dev_vencer() -> void:
	get_tree().paused = false
	if pause_layer:
		pause_layer.get_parent().queue_free()
		pause_layer = null
	if ended:
		return
	ended = true
	board.locked = true
	_fecha_fase()


func _quit_stage() -> void:
	get_tree().paused = false
	pause_layer = null
	# sair sem ter jogado nada não custa vida nem conta como desistência
	if moves_used > 0:
		GameData.tally_add(n, 2, game_time)
		GameData.pay_loss()
		GameData.save_game()
	main.goto_map({})


func _close_pause() -> void:
	get_tree().paused = false
	if pause_layer:
		var layer := pause_layer.get_parent()
		pause_layer = null
		var tw := layer.create_tween()
		for c in layer.get_children():
			tw.parallel().tween_property(c, "modulate:a", 0.0, 0.12)
		tw.tween_callback(layer.queue_free)
