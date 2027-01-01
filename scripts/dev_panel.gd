extends Control
## Modo desenvolvedor: só no APK "Android dev" (feature "dev") ou com --dev no PC. Nunca vai para a loja.
## Pula para qualquer fase com um progresso parecido com o de quem jogou até lá, mexe nas melhorias,
## no nível de Arch, no lobo e nos recursos, e deixa reler qualquer conversa da história.

const UiKit = preload("res://scripts/ui_kit.gd")
const Lay = preload("res://scripts/lay.gd")
const Meta = preload("res://scripts/meta.gd")
const Unlocks = preload("res://scripts/unlocks.gd")

const ATALHOS := [1, 5, 10, 20, 21, 30, 36, 40, 45, 50, 51, 55, 56, 61, 66, 70, 71, 76, 81, 90, 95, 99, 100]
## Nível típico das peças ao chegar a cada fase (limitado pelo teto da fase).
const NIVEL_TIPICO := [[1, 0], [4, 1], [6, 2], [9, 3], [13, 4], [18, 5], [24, 6], [30, 7], [38, 8], [44, 9], [50, 10], [60, 11], [68, 12], [78, 13], [88, 14], [96, 15]]
const LOBO := ["Ferido", "Filhote", "Jovem", "Guardião", "do Eco", "da Serra"]

var main
var alvo := 50
var pular_historia := true
var corpo: VBoxContainer
var rolagem: ScrollContainer


static func on() -> bool:
	return OS.has_feature("dev") or GameData.args.has("dev")


func setup(m) -> void:
	main = m


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme = UiKit.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(self, 0.72)
	alvo = clampi(GameData.unlocked, 1, GameData.stages.size())
	var win := UiKit.window("Modo desenvolvedor", 820, "danger", 30)
	UiKit.center_in(self, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 10)
	rolagem = ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(768, minf(Lay.h() * 0.74, 1180.0))
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	corpo = VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 10)
	rolagem.add_child(corpo)
	var fechar := UiKit.button("Fechar e ir ao mapa", Vector2(520, 70), true, 24)
	fechar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fechar.pressed.connect(_fechar)
	v.add_child(fechar)
	UiKit.keys(self, {KEY_ESCAPE: fechar})
	_monta()


# ---------------- montagem ----------------

func _monta() -> void:
	var sv := rolagem.scroll_vertical
	for c in corpo.get_children():
		c.queue_free()
	_texto("Fase liberada %d · Nível de Arch %d (teto %d) · %s moedas · %d estrelas · Lobo: %s" % [
		GameData.unlocked, GameData.hero_level(), GameData.level_cap(), UiKit.fmt_int(GameData.coins), GameData.total_stars(), LOBO[GameData.pet]], 19)
	# --- pular fases
	_titulo("Ir para a fase")
	var linha := _linha()
	for d in [-10, -1]:
		linha.add_child(_botao(str(d), Vector2(96, 64), func(): _muda_alvo(d)))
	var al := UiKit.label(str(alvo), 40, UiKit.INK, 0, HORIZONTAL_ALIGNMENT_CENTER, true)
	al.custom_minimum_size = Vector2(130, 0)
	linha.add_child(al)
	for d in [1, 10]:
		linha.add_child(_botao("+%d" % d, Vector2(96, 64), func(): _muda_alvo(d)))
	var g := GridContainer.new()
	g.columns = 8
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	corpo.add_child(g)
	for f in ATALHOS:
		var b := _botao(str(f), Vector2(92, 56), func(): alvo = f; _monta())
		if f == alvo:
			b.theme_type_variation = "Primary"
		g.add_child(b)
	var ck := CheckBox.new()
	ck.text = "Marcar como vistas as histórias das fases anteriores"
	ck.button_pressed = pular_historia
	ck.add_theme_color_override("font_color", UiKit.INK)
	ck.add_theme_font_size_override("font_size", UiKit.fs(19))
	ck.toggled.connect(func(on): pular_historia = on)
	ck.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	corpo.add_child(ck)
	var ir := _botao("Ir para a fase %d com progresso de quem jogou até lá" % alvo, Vector2(780, 70), func(): estado(alvo, pular_historia); _feito("Progresso da fase %d pronto" % alvo))
	ir.theme_type_variation = "Primary"
	corpo.add_child(ir)
	corpo.add_child(_botao("Só liberar até a fase %d (o resto fica como está)" % alvo, Vector2(780, 62), func(): libera(alvo, pular_historia); _feito("Liberado até a fase %d" % alvo)))
	_texto("Progresso de quem jogou: estrelas, obras, melhorias no nível típico, lobo, arcos e capas, moedas e materiais da época. A história da própria fase continua para ver.", 16)
	# --- melhorias
	_titulo("Melhorias (teto da fase: %d)" % GameData.upg_cap())
	for u in GameData.UPGRADES:
		var h := _linha()
		var nm := UiKit.label(str(u.name), 21, UiKit.INK, 0)
		nm.custom_minimum_size = Vector2(330, 0)
		h.add_child(nm)
		var lv := UiKit.label("nível %d" % GameData.upg(u.id), 21, UiKit.INK, 0, HORIZONTAL_ALIGNMENT_CENTER, true)
		lv.custom_minimum_size = Vector2(140, 0)
		h.add_child(lv)
		var id: String = u.id
		h.add_child(_botao("−", Vector2(84, 58), func(): _poe_nivel(id, GameData.upg(id) - 1)))
		h.add_child(_botao("+", Vector2(84, 58), func(): _poe_nivel(id, GameData.upg(id) + 1)))
		h.add_child(_botao("15", Vector2(84, 58), func(): _poe_nivel(id, 15)))
	var h2 := _linha()
	h2.add_child(_botao("Todas no teto", Vector2(250, 60), func(): _todas(GameData.upg_cap())))
	h2.add_child(_botao("Todas no 15", Vector2(250, 60), func(): _todas(15)))
	h2.add_child(_botao("Zerar", Vector2(200, 60), func(): _todas(0)))
	# --- Arch, lobo, forja
	_titulo("Arch, lobo e forja")
	var hn := _linha()
	hn.add_child(UiKit.label("Nível", 21, UiKit.INK, 0))
	for d in [-10, -1, 1, 10]:
		hn.add_child(_botao(("+%d" % d) if d > 0 else str(d), Vector2(100, 58), func(): _poe_xp(d)))
	var hl := _linha()
	hl.add_child(UiKit.label("Lobo", 21, UiKit.INK, 0))
	for i in LOBO.size():
		var b := _botao(LOBO[i], Vector2(120, 58), func(): GameData.pet = i; _salva(), 17)
		if GameData.pet == i:
			b.theme_type_variation = "Primary"
		if i == 3:
			hl = _linha()   # em duas linhas: numa só, a janela passava da largura da tela
		hl.add_child(b)
	var hf := _linha()
	hf.add_child(_botao("Forjar todos os arcos e capas", Vector2(420, 60), _forja_tudo))
	hf.add_child(_botao("Árvore sem espera", Vector2(300, 60), func(): GameData.tree_lock = 0; _salva()))
	corpo.add_child(_botao("Despertar: %s" % ("aprendido" if GameData.awake.has("despertar") else "aprender agora"), Vector2(420, 60), func():
		if GameData.awake.has("despertar"):
			GameData.awake.erase("despertar")
		else:
			GameData.awake["despertar"] = 1
		_salva()))
	# --- recursos
	_titulo("Recursos")
	var hr := _linha()
	hr.add_child(_botao("+1.000 moedas", Vector2(250, 60), func(): GameData.coins += 1000; _salva()))
	hr.add_child(_botao("+10.000 moedas", Vector2(260, 60), func(): GameData.coins += 10000; _salva()))
	hr.add_child(_botao("+30 de cada item", Vector2(260, 60), _itens))
	var hv := _linha()
	hv.add_child(_botao("Vidas e saúde cheias", Vector2(320, 60), func(): GameData.lives = GameData.LIVES_MAX; GameData.hp = GameData.max_hp(); _salva()))
	hv.add_child(_botao("Presente do dia de novo", Vector2(340, 60), func(): GameData.daily_last = ""; _salva()))
	var hs := _linha()
	hs.add_child(_botao("Mostrar todos os segredos", Vector2(360, 60), func(): _segredos(true)))
	hs.add_child(_botao("Esconder segredos", Vector2(300, 60), func(): _segredos(false)))
	corpo.add_child(_botao("Rever tutoriais e dicas", Vector2(420, 60), _tutoriais))
	# --- anúncios
	_titulo("Anúncios")
	_texto(Ads.estado(), 18)
	var ha := _linha()
	for x in [["Vida", "vida"], ["Dobrar", "dobrar"], ["+5 jogadas", "jogadas"], ["Voltar à luta", "reviver"]]:
		ha.add_child(_botao(x[0], Vector2(176, 60), func(): _premiado(x[1])))
	var hi := _linha()
	hi.add_child(_botao("Entre fases", Vector2(250, 60), _entre_fases))
	hi.add_child(_botao("Perguntar a idade de novo", Vector2(330, 60), _idade))
	hi.add_child(_botao("Atualizar", Vector2(180, 60), _atualiza_anuncios))
	# --- história
	_titulo("Ler a história")
	_texto("m = antes da fase, w = depois da vitória, x e y = no meio da luta, c = Alcor.", 16)
	var gh := GridContainer.new()
	gh.columns = 7
	gh.add_theme_constant_override("h_separation", 6)
	gh.add_theme_constant_override("v_separation", 6)
	gh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	corpo.add_child(gh)
	var chaves: Array = GameData.STORY.keys()
	chaves.sort_custom(func(a, b): return _fase_da_chave(a) * 10 + _ordem_letra(a) < _fase_da_chave(b) * 10 + _ordem_letra(b))
	for k in chaves:
		gh.add_child(_botao(str(k), Vector2(104, 52), func(): _le(k), 18))
	await get_tree().process_frame
	rolagem.scroll_vertical = sv


func _titulo(t: String) -> void:
	corpo.add_child(UiKit.divider(760))
	corpo.add_child(UiKit.label(t, 26, Color("8a2a1a"), 0, HORIZONTAL_ALIGNMENT_CENTER, true))


func _texto(t: String, tam := 18) -> void:
	corpo.add_child(UiKit.wrap(UiKit.label(t, tam, UiKit.INK_SOFT, 0, HORIZONTAL_ALIGNMENT_CENTER), 730.0))


func _linha() -> HBoxContainer:
	var h := UiKit.hbox(8)
	corpo.add_child(h)
	return h


func _botao(t: String, tam: Vector2, f: Callable, fonte := 20) -> Button:
	var b := UiKit.button(t, tam, false, fonte)
	b.pressed.connect(f)
	return b


func _feito(t: String) -> void:
	Sfx.play("upgrade")
	_salva()
	UiKit.toast(self, t, Vector2(450, Lay.h() * 0.5))


func _salva() -> void:
	GameData.hp = minf(GameData.hp, GameData.max_hp())
	GameData.save_game()
	_monta()


func _fechar() -> void:
	GameData.save_game()
	get_parent().queue_free()
	if main:
		main.goto_map({})


# ---------------- ações ----------------

func _aviso(t: String) -> void:
	UiKit.toast(self, t, Vector2(450, Lay.h() * 0.2))


func _entre_fases() -> void:
	_aviso("Pedindo o anúncio...")
	var ok: bool = await Ads.forca_interstitial()
	_aviso("Anúncio entre fases mostrado" if ok else "Não carregou. Veja o motivo no texto de Anúncios")
	_monta()


func _idade() -> void:
	await Ads.ask_age()
	_aviso("Idade salva: %s" % GameData.settings.age)
	_monta()


func _atualiza_anuncios() -> void:
	_aviso("Consultando o Google...")
	Ads.recomeca()
	await get_tree().create_timer(4.0, true, false, true).timeout
	_monta()


func _premiado(lugar: String) -> void:
	_aviso("Pedindo o anúncio...")
	var ok: bool = await Ads.rewarded(lugar)
	_aviso("Prêmio entregue" if ok else "Sem prêmio. Se você não fechou o vídeo, veja o motivo no texto de Anúncios")
	_monta()


func _muda_alvo(d: int) -> void:
	alvo = clampi(alvo + d, 1, GameData.stages.size())
	_monta()


func _poe_nivel(id: String, lv: int) -> void:
	GameData.upgrades[id] = clampi(lv, 0, 15)
	if id == "vigor":
		GameData.hp = GameData.max_hp()
	_salva()


func _todas(lv: int) -> void:
	for u in GameData.UPGRADES:
		GameData.upgrades[u.id] = clampi(lv, 0, 15)
	GameData.hp = GameData.max_hp()
	_salva()


func _poe_xp(d: int) -> void:
	var alvo_lv := clampi(GameData.hero_level() + d, 1, 100)
	GameData.xp = (alvo_lv - 1) * GameData.XP_LEVEL
	GameData.hp = GameData.max_hp()
	_salva()


func _forja_tudo() -> void:
	for g in GameData.GEAR:
		GameData.gear[g["id"]] = 1
	_salva()


func _itens() -> void:
	for k in GameData.MATERIALS:
		GameData.mats[k] = int(GameData.mats.get(k, 0)) + 30
	_salva()


func _segredos(mostrar: bool) -> void:
	GameData.secrets = {}
	if mostrar:
		for id in GameData.SECRET_ORDER:
			GameData.secrets[id] = 1
	_salva()


func _tutoriais() -> void:
	for k in GameData.seen_story.keys():
		if str(k).begins_with("tut_") or str(k).begins_with("qte_") or str(k).begins_with("tip_") or str(k).begins_with("coach"):
			GameData.seen_story.erase(k)
	_salva()


func _le(k: String) -> void:
	if main:
		await main.show_story(k)


# ---------------- estados ----------------

static func _fase_da_chave(k: String) -> int:
	var digs := ""
	for ch in k:
		if ch >= "0" and ch <= "9":
			digs += ch
	return int(digs) if digs != "" else 0


static func _ordem_letra(k: String) -> int:
	return {"m": 0, "x": 1, "y": 2, "w": 3, "c": 4}.get(k.substr(0, 1), 5)


static func _nivel_tipico(n: int) -> int:
	var lv := 0
	for r in NIVEL_TIPICO:
		if n >= int(r[0]):
			lv = int(r[1])
	return lv


## Fase de cada arco e capa da Forja (os do Ato 2 trazem "req").
static func _fase_do_equip(g: Dictionary) -> int:
	if g.has("req"):
		return int(g["req"])
	return {"arco_longo": 43, "capa_musgo": 43, "arco_leve": 46, "capa_cinza": 46, "arco_osso": 49, "capa_mar": 49}.get(g["id"], 43)


## Histórias, tutoriais e cartões de antes da fase n ficam vistos; a da fase n continua para ver.
static func _marca_vistos(n: int, historia: bool) -> void:
	if historia:
		for k in GameData.STORY:
			var f := _fase_da_chave(k)
			if f < n and f > 0:
				GameData.seen_story[k] = true
	for i in range(1, n):
		GameData.seen_story["coach%d" % i] = true
		GameData.seen_story["op%d" % i] = true
	for r in GameData.region_of(n):
		GameData.seen_story["r%d" % r] = true
	for s in Unlocks.STEPS:
		if int(s["at"]) <= n:
			GameData.seen_story["novo_" + str(s["key"])] = true
	var tutoriais := {"qte_sk": 3, "tip_skill": 3, "qte_def": 4, "tip_intent": 4, "tip_moves": 10, "tip_ice": 6, "tip_bolota": 7, "farm": 8, "ex_la": 7, "tut_lobo": 22, "tut_pedra": 57, "tut_escuro": 62, "tut_vento": 86}
	for k in tutoriais:
		if n > int(tutoriais[k]):
			GameData.seen_story[k] = true


## Só libera: fases antes de n com pelo menos 1 estrela; o resto do progresso fica.
static func libera(n: int, historia := true) -> void:
	GameData.act_done = false
	GameData.unlocked = n
	for i in range(1, n):
		if GameData.stage_stars(i) == 0:
			GameData.stars[str(i)] = 1
	for k in GameData.stars.keys():
		if int(k) >= n:
			GameData.stars.erase(k)
	_marca_vistos(n, historia)
	GameData.save_game()


## Progresso de quem jogou até a fase n sem pressa: estrelas, obras, melhorias, lobo, forja e materiais da época.
static func estado(n: int, historia := true) -> void:
	var cfg: Dictionary = GameData.settings.duplicate(true)
	GameData.reset_progress(false)
	GameData.settings = cfg
	GameData.unlocked = n
	for i in range(1, n):
		GameData.stars[str(i)] = 2 if i % 4 == 0 else 3
	GameData.xp = (n - 1) * GameData.XP_WIN
	# obras: tudo o que a fase já permite, pago com estrelas
	var gastas := 0
	for b in Meta.BUILDINGS:
		var lv := 0
		for L in b["levels"]:
			if n >= int(L["req"]):
				lv += 1
				gastas += int(L["stars"])
		if lv > 0:
			GameData.buildings[b["id"]] = lv
	GameData.stars_spent = mini(gastas, GameData.total_stars())
	for u in GameData.UPGRADES:
		GameData.upgrades[u.id] = mini(_nivel_tipico(n), GameData.upg_cap())
	GameData.pet = 5 if n >= 88 else (4 if n >= 68 else (3 if n >= 55 else (2 if n >= 45 else (1 if n >= 38 else 0))))
	var arco := ""
	var capa := ""
	for g in GameData.GEAR:
		if n > _fase_do_equip(g):
			GameData.gear[g["id"]] = 1
			if g["slot"] == "arco":
				arco = g["id"]
			else:
				capa = g["id"]
	GameData.gear_on = {"arco": arco, "capa": capa}
	GameData.power = "solar" if n >= GameData.SOLAR_AT else "mira"
	GameData.coins = 200 + n * 35
	# materiais que as fases anteriores dão
	var vistos := {}
	for i in range(1, n):
		for k in GameData.stage_loot(i, 1):
			vistos[k] = true
	for k in vistos:
		GameData.mats[k] = 8 + n / 4
	if Unlocks.has("consumiveis"):
		for k in GameData.MATERIALS:
			if str(GameData.MATERIALS[k]["cat"]) == "booster":
				GameData.mats[k] = 2
	GameData.chests_opened = maxi(0, GameData.total_stars() / Meta.CHEST_STEP - 1)
	GameData.lives = GameData.LIVES_MAX
	GameData.hp = GameData.max_hp()
	_marca_vistos(n, historia)
	if Unlocks.has("missoes"):
		Meta.fill_quests()
	GameData.save_game()
