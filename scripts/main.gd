extends Node
## Controlador principal: troca de telas com transição, história nos marcos, configurações.

const Cinema = preload("res://scripts/cinema.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Loc = preload("res://scripts/loc.gd")
const Battle = preload("res://scripts/battle.gd")
const MapScreen = preload("res://scripts/map.gd")
const Village = preload("res://scripts/village.gd")
const City = preload("res://scripts/city.gd")
const Igreja = preload("res://scripts/igreja.gd")
const GuildaTela = preload("res://scripts/guilda_tela.gd")
const GuildaLuta = preload("res://scripts/guilda_luta.gd")
const SettingsPanel = preload("res://scripts/settings_panel.gd")
const Dialog = preload("res://scripts/dialog.gd")
const Meta = preload("res://scripts/meta.gd")
const TitleScreen = preload("res://scripts/title.gd")
const Lives = preload("res://scripts/lives.gd")

var current: Node
var top: CanvasLayer
var fade: ColorRect
var switching := false
var auto_retries := {}
var auto_log := []


func _ready() -> void:
	get_tree().root.theme = UiKit.get_theme()
	get_viewport().size_changed.connect(_check_resize, CONNECT_DEFERRED)
	top = CanvasLayer.new()
	top.layer = 100
	top.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(top)
	fade = ColorRect.new()
	fade.color = Color(0.03, 0.04, 0.03, 1)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fade)
	if GameData.args.has("perf"):
		_perf_loop()
	if GameData.args.has("perf") and GameData.args.has("demo") and not GameData.args.has("shots"):
		_perf_run()
	elif GameData.args.has("qa"):
		var qa = load("res://scripts/qa.gd").new()
		add_child(qa)
	elif GameData.args.has("shots"):
		_shots_run()
	elif GameData.autotest and GameData.args.has("guilda"):
		_robo_guilda()
	elif GameData.autotest:
		if GameData.args.has("ato2"):
			_estado_ato2(int(GameData.args.get("stage", "51")))
		elif GameData.args.has("tipico"):
			# progresso típico de quem chegou até a fase (o mesmo do painel do desenvolvedor)
			load("res://scripts/dev_panel.gd").estado(int(GameData.args.get("stage", "1")))
		_auto_buy(int(GameData.args.get("stage", "1")))
		goto_battle(int(GameData.args.get("stage", "1")))
	else:
		goto_title()


## Cortina de transição: escurece as bordas e fecha num círculo (íris), com a pena no centro.
class Iris extends Control:
	var amount := 0.0   # 0 = aberta, 1 = fechada
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS

	func set_amount(v: float) -> void:
		amount = v
		visible = v > 0.001
		queue_redraw()

	func _process(delta: float) -> void:
		if visible:
			t += delta
			queue_redraw()

	func _draw() -> void:
		var hh := maxf(size.y, 1600.0)
		var c := Vector2(450, hh * 0.5)
		var full := c.length() + 40.0
		var r := lerpf(full, 0.0, amount)
		var col := Color(0.06, 0.045, 0.03, 1.0)
		if r < 2.0:
			draw_rect(Rect2(0, 0, 900, hh), col)
		else:
			# anel grosso em vez de polígono "com furo" (evita falha de triangulação)
			var outer := full + 20.0
			draw_arc(c, (r + outer) * 0.5, 0, TAU, 96, col, outer - r + 4.0, false)
			draw_arc(c, r, 0, TAU, 64, Color("c9a54a"), 6.0, true)
		if amount > 0.85:
			# pena girando enquanto a tela troca
			var a := sin(t * 3.0) * 0.25 - 0.6
			var s := 34.0
			var f := PackedVector2Array()
			for i in 13:
				var k := float(i) / 12.0
				f.append(c + Vector2(lerpf(-1.0, 1.0, k), -sin(k * PI) * 0.32).rotated(a) * s)
			for i in range(11, 0, -1):
				var k := float(i) / 12.0
				f.append(c + Vector2(lerpf(-1.0, 1.0, k), sin(k * PI) * 0.28).rotated(a) * s)
			var alpha := clampf((amount - 0.85) / 0.15, 0.0, 1.0)
			draw_colored_polygon(f, Color(0.85, 0.82, 0.76, alpha))
			draw_line(c + Vector2(-1.2, 0).rotated(a) * s, c + Vector2(1.0, 0).rotated(a) * s, Color(0.45, 0.4, 0.35, alpha), 2.5, true)


var iris: Iris


func _switch(make: Callable) -> void:
	if switching:
		return
	switching = true
	get_tree().paused = false
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if iris == null:
		iris = Iris.new()
		iris.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		top.add_child(iris)
	var first := current == null
	if not first:
		var tw := iris.create_tween()
		tw.tween_method(iris.set_amount, 0.0, 1.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
	if current:
		current.queue_free()
		current = null
	Engine.time_scale = GameData.base_time_scale
	await get_tree().process_frame
	_built_h = get_viewport().get_visible_rect().size.y
	current = make.call()
	add_child(current)
	move_child(top, -1)
	if first:
		var tw2 := fade.create_tween()
		tw2.tween_property(fade, "color:a", 0.0, 0.35)
	else:
		fade.color.a = 0.0
		var tw3 := iris.create_tween()
		tw3.tween_method(iris.set_amount, 1.0, 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	switching = false
	_aviso_copia()


var _back_ms := -10000
var _built_h := 0.0


## Avisa uma vez, no mapa, que o progresso veio da cópia de segurança.
var _avisou := false

func _aviso_copia() -> void:
	if _avisou or not GameData.recovered or not is_instance_valid(current) or current.get_script() != MapScreen:
		return
	_avisou = true
	current.fx.text(Vector2(450, current.cam + get_viewport().get_visible_rect().size.y * 0.3), tr("Progresso recuperado da cópia de segurança."), UiKit.CREAM, 28, 3.5, Vector2.ZERO, 0.2)


## Botão/gesto "voltar" do Android: fecha janelas, pausa a batalha, sai da Vila;
## no mapa, só o segundo toque em seguida fecha o jogo.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		# atendeu o telefone ou trocou de app: a batalha espera pausada
		if is_instance_valid(current) and current.get_script() == GuildaLuta and current.pronto and not current.ended and current.pausa == null and not get_tree().paused:
			current.toggle_pause()
		if is_instance_valid(current) and current.get_script() == Battle and not current.ended and current.pause_layer == null and not get_tree().paused:
			current.toggle_pause()


func go_back() -> void:
	if switching or not is_instance_valid(current):
		return
	var modal := get_children().any(func(c): return c is CanvasLayer and c.layer >= 90 and c != top)
	if not modal and current.get_script() == Battle and Time.get_ticks_msec() - int(current.board.last_touch) < 700:
		return   # arrastou uma peça perto da borda: não é um "voltar" de verdade
	if not modal and current.get_script() == MapScreen and current.popup == null:
		var now := Time.get_ticks_msec()
		if now - _back_ms < 2500:
			get_tree().quit()
			return
		_back_ms = now
		current.fx.text(Vector2(450, current.cam + get_viewport().get_visible_rect().size.y * 0.72), tr("Toque em voltar de novo para sair"), UiKit.CREAM, 28, 2.2, Vector2.ZERO, 0.2)
		return
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.pressed = down
		Input.parse_input_event(e)


## A tela mudou de tamanho (barras do sistema sumiram, janela redimensionada): refaz mapa ou Vila.
func _check_resize() -> void:
	var hh := get_viewport().get_visible_rect().size.y
	if absf(hh - _built_h) < 6.0 or switching or not is_instance_valid(current) or GameData.args.has("shots"):
		return
	if current.get_script() == MapScreen and current.popup == null and current.params.get("story", "") == "":
		goto_map({})
	elif current.get_script() == Village:
		goto_village()
	elif current.get_script() == City:
		goto_city()
	elif current.get_script() == Igreja:
		goto_igreja()


func _unhandled_key_input(event: InputEvent) -> void:
	# reserva: Esc na Vila volta ao mapa (se a própria Vila não tratou a tecla)
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or switching:
		return
	if k.keycode == KEY_ESCAPE and current != null and current.get_script() in [Village, City, Igreja]:
		get_viewport().set_input_as_handled()
		goto_map({})


func _make_map(params: Dictionary) -> Node:
	var m = MapScreen.new()
	m.setup(self, params)
	return m


func _make_battle(n: int) -> Node:
	var b = Battle.new()
	b.setup(self, n)
	return b


func _make_village() -> Node:
	var v = Village.new()
	v.setup(self)
	return v


## --autotest --guilda=ninho [--eq=kaia,toras,mirela] [--nv=1] [--casa=teo] [--sempoder]: uma luta com o robô.
func _robo_guilda() -> void:
	const Guilda = preload("res://scripts/guilda.gd")
	GameData.guilda = {}
	var eq: Array = str(GameData.args.get("eq", "kaia,toras,mirela")).split(",")
	var casa: Array = Array(str(GameData.args.get("casa", "")).split(",", false))
	for x in eq + casa:
		Guilda.entra(x)
		Guilda.h(x)["xp"] = Guilda.xp_ate(int(GameData.args.get("nv", "1")))
		for n in ([3, 6, 9] if GameData.args.has("tal") else []):      # --tal=0|1: aprimoramentos já escolhidos
			if int(GameData.args.get("nv", "1")) >= n:
				Guilda.h(x)["tal"][str(n)] = int(GameData.args.tal)
	Guilda.e()["selo"] = 999
	Guilda.e()["salas"] = {"salao": 1, "cozinha": 1, "patio": int(GameData.args.get("patio", "10"))}
	var moch := Array(str(GameData.args.get("moch", "")).split(",", false))
	for k in moch:
		Guilda.ganha(k, 1)
	Guilda.parte(str(GameData.args.guilda), eq, moch)
	goto_guilda_luta(str(GameData.args.guilda))


func goto_title() -> void:
	_switch(func():
		var s = TitleScreen.new()
		s.setup(self)
		return s)


## Refaz a tela atual (troca de idioma). A batalha segue como está até a próxima tela.
func refresh_screen() -> void:
	if not is_instance_valid(current) or switching:
		return
	if current.get_script() == MapScreen:
		goto_map({})
	elif current.get_script() == Village:
		goto_village()
	elif current.get_script() == City:
		goto_city()
	elif current.get_script() == Igreja:
		goto_igreja()
	elif current.get_script() == TitleScreen:
		goto_title()


func goto_map(params: Dictionary = {}) -> void:
	_switch(_make_map.bind(params))


func goto_village(tab := "") -> void:
	_switch(func():
		var v = _make_village()
		if tab != "":
			v.set_meta("tab", tab)
		return v)


func goto_city(tab := "") -> void:
	_switch(func():
		var c = City.new()
		c.setup(self)
		if tab != "":
			c.set_meta("tab", tab)
		return c)


func goto_igreja() -> void:
	_switch(func():
		var c = Igreja.new()
		c.setup(self)
		return c)


## Guilda: a sede e a luta das missões. As missões não gastam vidas.
func goto_guilda(params := {}) -> void:
	_switch(func():
		var g = GuildaTela.new()
		g.setup(self, params)
		return g)


func goto_guilda_luta(m: String) -> void:
	_switch(func():
		var g = GuildaLuta.new()
		g.setup(self, m)
		return g)


## Começa a fase n: a vida só é cobrada na derrota ou na desistência (battle.gd). Sem vidas, abre a janela das vidas.
func goto_battle(n: int) -> void:
	if switching:
		return
	if not GameData.can_play() and not GameData.args.has("qa"):
		Lives.open(current if is_instance_valid(current) else self)
		return
	var key := "m%d" % n
	# cinemática antes da conversa, uma vez (dá para rever em Opções)
	var cine: String = CINE_ANTES.get(n, "")
	if cine != "" and not GameData.seen_story.has("cine_" + cine) and not GameData.args.has("qa") and not GameData.autotest:
		await toca_cine(cine)
	if GameData.STORY.has(key) and not GameData.seen_story.has(key):
		await show_story(key)
	_switch(_make_battle.bind(n))


const CINE_ANTES := {50: "farol", 56: "caverna", 100: "trono", 101: "festa", 104: "cinzas", 150: "tesouro"}


func toca_cine(id: String) -> void:
	await Cinema.toca(self, id)
	GameData.seen_story["cine_" + id] = true
	GameData.save_game()


func show_story(key: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var dlg = Dialog.new()
	dlg.setup(GameData.story(key))
	if key in ["w35", "m36", "w50", "m51", "w75", "w100", "m101", "w104"]:
		dlg.fundo = "alcor_ceu"
	layer.add_child(dlg)
	await dlg.finished
	layer.queue_free()
	GameData.seen_story[key] = true
	GameData.save_game()


## Modo desenvolvedor (APK "Android dev" ou --dev): abaixo das conversas, para poder reler a história.
func open_dev() -> void:
	get_tree().paused = false
	var layer := CanvasLayer.new()
	layer.layer = 85
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var p = load("res://scripts/dev_panel.gd").new()
	p.setup(self)
	layer.add_child(p)


func open_settings() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var p = SettingsPanel.new()
	layer.add_child(p)


# ---------------- teste automático ----------------

func _auto_buy(next_stage := 0) -> void:
	Meta.auto_step(next_stage)
	Meta.melhorar_tudo(GameData.upg_cap())      # o botão "Melhorar tudo" da Vila
	# como um jogador com moedas sobrando: compra na Loja o que mais falta
	if preload("res://scripts/unlocks.gd").has("loja"):
		if next_stage % 8 == 0:
			GameData.shop_day = ""      # umas 8 fases por dia
		for i in 12:
			var m := Meta.mais_falta()
			if m == "" or GameData.coins < 700 or not Meta.loja_compra(m, 1):
				break
		Meta.melhorar_tudo(GameData.upg_cap())
	var bought := true
	while bought:
		bought = false
		var best := ""
		var best_cost := 1 << 30
		for u in GameData.UPGRADES:
			if GameData.upg(u.id) >= GameData.upg_cap():
				continue
			var c := GameData.upgrade_cost(u)
			var score := GameData.upg(u.id) * 100000 + int(c.coins)
			if GameData.can_afford(c) and score < best_cost:
				best = u.id
				best_cost = score
		if best != "":
			GameData.buy_upgrade(best)
			bought = true
	# 0.12: o robô também usa a árvore (um ramo de cada vez), a forja do Ato 2 e a Flecha Solar
	var giro := 0
	while GameData.tree_free() > 0 and giro < 8:
		var el: String = GameData.TREE_ORDER[(GameData.tree_spent() + giro) % GameData.TREE_ORDER.size()]
		if not GameData.tree_up(el):
			giro += 1
	for g in ["arco_cristal", "capa_neve", "arco_longo", "capa_mar"]:
		var d: Dictionary = {}
		for x in GameData.GEAR:
			if x["id"] == g:
				d = x
		if not GameData.gear.has(g) and GameData.unlocked >= int(d.get("req", 0)) and GameData.can_afford(d["cost"]):
			GameData.forge_gear(g)
	if GameData.unlocked >= GameData.SOLAR_AT:
		GameData.power = "solar"
	# Ato 3: joias da capela na ordem maça, escudo, cavalo, armadura
	var foi := GameData.cav_aberto()
	while foi:
		foi = false
		for id in ["maca" if GameData.cav_arma == "maca" else "espadao", "torre", "galope", "armadura"]:
			if GameData.cav_up(id):
				foi = true
	if GameData.hp < GameData.max_hp() * 0.45:
		GameData.rest()


## Autoteste do Ato 2 sem jogar as 50 primeiras: um fim de Ato 1 plausível (peças no 10, lobo Guardião).
func _estado_ato2(n: int) -> void:
	GameData.reset_progress(false)
	GameData.autotest = true
	GameData.unlocked = n
	for i in range(1, n):
		GameData.stars[str(i)] = 2
	GameData.coins = 2500
	GameData.xp = 49 * GameData.XP_LEVEL + (n - 51) * GameData.XP_WIN
	GameData.mats = {"palha": 30, "pelagem": 20, "penas": 30, "couro": 16, "presa": 14, "ferro": 20 + (n - 51), "concha": 10, "manta": 3, "couro_cur": 3, "corda_ref": 3, "erva_lua": 8, "mel": 6}
	# o que as fases do Ato 2 já teriam dado até aqui
	for par in [["chifre", 53], ["seda", 57], ["fungo", 61], ["brasa", 65], ["cristal", 67], ["gelo_eterno", 71], ["pena_aguia", 51]]:
		GameData.mats[par[0]] = clampi((n - int(par[1])) * 3, 0, 40)
	GameData.coins = 2500 + (n - 51) * 160
	for u in GameData.UPGRADES:
		GameData.upgrades[u.id] = 10
	GameData.pet = 5 if n >= 86 else (4 if n >= 66 else 3)
	GameData.gear = {"arco_longo": 1, "capa_mar": 1}
	GameData.gear_on = {"arco": "arco_longo", "capa": "capa_mar"}
	GameData.buildings = {"estalagem": 3, "oficina": 3, "horta": 3, "curral": 3, "campo": 3, "torre": 3}
	GameData.hp = GameData.max_hp()
	for k in GameData.STORY:
		GameData.seen_story[k] = true


func autotest_next(n: int, win: bool) -> void:
	if win and n % 5 == 0:
		print("AUTOTEST pecas fase=%d teto=%d %s moedas=%d lobo=%d falta=%s" % [n, GameData.upg_cap(), str(GameData.upgrades), GameData.coins, GameData.pet, str(Meta.mais_falta())])
	auto_log.append("%d:%s" % [n, "W" if win else "L"])
	var last := int(GameData.args.get("to", str(n)))
	if not win:
		auto_retries[n] = int(auto_retries.get(n, 0)) + 1
		if GameData.args.has("seed"):
			GameData.args.seed = str(int(GameData.args.seed) + 1009)     # outra partida, não a mesma
		if auto_retries[n] >= 6 and GameData.args.has("insiste") and n < last:
			# segue em frente mesmo assim, para medir as outras fases
			GameData.stars[str(n)] = 1
			GameData.unlocked = maxi(GameData.unlocked, n + 1)
			_auto_buy(n + 1)
			goto_battle(n + 1)
			return
		if auto_retries[n] >= 6:
			_auto_finish()
			return
		_auto_buy(n)
		goto_battle(n)
		return
	if n >= last:
		_auto_finish()
		return
	_auto_buy(n + 1)
	goto_battle(n + 1)


func _auto_finish() -> void:
	print("AUTOTEST done: ", " ".join(auto_log))
	print("AUTOTEST upgrades=", GameData.upgrades, " coins=", GameData.coins, " mats=", GameData.mats)
	print("AUTOTEST meta buildings=", GameData.buildings, " stars=", GameData.total_stars(), " spent=", GameData.stars_spent, " chests=", GameData.chests_opened, " quests_done=", GameData.quest_next - GameData.quests.size(), " streak=", GameData.streak, " counters=", GameData.counters)
	get_tree().quit()


## --perf: imprime FPS, tempo de _process/física e nº de partículas a cada 0,5 s (tempo real).
func _perf_loop() -> void:
	while true:
		await get_tree().create_timer(0.5, true, false, true).timeout
		var n_parts := -1
		if is_instance_valid(current) and current.get("fx") != null:
			n_parts = current.fx.parts.size() + current.fx.orbs.size()
		print("PERF fps=%d process_ms=%.2f physics_ms=%.2f draw_calls=%d objects=%d fx_parts=%d" % [
			Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_COUNT), n_parts])


## --perf --demo=sp: abre a batalha, dispara a demo de efeitos 3 vezes (sem capturas) e sai.
func _perf_run() -> void:
	var stage := int(GameData.args.get("stage", "8"))
	GameData.seen_story["m%d" % stage] = true
	goto_battle(stage)
	await get_tree().create_timer(3.0, true, false, true).timeout
	for i in 3:
		print("PERF demo %d" % i)
		current.board.debug_setup(str(GameData.args.demo))
		await get_tree().create_timer(6.0, true, false, true).timeout
	get_tree().quit()


func _snap(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(GameData.args.shots.path_join(file_name + ".png"))
	if Loc.current() != "pt":
		_sem_traducao(get_tree().root, file_name)


## Só nas capturas: avisa no console o texto que continuou em português noutro idioma.
var _avisados := {}

func _sem_traducao(raiz: Node, tela: String) -> void:
	var re := RegEx.create_from_string("[ãõçÃÕÇ]|\\b(de|da|do|para|você|fase|vida|uma?|com|jogadas|moedas)\\b")
	for tipo in ["Label", "Button"]:
		for c in raiz.find_children("*", tipo, true, false):
			var s: String = tr(c.text)
			if s != "" and not _avisados.has(s) and re.search(s) and c.is_visible_in_tree() and c.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED:
				if Loc.current() == "es" and not s.contains("ã") and not s.contains("ç"):
					continue
				_avisados[s] = true
				print("SEM TRADUCAO ", tela, ": ", s)


## Progresso de mentira para capturas: n fases vencidas, peças e itens compatíveis.
func _state_010(n: int) -> void:
	GameData.autotest = false
	GameData.unlocked = n
	GameData.stars = {}
	for i in range(1, n):
		GameData.stars[str(i)] = 1 + (i * 7) % 3
	GameData.coins = 1840
	GameData.xp = (n - 1) * 100 + 40
	GameData.mats = {"palha": 24, "pelagem": 18, "penas": 21, "couro": 14, "bolota": 9, "presa": 12, "la": 6, "ferro": 13, "mel": 5, "corda": 3, "corda_ref": 3, "couro_cur": 2, "manta": 2, "corda_arq": 2, "b_perf": 1}
	if n > 38:
		GameData.mats["erva_lua"] = 8
		GameData.mats["concha"] = 7 if n > 46 else 0
	for u in GameData.UPGRADES:
		GameData.upgrades[u.id] = 5 if n < 36 else 6
	GameData.buildings = {"estalagem": 2, "oficina": 3, "horta": 2, "curral": 2, "campo": 3, "torre": 1}
	GameData.hp = GameData.max_hp() * 0.86
	for k in GameData.STORY:
		GameData.seen_story[k] = true
	for k in ["farm", "ex_la", "qte_def", "qte_sk", "tip_skill", "tip_intent", "tip_moves", "tip_ice", "tip_bolota"]:
		GameData.seen_story[k] = true
	for r in 8:
		GameData.seen_story["r%d" % r] = true
	for c in preload("res://scripts/unlocks.gd").CARDS:
		GameData.seen_story["novo_" + c] = true
	Meta.fill_quests()


## Capturas da 0.10: --v10=desfile | mapa | cidade | luta:N | cena50 | historia:chave
func _shots_010(o: String) -> void:
	var q := o.split(":")
	match q[0]:
		"desfile":
			var Actor = load("res://scripts/actor.gd")
			current = Node2D.new()
			add_child(current)
			fade.color.a = 0.0
			var fundo := ColorRect.new()
			fundo.color = Color("7fae72")
			fundo.size = Vector2(900, 2400)
			current.add_child(fundo)
			var atores := []
			var i := 0
			for l in Actor.GENTE + ["mastim", "lobinho", "urso", "sapo", "caranguejo", "gaivota", "arch", "lobo", "raposa"]:
				if not load("res://scripts/rig.gd").existe(l):
					continue
				var a = Actor.new()
				a.look = l
				a.position = Vector2(140 + (i % 4) * 205, 270 + (i / 4) * 290)
				a.scale = Vector2(0.95, 0.95)
				a.attack_reach = 40.0
				current.add_child(a)
				atores.append(a)
				i += 1
			await _wait_real(0.6)
			await _snap("d0_parado")
			for a in atores:
				a.anticipate(true)
			await _wait_real(0.5)
			await _snap("d1_ameaca")
			for a in atores:
				a.anticipate(false)
				a.play_attack()
			for k in 6:
				await _wait_real(0.11)
				await _snap("d2_golpe%d" % k)
			await _wait_real(1.4)
			for a in atores:
				a.hurt(1.0)
			await _wait_real(0.05)
			await _snap("d3_dor")
			await _wait_real(1.0)
			for a in atores:
				a.defeat(false)
			await _wait_real(0.3)
			await _snap("d4_fuga")
		"desfile2":
			var Actor = load("res://scripts/actor.gd")
			current = Node2D.new()
			add_child(current)
			fade.color.a = 0.0
			var fundo := ColorRect.new()
			fundo.color = Color("7fae72")
			fundo.size = Vector2(900, 2600)
			current.add_child(fundo)
			var lista: Array = Actor.ARQ.keys()
			var pag := int(q[1]) if q.size() > 1 else 0
			lista = lista.slice(pag * 16, pag * 16 + 16)
			var atores := []
			for i in lista.size():
				var a = Actor.new()
				a.look = lista[i]
				a.position = Vector2(140 + (i % 4) * 205, 250 + (i / 4) * 280)
				a.scale = Vector2(0.9, 0.9)
				a.attack_reach = 40.0
				current.add_child(a)
				atores.append(a)
				var l := Label.new()
				l.text = lista[i]
				l.position = a.position + Vector2(-80, 10)
				current.add_child(l)
			await _wait_real(0.8)
			await _snap("e%d_parado" % pag)
			for a in atores:
				a.play_attack()
			await _wait_real(0.25)
			await _snap("e%d_golpe" % pag)
		"arch":
			var Actor = load("res://scripts/actor.gd")
			current = Node2D.new()
			add_child(current)
			fade.color.a = 0.0
			var fundo := ColorRect.new()
			fundo.color = Color("7fae72")
			fundo.size = Vector2(900, 2600)
			current.add_child(fundo)
			var kits := [["", ""], ["arco_longo", "capa_musgo"], ["arco_leve", "capa_cinza"], ["arco_osso", "capa_mar"], ["arco_cristal", "capa_neve"]]
			for i in kits.size():
				GameData.gear_on = {"arco": kits[i][0], "capa": kits[i][1]}
				var a = Actor.new()
				a.look = "arch"
				a.position = Vector2(150 + (i % 3) * 300, 420 + (i / 3) * 460)
				current.add_child(a)
			await _wait_real(0.8)
			await _snap("arch_equip")
		"dev":
			_state_010(30)
			goto_map({})
			await _wait_real(1.6)
			open_dev()
			await _wait_real(0.8)
			await _snap("dev_a")
			var dp = get_tree().root.find_children("*", "Control", true, false).filter(func(c): return c.get_script() == load("res://scripts/dev_panel.gd"))[0]
			dp.rolagem.scroll_vertical = 900
			await _wait_real(0.5)
			await _snap("dev_b")
			dp.rolagem.scroll_vertical = 2000
			await _wait_real(0.5)
			await _snap("dev_c")
		"loja":
			_state_010(int(q[1]) if q.size() > 1 else 60)
			GameData.mats["pelagem"] = 90
			GameData.mats["presa"] = 3
			GameData.coins = 5200
			goto_village("loja")
			await _wait_real(1.4)
			await _snap("a_loja")
			current._set_tab("equip")
			await _wait_real(0.7)
			await _snap("a_equip")
			current._set_tab("itens")
			await _wait_real(0.7)
			await _snap("a_itens")
			goto_map({})
			await _wait_real(1.5)
			current._open_bau()
			await _wait_real(0.7)
			await _snap("a_bau")
			current._close_popup()
			current._details(int(q[2]) if q.size() > 2 else 58)
			await _wait_real(0.7)
			await _snap("a_detalhes")
		"premio":
			_state_010(90)
			goto_map({})
			await _wait_real(1.4)
			var Rs = preload("res://scripts/reward_show.gd")
			var got: Dictionary = preload("res://scripts/meta.gd").chest_tiered(6, int(q[1]))
			got["_tier"] = int(q[1])
			var rr = Rs.open(current, got, true, tr("Baú de Estrelas %d") % 43)
			rr.auto = true
			for k in 16:
				await _wait_real(0.6)
				await _snap("b%02d" % k)
				rr._tap()
		"luta13":
			# luta13:<fase>:<poder>:<cena> — cena: poder, fogo, gelo, veneno, raio, desp, escuro, tinta
			var n := int(q[1])
			_state_010(100)
			GameData.stars["100"] = 3
			GameData.awake = {"despertar": 1}
			GameData.tree = {"fogo": 2, "gelo": 2, "raio": 2}
			GameData.pet = 4
			GameData.power = q[2]
			GameData.settings.touch_qte = 2
			for k in ["tut_desp", "tut_vento"]:
				GameData.seen_story[k] = true
			goto_battle(n)
			await _wait_real(3.8)
			var b = current
			await _snap("p_antes")
			match str(q[3]):
				"poder":
					b.meter = 1.0
					b._on_skill()
					for k in 22:
						await _wait_real(0.08)
						await _snap("p%02d" % k)
				"fogo", "gelo", "veneno", "raio":
					b.burn = 4 if q[3] == "fogo" else 0
					b.frost = 3 if q[3] == "gelo" else 0
					b.poison = 3 if q[3] == "veneno" else 0
					b._update_ui()
					await _wait_real(1.4)
					await _snap("e_a")
					if q[3] == "raio":
						b.reacoes.choque()
					elif q[3] == "gelo":
						b.reacoes.congelou()
					await _wait_real(0.25)
					await _snap("e_b")
					b.countdown = 1
					b._refresh_intent()
					b._update_ui()
					await _wait_real(0.5)
					await _snap("e_c")
				"desp":
					b.desp = 0.45
					b._update_ui()
					await _wait_real(0.8)
					await _snap("d_a")
					b.desp = 1.0
					b._update_ui()
					await _wait_real(1.2)
					await _snap("d_b")
					b._on_despertar()
					for k in 8:
						await _wait_real(0.22)
						await _snap("d_c%d" % k)
				"escuro":
					GameData.autotest = true
					for k in 14:
						await _wait_real(0.28)
						await _snap("s%02d" % k)
				"tinta":
					b.board.espirra_tinta(8, b._enemy_hit_pos())
					for k in 10:
						await _wait_real(0.13)
						await _snap("t%02d" % k)
					await _wait_real(1.0)
					b.board.clareia_tudo(2)
					for k in 5:
						await _wait_real(0.12)
						await _snap("t9%d" % k)
				"derrota":
					GameData.loss_row = {str(n): 1}
					GameData.hp = 0.0
					b.revived = true
					b._defeat(false)
					await _wait_real(2.2)
					await _snap("x_derrota")
		"despertar":
			_state_010(100)
			GameData.stars["100"] = 3
			GameData.coins = 9000
			GameData.mats["brasa"] = 20
			GameData.tree = {"fogo": 4, "raio": 1, "gelo": 2}
			goto_city("arvore")
			await _wait_real(1.5)
			await _snap("c_desp")
			current.pagina = "elementos"
			current._refresh()
			await _wait_real(0.8)
			await _snap("c_elem")
			current.pagina = "despertar"
			current._refresh()
			current._aprende_despertar()
			await _wait_real(1.7)
			await _snap("c_aprendeu")
		"fim100":
			_state_010(100)
			GameData.pet = 3
			GameData.power = "solar"
			GameData.settings.touch_qte = 2
			goto_battle(100)
			await _wait_real(3.8)
			var b = current
			b.enemy.hp_cur = b.enemy.hp * 0.52
			b.enemy_bar.set_value(b.enemy.hp_cur, true)
			GameData.autotest = true
			var so_fim := q.size() > 1
			if so_fim:
				b._despertar = true
				b.enemy.hp_cur = 1.0
				b._damage_enemy(9.0, true)
			for k in (14 if so_fim else 26):
				await _wait_real(0.9)
				await _snap("f100_%02d" % k)
		"mapa2":
			_state_010(100)
			GameData.unlocked = 100
			goto_map({})
			await _wait_real(1.8)
			for k in [100, 92, 84, 76, 68, 60, 52]:
				current._focus(k)
				await _wait_real(0.3)
				await _snap("n%03d" % k)
			current._open_segredos()
			await _wait_real(0.6)
			await _snap("n_segredos")
			current._close_popup()
			GameData.daily_last = ""
			current._open_diario()
			await _wait_real(0.7)
			await _snap("n_diario")
		"arvore":
			_state_010(80)
			GameData.xp = 79 * GameData.XP_LEVEL
			GameData.mats["brasa"] = 20
			GameData.mats["gelo_eterno"] = 20
			GameData.coins = 9000
			GameData.tree = {"fogo": 2, "raio": 1}
			goto_city("arvore")
			await _wait_real(1.6)
			await _snap("c_arvore")
		"mapa":
			_state_010(int(q[1]) if q.size() > 1 else 41)
			goto_map({})
			await _wait_real(1.8)
			for k in [50, 46, 41, 36, 31, 26, 21, 16]:
				current._focus(k)
				await _wait_real(0.3)
				await _snap("m%02d" % k)
			current._open_stage(mini(GameData.unlocked, 40))
			await _wait_real(0.7)
			await _snap("m_janela")
			current._details(mini(GameData.unlocked, 40))
			await _wait_real(0.6)
			await _snap("m_detalhes")
		"cidade":
			_state_010(int(q[1]) if q.size() > 1 else 41)
			goto_city()
			await _wait_real(1.6)
			await _snap("c_treino")
			current._set_tab("cura")
			await _wait_real(0.7)
			await _snap("c_cura")
			if current.has_method("_do_pet"):
				current._do_pet()
				await _wait_real(1.6)
				await _snap("c_curado")
				current.get_child(current.get_child_count() - 1).queue_free()
				await _wait_real(0.4)
				await _snap("c_cura2")
			current._set_tab("forja")
			await _wait_real(0.7)
			await _snap("c_forja")
			goto_village()
			await _wait_real(1.6)
			current._set_tab("equip")
			await _wait_real(0.5)
			await _snap("c_vila")
		"luta":
			var n := int(q[1])
			_state_010(maxi(n, 21))
			GameData.pet = 2 if n >= 40 else 0
			if q.size() > 2:
				GameData.power = q[2]
			GameData.settings.touch_qte = 2
			goto_battle(n)
			await _wait_real(3.6)
			await _snap("l%02d_a" % n)
			GameData.autotest = true
			for k in (int(q[3]) if q.size() > 3 else 8):
				await _wait_real(1.1)
				await _snap("l%02d_b%02d" % [n, k])
		"cena50":
			_state_010(50)
			GameData.pet = 2
			GameData.settings.touch_qte = 2
			goto_battle(50)
			await _wait_real(3.8)
			GameData.autotest = true
			current.meter = 1.0
			current.enemy.hp_cur = 3.0
			for k in 60:
				await _wait_real(0.24)
				await _snap("s%02d" % k)
		"historia":
			_state_010(36)
			goto_map({})
			await _wait_real(1.4)
			show_story(q[1])
			for k in GameData.STORY[q[1]].size():
				await _wait_real(1.0)
				var dl = get_child(get_child_count() - 1).get_child(0)
				dl.shown_chars = 999.0
				await _wait_real(0.3)
				await _snap("h_%s_%d" % [q[1], k])
				if dl.has_method("_advance"):
					dl._advance()


func _wait_real(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Capturas da 0.9: abertura, mapa em vários pontos, janelas, baú, Vila, vidas, opções e anúncio de teste.
func _shots_novo() -> void:
	var only: String = str(GameData.args.get("novo", "1"))
	GameData.autotest = false
	if only in ["1", "ini"]:
		goto_title()
		await _wait_real(1.6)
		await _snap("30_titulo")
		goto_map({})
		await _wait_real(1.8)
		await _snap("31_mapa1")
		current._open_stage(1)
		await _wait_real(0.6)
		await _snap("32_fase1")
		GameData.seen_story["m1"] = true
		goto_battle(1)
		await _wait_real(4.0)
		await _snap("33_batalha1")
	_state_mid()
	for k in GameData.STORY:
		GameData.seen_story[k] = true
	for k in ["farm", "ex_la", "qte_def", "qte_sk", "r0", "r1"]:
		GameData.seen_story[k] = true
	if only in ["1", "mapa"]:
		GameData.seen_story["r0"] = true
		GameData.seen_story["r1"] = true
		goto_map({"unlocked": 13})
		await _wait_real(2.4)
		await _snap("34_mapa13")
		current._close_popup()
		current._open_stage(12)
		await _wait_real(0.7)
		await _snap("35_fase12")
		current._details(12)
		await _wait_real(0.6)
		await _snap("36_detalhes")
		current._close_popup()
		current.get_child(current.get_child_count() - 1).queue_free()
		current._open_bau()
		await _wait_real(0.7)
		await _snap("37_bau")
		current._close_popup()
		Lives.open(self)
		await _wait_real(0.9)
		await _snap("38_vidas")
		get_child(get_child_count() - 1)._close()
		open_settings()
		await _wait_real(0.6)
		await _snap("39_opcoes")
		var sp = get_child(get_child_count() - 1).get_child(0)
		sp._privacy()
		await _wait_real(0.5)
		await _snap("39b_privacidade")
		get_child(get_child_count() - 1).queue_free()
		var lg = preload("res://scripts/legal.gd").open(self, "privacy")
		await _wait_real(0.5)
		await _snap("39c_politica")
		lg.queue_free()
		GameData.settings.age = ""
		Ads.ask_age()
		await _wait_real(0.5)
		await _snap("39d_idade")
		for c in Ads.get_children():
			c.queue_free()
		GameData.settings.age = "18"
		GameData.seen_story.erase("novo_vila")
		current._show_news(5)
		await _wait_real(0.6)
		await _snap("39e_novidade")
		get_tree().quit() if only == "mapa" else null
	if only in ["1", "vila"]:
		goto_village()
		await _wait_real(1.6)
		current._set_tab("equip")
		await _wait_real(0.4)
		await _snap("40_vila_equip")
		for tb in ["obras", "itens", "oficina", "missoes"]:
			current._set_tab(tb)
			await _wait_real(0.6)
			await _snap("41_vila_" + tb)
	if only in ["1", "bau"]:
		goto_map({})
		await _wait_real(1.2)
		current._do_open_bau()
		await get_tree().process_frame
		var r = null
		for c in current.get_children():
			if c is CanvasLayer and c.layer == 36:
				r = c
		for i in 5:
			await _wait_real(0.14)
			await _snap("50_bau_a%d" % i)
		await _wait_real(0.9)
		await _snap("50_bau_b")
		r._tap()
		for i in 22:
			await _wait_real(0.07)
			await _snap("51_bau_c%02d" % i)
		for i in 6:
			await _wait_real(0.9)
			if r.state == "item":
				await _snap("52_bau_item%d" % i)
				r._tap()
		await _wait_real(1.0)
		await _snap("53_bau_fim")
	if only in ["1", "dia"]:
		GameData.unlocked = 30
		goto_map({})
		await _wait_real(1.4)
		var dg = preload("res://scripts/dialog.gd").new()
		dg.setup([GameData.STORY["m4"][0], GameData.STORY["m1"][2], GameData.STORY["m1"][1], GameData.STORY["m10"][2], GameData.STORY["m20"][1], GameData.STORY["w20"][2], GameData.STORY["m1"][0]])
		current.ui.add_child(dg)
		for i in 7:
			await _wait_real(2.2)
			await _snap("55_dialogo%d" % i)
			dg._advance()
			if dg.idx == i:
				dg._advance()
	if only in ["1", "res"]:
		goto_battle(12)
		await _wait_real(3.4)
		await _snap("60_batalha12")
		current.drops = {"couro": 2}
		current._victory()
		await _wait_real(6.5)
		await _snap("61_vitoria")
	get_tree().quit()


## Capturas da 0.11: opções, vidas, opinião e pausa (--v11; com --beta mostra a versão de teste).
func _shots_011() -> void:
	const Opiniao = preload("res://scripts/opiniao.gd")
	GameData.autotest = false
	_state_mid()
	for k in GameData.STORY:
		GameData.seen_story[k] = true
	for k in ["r0", "r1", "qte_def", "qte_sk", "farm"]:
		GameData.seen_story[k] = true
	if GameData.args.has("grande"):
		UiKit.set_text_scale(float(UiKit.TEXT_SCALES[-1]))
		get_tree().root.theme = UiKit.get_theme()
	goto_map({"unlocked": 13})
	await _wait_real(2.4)
	current._close_popup()
	await _snap("a_mapa")
	current._open_stage(12)
	await _wait_real(0.7)
	await _snap("b_fase")
	current._close_popup()
	var lv = Lives.open(self)
	await _wait_real(0.8)
	await _snap("c_vidas")
	lv._close()
	open_settings()
	await _wait_real(0.8)
	await _snap("d_opcoes")
	get_child(get_child_count() - 1).queue_free()
	var o = Opiniao.open(self, 12)
	await _wait_real(0.8)
	await _snap("e_opiniao")
	o._copy()
	await _wait_real(0.4)
	await _snap("f_copiado")
	o._close()
	var lg = preload("res://scripts/legal.gd").open(self, "privacy")
	await _wait_real(0.6)
	await _snap("g_privacidade")
	lg.queue_free()
	goto_battle(12)
	await _wait_real(3.6)
	current.toggle_pause()
	await _wait_real(0.6)
	await _snap("h_pausa")


func _state_mid() -> void:
	GameData.unlocked = 13
	for i in range(1, 13):
		GameData.stars[str(i)] = 1 + (i % 3)
	GameData.coins = 640
	GameData.mats = {"palha": 19, "pelagem": 9, "penas": 4, "couro": 3, "la": 2, "corda": 1, "b_cha": 1, "b_perf": 2}
	GameData.buildings = {"estalagem": 1, "oficina": 2, "curral": 1, "campo": 1}
	GameData.upgrades = {"arco": 3, "escudo": 2, "vigor": 1}
	GameData.stars_spent = 8
	GameData.wool = 4
	GameData.lives = 3
	GameData.lives_t = int(Time.get_unix_time_from_system()) - 300
	Meta.fill_quests()
	GameData.hp = 78


## Roteiros para filmar a 60 quadros por segundo (--filme=bau|espada|golpe|vitoria).
func _filme(o: String) -> void:
	_state_mid()
	for k in GameData.STORY:
		GameData.seen_story[k] = true
	for k in ["farm", "ex_la", "qte_def", "qte_sk", "r0", "r1"]:
		GameData.seen_story[k] = true
	match o:
		"bau":
			goto_map({})
			await get_tree().create_timer(0.9).timeout
			current._do_open_bau()
			var r = null
			for c in current.get_children():
				if c is CanvasLayer and c.layer == 36:
					r = c
			await get_tree().create_timer(2.6).timeout
			r._tap()
			while is_instance_valid(r) and r.state != "summary":
				await get_tree().create_timer(1.5).timeout
				r._tap()
		_:
			goto_battle(int(GameData.args.get("stage", "12")))
			while not is_instance_valid(current) or not current.has_method("debug_demo"):
				await get_tree().process_frame
			current.debug_demo({"golpe": "atk", "espada": "sk", "vitoria": "win"}.get(o, "atk"))


func _shots_run() -> void:
	if GameData.args.has("filme"):
		_filme(str(GameData.args.filme))
		return
	if GameData.args.has("vg"):
		await load("res://scripts/shots15_guilda.gd").new().run(self, str(GameData.args.vg).split(":"))
		return
	if GameData.args.has("v15"):
		# --v15=<cena>:<args>: capturas da 0.15 (shots15.gd)
		await load("res://scripts/shots15.gd").new().run(self, str(GameData.args.v15).split(":"))
		get_tree().quit()
		return
	if GameData.args.has("v14"):
		# --v14=<quem>:<args>: capturas da 0.14 em scripts/shots14_<quem>.gd (func run(main, args: Array))
		var q14 := str(GameData.args.v14).split(":")
		await load("res://scripts/shots14_%s.gd" % q14[0]).new().run(self, Array(q14).slice(1))
		get_tree().quit()
		return
	if GameData.args.has("v11"):
		await _shots_011()
		get_tree().quit()
		return
	if GameData.args.has("v10"):
		await _shots_010(str(GameData.args.v10))
		get_tree().quit()
		return
	if GameData.args.has("novo"):
		await _shots_novo()
		return
	if GameData.args.has("nv"):
		await load("res://scripts/shots_nv.gd").new().run(self)
		get_tree().quit()
		return
	GameData.unlocked = 12
	for i in range(1, 12):
		GameData.stars[str(i)] = 1 + (i % 3)
	GameData.coins = 640
	GameData.mats = {"palha": 9, "pelagem": 7, "penas": 4, "couro": 3, "la": 2, "corda": 1, "b_cha": 1}
	GameData.buildings = {"estalagem": 1, "oficina": 1, "curral": 1}
	GameData.stars_spent = 8
	GameData.streak = 3
	GameData.counters = {"wins": 3, "perf": 1}
	Meta.fill_quests()
	GameData.hp = 78
	goto_map({"unlocked": 12})
	await get_tree().create_timer(2.4).timeout
	await _snap("01_mapa")
	current._open_stage(12)
	await get_tree().create_timer(0.6).timeout
	await _snap("01b_popup")
	current._close_popup()
	goto_village()
	await get_tree().create_timer(1.4).timeout
	await _snap("02_vila")
	for tb in ["oficina", "melhorias", "missoes"]:
		current._set_tab(tb)
		await get_tree().create_timer(0.6).timeout
		await _snap("02_vila_" + tb)
	open_settings()
	await get_tree().create_timer(0.8).timeout
	await _snap("03_config")
	for c in get_children():
		if c is CanvasLayer and c.layer == 95:
			c.queue_free()
	var stage := int(GameData.args.get("stage", "8"))
	GameData.seen_story["m%d" % stage] = true
	var demo: String = GameData.args.get("demo", "")
	if demo != "":
		GameData.base_time_scale = 0.0001
	goto_battle(stage)
	await get_tree().create_timer(1.0, true, false, true).timeout
	if demo != "":
		current.board.debug_setup(demo)
		Engine.time_scale = 1.0
		GameData.base_time_scale = 1.0
		await get_tree().create_timer(2.2).timeout
		for i in 36:
			await _snap("2%02d_demo" % i)
			await get_tree().create_timer(0.07).timeout
		get_tree().quit()
		return
	await get_tree().create_timer(1.0).timeout
	for i in 14:
		await _snap("1%02d_batalha" % i)
		await get_tree().create_timer(0.45).timeout
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(current) and not current.ended and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().create_timer(0.5).timeout
	# espera a Chuva de Flechas, as estrelas e a contagem de moedas terminarem
	await get_tree().create_timer(6.5).timeout
	await _snap("90_resultado")
	get_tree().quit()
