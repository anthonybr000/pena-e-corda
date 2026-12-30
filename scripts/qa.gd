extends Node
## Teste de fluxo (QA): percorre telas e botões que o robô de batalha não cobre.
## Uso: godot --headless --path . -- --qa      (opcional: --qashots=/pasta para salvar capturas)
## Usa arquivos de save/config próprios (user://qa_*), nunca o progresso do jogador.
## Imprime "QA ok ..." / "QA FAIL ..." e termina com "QA done fails=N".

const Meta = preload("res://scripts/meta.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Battle = preload("res://scripts/battle.gd")
const MapScreen = preload("res://scripts/map.gd")
const Village = preload("res://scripts/village.gd")
const Dialog = preload("res://scripts/dialog.gd")
const Title = preload("res://scripts/title.gd")
const Lives = preload("res://scripts/lives.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const City = preload("res://scripts/city.gd")

const Cinema = preload("res://scripts/cinema.gd")
var main: Node
var fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	_run.call_deferred()


# ---------------- utilidades ----------------

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _check(ok: bool, what: String) -> void:
	if ok:
		print("QA ok   ", what)
	else:
		fails += 1
		print("QA FAIL ", what)


func _snap(name: String) -> void:
	if not GameData.args.has("qashots") or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(GameData.args.qashots).path_join(name + ".png"))


func _is(script) -> bool:
	return is_instance_valid(main.current) and main.current.get_script() == script


func _wait_screen(script, timeout := 6.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < timeout * 1000.0:
		if _is(script) and not main.switching:
			await _wait(0.5)
			return true
		await get_tree().process_frame
	return false


## Procura um botão visível cujo texto contenha `txt` (a partir de `root`).
func _btn(root: Node, txt: String, enabled_only := false) -> Button:
	if root == null:
		return null
	for c in root.find_children("*", "Button", true, false):
		var b: Button = c
		if txt in b.text and b.is_visible_in_tree() and (not enabled_only or not b.disabled):
			return b
	return null


func _press(root: Node, txt: String) -> bool:
	var b := _btn(root, txt, true)
	if b == null:
		_check(false, "botão '%s' encontrado" % txt)
		return false
	b.pressed.emit()
	return true


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var u := InputEventKey.new()
	u.keycode = code
	u.physical_keycode = code
	u.pressed = false
	Input.parse_input_event(u)
	await get_tree().process_frame


## Fecha os cartões de tutorial como um jogador faria e conta quantos apareceram.
var guides := 0

func _process(_d: float) -> void:
	for g in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if g.get_script() == preload("res://scripts/guide.gd") and not g.has_meta("qa"):
			g.set_meta("qa", true)
			guides += 1
			await get_tree().create_timer(0.25).timeout
			while is_instance_valid(g) and not g.is_queued_for_deletion():
				g.next()
				await get_tree().process_frame


func _finger(p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = down
		Input.parse_input_event(e)


## Desafio de toque com dedo simulado: delay = desvio em relação ao momento certo.
func _play_qte(id: String, delay: float, easy := false) -> Array:
	var q = preload("res://scripts/qte.gd").new()
	q.setup(id, 0.4, easy)
	main.add_child(q)
	var i := 0
	while not q.resolved:
		if q.mash > 0:
			if delay < 1.0 and q.t > 0.18 * (i + 1):
				i += 1
				_finger(Vector2(300, 900))
		elif i < q.beats.size() and q.t >= float(q.beats[i]) + delay:
			i += 1
			_finger(Vector2(300, 900))
		await get_tree().process_frame
	return [q.ok, q.best]


func _test_qte() -> void:
	for id in ["coelho", "raposa", "corvo", "javali", "investida", "lobo_jovem", "lobo_alfa", "alfa_furia", "mira", "batedor", "arqueiro", "cardo_furia", "iris", "goblin_rei_furia", "gaivota"]:
		var a: Array = await _play_qte(id, 0.0)
		_check(a[0], "toque na hora acerta: " + id)
		var b: Array = await _play_qte(id, 2.0 if id in ["investida", "goblin_rei_furia"] else -0.4)
		_check(not b[0], "toque fora da hora não acerta: " + id)


func _test_farm() -> void:
	var bad := 0
	for n in range(1, GameData.stages.size() + 1):
		var r := GameData.stage_range(n)
		for s in [1, 2, 3]:
			var l := GameData.stage_loot(n, s)
			for k in l:
				if int(l[k]) < int(r[k][0]) or int(l[k]) > int(r[k][1]):
					bad += 1
			if l.has("la"):
				bad += 1
	_check(bad == 0, "toda fase rende dentro da faixa mostrada e nenhum bicho solta lã")
	_rich_state()
	_check(GameData.lives_now() == 5, "vidas começam cheias")
	var p0 := GameData.mat("pelagem")
	var got := Meta.quick_farm(7)
	_check(int(got.get("pelagem", 0)) == int(GameData.stage_range(7)["pelagem"][1]) and GameData.mat("pelagem") == p0 + int(got["pelagem"]), "colheita com 3 estrelas dá o máximo")
	_check(GameData.lives == 4, "colheita gasta 1 vida")
	_check(Meta.quick_farm(12).is_empty() and GameData.lives == 4, "fase não vencida não pode ser colhida nem gasta vida")
	GameData.lives_t -= GameData.LIFE_SECS + 5
	_check(GameData.lives_now() == 5, "vida volta em 20 minutos")
	GameData.lives = 1
	GameData.lives_t = int(Time.get_unix_time_from_system()) - 3 * GameData.LIFE_SECS - 30
	_check(GameData.lives_now() == 4 and GameData.life_left() <= GameData.LIFE_SECS - 29, "tempo com o jogo fechado conta (3 vidas em 1 h)")
	GameData.lives = 0
	GameData.lives_t = int(Time.get_unix_time_from_system())
	_check(Meta.quick_farm(7).is_empty(), "sem vida não há colheita")
	_check(not GameData.life_ad_watched() and GameData.lives == 0, "1 anúncio ainda não dá vida")
	_check(GameData.life_ad_watched() and GameData.lives == 1, "2 anúncios dão 1 vida")
	GameData.buildings["curral"] = 1
	for i in 9:
		Meta.on_win()
	_check(GameData.wool == 6, "Curral enche até o limite")
	var la0 := GameData.mat("la")
	_check(Meta.collect_wool() == 6 and GameData.mat("la") == la0 + 6 and GameData.wool == 0, "lã colhida")
	GameData.wool = 3
	GameData.lives = 2
	GameData.lives_t = int(Time.get_unix_time_from_system())
	GameData.save_game()
	GameData.wool = 0
	GameData.lives = 5
	GameData.load_game()
	_check(GameData.wool == 3 and GameData.lives == 2, "lã e vidas ficam salvas")
	GameData.lives = 5
	_write_save(JSON.stringify({"v": 3, "unlocked": 9, "folego": 3, "folego_t": int(Time.get_unix_time_from_system())}))
	GameData.load_game()
	_check(GameData.lives == 3 and GameData.unlocked == 9, "save da 0.8: fôlego vira vida")


func _layer_with(script) -> Node:
	for c in main.find_children("*", "", true, false):
		if c.get_script() == script:
			return c
	return null


func _rich_state() -> void:
	GameData.reset_progress(false)
	GameData.lives = 5
	GameData.unlocked = 12
	for i in range(1, 12):
		GameData.stars[str(i)] = 3
	GameData.coins = 3000
	GameData.mats = {"palha": 40, "pelagem": 30, "penas": 20, "couro": 20, "la": 12, "bolota": 10, "presa": 6, "b_cha": 2, "b_capa": 1}
	GameData.hp = 40
	GameData.counters = {"wins": 0}
	Meta.fill_quests()
	GameData.counters["wins"] = 5     # primeira missão (Vença 2 fases) concluída
	GameData.save_game()


# ---------------- roteiro ----------------

func _run() -> void:
	await _wait(0.8)
	if GameData.args.has("conta"):
		_conta_materiais()
		get_tree().quit()
		return
	if GameData.args.has("so013"):
		await _test_013()
		print("QA done fails=%d" % fails)
		get_tree().quit()
		return
	if GameData.args.has("so014"):
		await _test_014()
		print("QA done fails=%d" % fails)
		get_tree().quit()
		return
	if GameData.args.has("so015"):
		await _test_015()
		print("QA done fails=%d" % fails)
		get_tree().quit()
		return
	await _test_old_saves()
	await _test_map_battle_settings()
	_test_farm()
	await _test_qte()
	await _test_village()
	await _test_story()
	await _test_beta()
	await _test_011()
	await _test_012()
	await _test_013()
	await _test_014()
	await _test_015()
	await _test_dev()
	await _test_unlocks()
	await _test_chest()
	await _test_ads()
	await _test_reset()
	_check(guides >= 2, "tutoriais novos aparecem (%d)" % guides)
	print("QA done fails=%d" % fails)
	get_tree().quit()


func _write_save(text: String) -> void:
	var f := FileAccess.open(GameData.save_path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _test_old_saves() -> void:
	# save versão 1 (antes do meta-jogo da Vila): sem construções, missões, baús, sequência
	var v1 := {"v": 1, "unlocked": 12, "stars": {"1": 3, "2": 2, "3": 3, "4": 1, "5": 3, "6": 2, "7": 3, "8": 3, "9": 2, "10": 1, "11": 2},
		"coins": 420, "mats": {"palha": 12, "pelagem": 6, "penas": 3, "couro": 2}, "upgrades": {"arco": 2, "vigor": 1},
		"hp": 61.5, "seen_story": {"m1": true, "m4": true, "m10": true}, "best_combo": 6, "act_done": false}
	# começa sem cópia nem temporário de rodadas anteriores
	for p in [".bak", ".tmp"]:
		if FileAccess.file_exists(GameData.save_path + p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(GameData.save_path + p))
	_write_save(JSON.stringify(v1))
	GameData.load_game()
	_check(GameData.unlocked == 12 and GameData.coins == 420 and GameData.buildings.is_empty() and GameData.quests.is_empty(), "save v1 carregado (campos novos com padrão)")
	_check(is_equal_approx(GameData.hp, 61.5), "save v1: vida preservada")
	main.goto_map({})
	_check(await _wait_screen(MapScreen), "mapa abre com save v1")
	await _snap("qa01_mapa_v1")
	main.goto_village()
	_check(await _wait_screen(Village), "vila abre com save v1")
	for tb in ["equip", "obras", "itens", "oficina", "missoes"]:
		main.current._set_tab(tb)
		await _wait(0.25)
	_check(GameData.quests.size() >= 2, "vila preenche missões em save v1")
	# save corrompido (JSON inválido)
	_write_save("{\"v\": 2, \"unlocked\": 7, \"stars\": {\"1\"")
	GameData.load_game()
	_check(GameData.unlocked == 12 and GameData.recovered, "save estragado volta da cópia de segurança")
	for p in [".bak", ".tmp"]:
		if FileAccess.file_exists(GameData.save_path + p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(GameData.save_path + p))
	_write_save("{\"v\": 2, \"unlocked\": 7, \"stars\": {\"1\"")
	GameData.load_game()
	_check(GameData.unlocked == 1 and GameData.coins == 0 and not GameData.recovered, "save estragado e sem cópia vira jogo novo")
	# JSON válido com tipos errados
	_write_save(JSON.stringify({"v": 3, "unlocked": 999, "stars": [1, 2], "coins": "muitas", "mats": "x", "upgrades": {"arco": "dez"},
		"hp": "cheia", "seen_story": 5, "buildings": {"oficina": 2, "torre": null}, "quests": [1, {"q": "a"}, {"q": 3, "base": 0}],
		"quest_next": -4, "streak": 2.0, "next_booster": "foguete"}))
	GameData.load_game()
	_check(GameData.unlocked == GameData.stages.size() and GameData.stars.is_empty() and GameData.coins == 0 and GameData.upg("arco") == 0, "save com tipos errados é saneado")
	_check(GameData.quests.size() == 1 and GameData.next_booster == "" and GameData.bld("oficina") == 2, "save com tipos errados: missões/consumível/construções")
	# quem já tinha terminado a versão antiga (30 fases) volta para o Lobo Alfa, sem perder o que construiu
	var est := {}
	for i in range(1, 31):
		est[str(i)] = 3
	_write_save(JSON.stringify({"v": 2, "unlocked": 30, "act_done": true, "stars": est, "coins": 700, "upgrades": {"arco": 12, "vigor": 7}, "buildings": {"torre": 2},
		"stars_spent": 70, "seen_story": {"m20": true, "end": true, "m16": true}, "mats": {"presa": 9}, "quests": [{"q": 14, "base": 3}]}))
	GameData.load_game()
	_check(GameData.unlocked == 20 and not GameData.act_done and GameData.stage_stars(19) == 3 and GameData.stage_stars(20) == 0, "save da 0.9 terminado volta para a fase 20")
	_check(GameData.hero_level() == 30 and GameData.upg("arco") == 12 and GameData.upg("vigor") == 7 and GameData.coins >= 700 and GameData.bld("torre") == 2 and GameData.mat("presa") == 9, "save da 0.9: nível, peças, obras e itens ficam")
	_check(not GameData.seen_story.has("m20") and GameData.seen_story.has("m16"), "save da 0.9: história nova da fase 20 aparece")
	GameData.save_game()
	GameData.load_game()
	_check(GameData.unlocked == 20 and GameData.xp == 2900, "save migrado grava e abre de novo")
	main.goto_map({})
	_check(await _wait_screen(MapScreen), "mapa abre após save saneado")
	main.goto_village()
	_check(await _wait_screen(Village), "vila abre após save saneado")
	for tb in ["equip", "obras", "itens", "oficina", "missoes"]:
		main.current._set_tab(tb)
		await _wait(0.2)


func _test_map_battle_settings() -> void:
	_rich_state()
	main.goto_map({})
	_check(await _wait_screen(MapScreen), "mapa abre")
	var m = main.current
	m._open_stage(8)
	await _wait(0.5)
	_check(m.popup != null, "popup da fase 8 abre")
	await _snap("qa02_popup")
	# consumível: escolher, desmarcar, escolher de novo (botões só com o desenho)
	var bo: Dictionary = {}
	for k in Meta.owned_boosters():
		for bt in m.popup.find_children("*", "Button", true, false):
			for tr_ in bt.get_children():
				if tr_ is TextureRect and tr_.texture == preload("res://scripts/art.gd").tex("it_" + k):
					bo[k] = bt
	_check(bo.has("b_cha") and bo.has("b_capa"), "consumíveis aparecem na janela da fase")
	bo["b_cha"].pressed.emit()
	_check(GameData.next_booster == "b_cha", "consumível escolhido no popup")
	bo["b_cha"].pressed.emit()
	_check(GameData.next_booster == "", "consumível desmarcado")
	bo["b_capa"].pressed.emit()
	_check(GameData.next_booster == "b_capa", "outro consumível escolhido")
	GameData.lives = 5
	var capa0 := GameData.mat("b_capa")
	_press(m.popup, "Jogar")
	_check(await _wait_screen(Battle, 8.0), "batalha abre pelo popup")
	var b = main.current
	_check(GameData.lives == 5, "começar a partida não gasta vida")
	_check(GameData.mat("b_capa") == capa0 - 1 and GameData.next_booster == "", "consumível gasto ao começar")
	_check(b.block >= 29.0, "Capa de Lã deu escudo")
	var t0 := Time.get_ticks_msec()
	while not b.intro_done and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	# algumas jogadas
	for i in 3:
		t0 = Time.get_ticks_msec()
		while (b.board.busy or b.board.locked) and Time.get_ticks_msec() - t0 < 15000:
			await get_tree().process_frame
		b.board.auto_move()
		await _wait(0.3)
	t0 = Time.get_ticks_msec()
	while (b.board.busy or b.board.locked) and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	_check(not b.board.busy and not b.board.locked, "tabuleiro volta a ficar livre após jogadas")
	await _snap("qa03_batalha")
	# pausa com Esc
	await _key(KEY_ESCAPE)
	await _wait(0.3)
	_check(b.pause_layer != null and get_tree().paused, "Esc pausa a batalha")
	await _key(KEY_ESCAPE)
	await _wait(0.3)
	_check(b.pause_layer == null and not get_tree().paused, "Esc de novo continua")
	b.toggle_pause()
	await _wait(0.3)
	_press(b.pause_layer, "Opções")
	await _wait(0.5)
	const SettingsPanel = preload("res://scripts/settings_panel.gd")
	var sp = _layer_with(SettingsPanel)
	_check(sp != null, "configurações abrem na pausa")
	if sp:
		await _exercise_settings(sp)
		await _snap("qa04_config_grande")
		await _key(KEY_ESCAPE)
		await _wait(0.4)
		_check(_layer_with(SettingsPanel) == null, "Esc fecha as configurações")
		_check(b.pause_layer != null and get_tree().paused, "pausa continua aberta após fechar configurações")
	# desistir (dois toques)
	var quit := _btn(b.pause_layer, "Desistir")
	_check(quit != null, "botão Desistir existe")
	if quit:
		quit.pressed.emit()
		await _wait(0.1)
		_check(_is(Battle), "primeiro toque em Desistir só arma")
		quit.pressed.emit()
	_check(await _wait_screen(MapScreen), "desistir volta ao mapa")
	_check(not get_tree().paused and is_equal_approx(Engine.time_scale, GameData.base_time_scale), "jogo despausado e tempo normal após desistir")
	await _snap("qa05_mapa_texto_maior")
	# batalha com Ultra + texto maior, depois Baixa
	for q in [3, 0]:
		GameData.settings.fx_quality = q
		GameData.lives = 5
		main.goto_battle(5)
		_check(await _wait_screen(Battle, 8.0), "batalha abre com efeitos %s" % GameData.FX_NAMES[q])
		await _wait(2.5)
		var bb = main.current
		for i in 2:
			t0 = Time.get_ticks_msec()
			while (bb.board.busy or bb.board.locked) and Time.get_ticks_msec() - t0 < 15000:
				await get_tree().process_frame
			bb.board.auto_move()
			await _wait(0.5)
		await _snap("qa06_batalha_fx%d" % q)
		bb.toggle_pause()
		await _wait(0.2)
		bb._quit_stage()
		await _wait_screen(MapScreen)
	GameData.settings.fx_quality = 2
	UiKit.set_text_scale(1.0)
	get_tree().root.theme = UiKit.get_theme()


func _exercise_settings(sp: Node) -> void:
	for o in sp.find_children("*", "OptionButton", true, false):
		var ob: OptionButton = o
		if ob.item_count > 0 and "ortugu" in ob.get_item_text(0) + ob.get_item_text(mini(1, ob.item_count - 1)):
			continue     # trocar o idioma refaz a tela: tem teste próprio
		for i in ob.item_count:
			ob.select(i)
			ob.item_selected.emit(i)
			await get_tree().process_frame
	_check(int(GameData.settings.fx_quality) == 3, "qualidade dos efeitos chega a Ultra")
	_check(UiKit.text_scale_index() == 2, "tamanho do texto chega a Maior")
	for c in sp.find_children("*", "CheckButton", true, false):
		var cb: CheckButton = c
		cb.button_pressed = not cb.button_pressed
		await get_tree().process_frame
		cb.button_pressed = not cb.button_pressed
	for s in sp.find_children("*", "HSlider", true, false):
		var sl: HSlider = s
		var v0 := sl.value
		sl.value = 0.0
		sl.value = 1.0
		sl.value = v0
	# modo de janela volta para "Janela" (o teste passa por tela cheia)
	GameData.settings.window_mode = 0
	GameData.settings.fps_cap = 0
	GameData.apply_settings()
	_check(bool(GameData.settings.shake) and bool(GameData.settings.flashes), "liga/desliga voltam ao estado inicial")


func _test_village() -> void:
	_rich_state()
	GameData.hp = 30
	GameData.buildings = {"oficina": 1}
	GameData.stars_spent = 2
	main.goto_village()
	_check(await _wait_screen(Village), "vila abre")
	var v = main.current
	_check(v.tab == "missoes", "vila abre na aba com recompensa pronta (%s)" % v.tab)
	await _snap("qa07_vila")
	v._set_tab("missoes")
	await _wait(0.3)
	# missão
	var q0 := GameData.quest_next
	_press(v.content, "Pegar")
	await _wait(0.3)
	_check(GameData.quest_next == q0 + 1, "missão resgatada e nova missão entra")
	# construção
	v._set_tab("obras")
	await _wait(0.3)
	var b0 := GameData.stars_spent
	_press(v.content, "Restaurar")
	await _wait(0.3)
	_check(GameData.stars_spent > b0, "construção restaurada")
	# receita
	v._set_tab("oficina")
	await _wait(0.3)
	var c0 := int(GameData.counters.get("craft", 0))
	_press(v.content, "Fazer")
	await _wait(0.3)
	_check(int(GameData.counters.get("craft", 0)) == c0 + 1, "receita feita na Oficina")
	# melhoria
	v._set_tab("equip")
	await _wait(0.3)
	var u0 := 0
	for k in GameData.upgrades:
		u0 += int(GameData.upgrades[k])
	for bt in v.content.find_children("*", "Button", true, false):
		if bt.text == "Melhorar" and not bt.disabled:
			bt.pressed.emit()
			break
	await _wait(0.3)
	var u1 := 0
	for k in GameData.upgrades:
		u1 += int(GameData.upgrades[k])
	_check(u1 == u0 + 1, "melhoria comprada")
	# descanso
	var hp0 := GameData.hp
	v.rest_btn.pressed.emit()
	await _wait(0.3)
	_check(GameData.hp > hp0, "descanso cura")
	await _snap("qa08_vila_depois")
	# clicar numa construção da cena seleciona o card
	v.hover = 2
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	v._unhandled_input(click)
	await _wait(0.2)
	_check(v.tab == "obras" and v.selected == "horta", "clique na cena seleciona a construção")
	# Esc na vila volta ao mapa
	for g in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if g.layer > 10:
			print("QA camada aberta: ", g.get_script().resource_path if g.get_script() else g.name)
	await _key(KEY_ESCAPE)
	_check(await _wait_screen(MapScreen), "Esc na Vila volta ao mapa")


## Conta quantos diálogos estão abertos.
func _dialogs() -> int:
	return main.find_children("*", "", true, false).filter(func(n): return n.get_script() == Dialog).size()


func _test_story() -> void:
	_rich_state()
	main.goto_map({})
	await _wait_screen(MapScreen)
	for key in ["m1", "m4", "m10", "m16", "m20", "m18", "m30"]:
		GameData.seen_story.erase(key)
		var n := int(key.substr(1))
		GameData.unlocked = maxi(GameData.unlocked, n)
		# como o jogador faz: popup da fase → Jogar → diálogo (avançado com Enter)
		if not _is(MapScreen):
			main.goto_map({})
			await _wait_screen(MapScreen)
		var m = main.current
		GameData.lives = 5
		m._open_stage(n)
		await _wait(0.3)
		_press(m.popup, "Jogar")
		await _wait(0.6)
		_check(_dialogs() == 1, "%s: diálogo aparece" % key)
		if key == "m10":
			await _snap("qa09_dialogo_m10")
		var guard := 0
		while _dialogs() > 0 and guard < 60:
			guard += 1
			await _key(KEY_ENTER)
			await _wait(0.12)
			if _dialogs() > 1:
				_check(false, "%s: Enter não abre um segundo diálogo" % key)
		_check(GameData.seen_story.has(key), "%s: marcado como visto" % key)
		_check(await _wait_screen(Battle, 8.0), "%s: batalha abre depois do diálogo" % key)
		main.current.toggle_pause()
		await _wait(0.1)
		main.current._quit_stage()
		await _wait_screen(MapScreen)


## Fecha diálogos com Enter. Devolve quantas conversas passaram.
func _passa_dialogos(limite := 90) -> int:
	var c := 0
	var aberto := false
	for i in limite:
		if _dialogs() > 0:
			if not aberto:
				c += 1
			aberto = true
			await _key(KEY_ENTER)
		else:
			aberto = false
		await _wait(0.1)
	return c


func _espera(cond: Callable, seg := 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < seg * 1000.0:
		await get_tree().process_frame
	return cond.call()


## Da carta roubada ao fim do beta: conversa depois da vitória, Alcor, tochas, cipós, lobo e a Sombra.
func _test_beta() -> void:
	const City = preload("res://scripts/city.gd")
	for r in GameData.REGION_END.size():
		_check(GameData.region_of(int(GameData.REGION_END[r])) == r, "região %d termina na fase %d" % [r, GameData.REGION_END[r]])
	# os itens da cura chegam a tempo mesmo com 1 estrela em tudo
	var soma := {"erva_lua": 0, "mel": 0}
	for n in range(1, 40):
		var l := GameData.stage_loot(n, 1)
		for k in soma:
			soma[k] += int(l.get(k, 0))
	var cura: Dictionary = GameData.PET[0]["cost"]
	_check(soma["erva_lua"] >= int(cura["erva_lua"]) and soma["mel"] >= int(cura["mel"]), "cura do lobo possível até a fase 39 (%s)" % str(soma))
	main._state_010(22)
	GameData.lives = 5
	GameData.settings.touch_qte = 2
	GameData.seen_story.erase("w22")
	main.goto_battle(22)
	_check(await _wait_screen(Battle, 8.0), "fase 22 abre")
	await _espera(func(): return main.current.intro_done)
	main.current._victory()
	_check(await _espera(func(): return _btn(main.current, "Continuar", true) != null), "resultado da fase 22 aparece")
	var x0 := GameData.xp
	_check(GameData.stage_stars(22) > 0 and GameData.unlocked == 23, "fase 22 vencida libera a 23")
	await _wait(2.5)
	_press(main.current, "Continuar")
	await _wait(0.5)
	_check(await _passa_dialogos(40) >= 1 and GameData.seen_story.has("w22"), "conversa depois da vitória (carta roubada)")
	_check(await _wait_screen(MapScreen), "depois da conversa, o mapa")
	_check(GameData.xp == x0 and x0 > 2100, "vitória dá experiência")
	# Vila para no 5; Alcor vai ao 10
	main._state_010(35)
	GameData.upgrades["arco"] = 5
	GameData.coins = 99999
	for k in GameData.MATERIALS:
		GameData.mats[k] = 99
	_check(GameData.buy_upgrade("arco") and GameData.upg("arco") == 6, "0.12: na Vila o arco passa do 5 (sem espera longa)")
	GameData.upgrades["arco"] = 7
	_check(not GameData.buy_upgrade("arco"), "antes de Alcor o arco para no 7")
	_check(GameData.level_cap() == 30, "antes de Alcor o nível de Arch para no 30")
	GameData.unlocked = 41
	_check(GameData.buy_upgrade("arco") and GameData.upg("arco") == 8 and GameData.level_cap() == 50, "Alcor abre o nível 8 e o teto 50")
	# nenhuma faixa de fases sem melhoria nova: o teto sobe pelo menos a cada 15 fases
	var tetos := []
	for f in [1, 21, 28, 36, 56, 71, 100]:
		GameData.unlocked = f
		tetos.append(GameData.upg_cap())
	_check(tetos == [5, 6, 7, 10, 12, 15, 15], "tetos de melhoria por fase: " + str(tetos))
	GameData.unlocked = 41
	main.goto_city()
	_check(await _wait_screen(City), "Alcor abre")
	for tb in ["treino", "cura", "forja"]:
		main.current._set_tab(tb)
		await _wait(0.3)
		_check(main.current.content.get_child_count() > 0, "aba de Alcor: " + tb)
	main.current._set_tab("cura")
	await _wait(0.2)
	for est in 3:
		GameData.pet_up() if est > 0 else main.current._do_pet()
		await _wait(0.4)
	_check(GameData.pet == 3 and not GameData.pet_up(), "lobo cura e evolui até Guardião; o próximo espera a fase 66")
	GameData.unlocked = 66
	_check(GameData.pet_up() and GameData.pet == 4 and not GameData.pet_up(), "0.13: Lobo do Eco na 66")
	GameData.unlocked = 86
	_check(GameData.pet_up() and GameData.pet == 5 and GameData.pet_next().is_empty(), "0.13: Lobo da Serra na 86")
	GameData.unlocked = 41
	GameData.pet = 3
	_check(GameData.pet_fights(40) and GameData.pet_fights(41) and not GameData.pet_fights(20), "0.12: o lobo luta em todas as fases (menos na 20)")
	_check(GameData.PATA in GameData.stage_kinds(41) and not GameData.PATA in GameData.stage_kinds(20), "0.12: Patas no tabuleiro só com o lobo")
	var d0 := GameData.special_mult()
	_check(GameData.forge_gear("arco_longo") and GameData.special_mult() > d0 and not GameData.forge_gear("arco_longo"), "arco forjado uma vez e em uso")
	GameData.forge_gear("arco_osso")
	_check(GameData.wears("arco_osso") and not GameData.wears("arco_longo"), "só um arco em uso")
	GameData.forge_gear("capa_cinza")
	GameData.power = "corda"
	GameData.save_game()
	GameData.gear = {}
	GameData.pet = 0
	GameData.load_game()
	_check(GameData.pet == 3 and GameData.wears("capa_cinza") and GameData.power_id() == "corda", "lobo, peças e poder ficam salvos")
	await _wait(0.6)
	# janelas de todas as fases
	GameData.unlocked = 50
	main.goto_map({})
	await _wait_screen(MapScreen)
	for n in range(16, 51):
		main.current._open_stage(n)
		main.current._details(n)
		await get_tree().process_frame
		main.current._close_popup()
		main.current.get_child(main.current.get_child_count() - 1).queue_free()
	_check(true, "janelas das fases 16 a 50 abrem")
	# cada fase nova começa e aceita jogadas
	for n in [24, 28, 36, 39, 40, 43, 49]:
		GameData.lives = 5
		GameData.hp = GameData.max_hp()
		main.goto_battle(n)
		await _wait_screen(Battle, 8.0)
		var b = main.current
		await _espera(func(): return b.intro_done)
		if n == 36:
			_check(b.board.casas_tocha().size() == 3, "3 tochas no tabuleiro")
			var hp0 := float(b.enemy.hp_cur)
			for c in b.board.casas_tocha():
				b.board._acende(c)
			_check(b.board.tochas_apagadas() == 0, "todas as tochas acesas")
			await b._fim_da_jogada()
			_check(float(b.enemy.hp_cur) < hp0 and b.board.tochas_apagadas() == 3 and b._tochas_ok, "tochas atiram fogo e apagam")
		if n == 43:
			var c0: int = b.board.cipo_left()
			_check(c0 >= 6, "cipós no começo (%d)" % c0)
			b.board.cortou = false
			await b._fim_da_jogada()
			_check(b.board.cipo_left() == c0 + 1, "sem corte, um cipó cresce")
		if n == 40:
			_check(b.lobo != null, "lobo aparece na fase 40")
			var h0 := float(b.enemy.hp_cur)
			await b._morde()
			_check(float(b.enemy.hp_cur) < h0, "mordida causa dano")
			b.meter = 1.0
			var cd: int = b.countdown
			b._on_skill()
			await _wait(2.0)
			_check(b.countdown == cd + 2, "Flecha de Corda atrasa 2 turnos")
		if n == 28:
			_check(b.hooks.filter_damage(100.0, false) == 50.0 and b.hooks.filter_damage(100.0, true) == 100.0 and b.hooks.filter_damage(100.0, false) == 100.0, "guarda alta: metade do dano até o Disparo quebrar")
		for i in 2:
			await _espera(func(): return not (b.board.busy or b.board.locked) or b.ended, 20.0)
			if not b.ended:
				b.board.auto_move()
			await _wait(0.3)
		_check(await _espera(func(): return not (b.board.busy or b.board.locked) or b.ended, 25.0), "fase %d: joga sem travar" % n)
		b._quit_stage()
		await _wait_screen(MapScreen)
	# a Sombra
	for k in ["x50", "w50"]:
		GameData.seen_story.erase(k)
	GameData.seen_story["op50"] = true      # o convite de opinião do teste não entra aqui
	GameData.stars.erase("50")
	GameData.lives = 5
	main.goto_battle(50)
	await _wait_screen(Battle, 8.0)
	var s = main.current
	await _espera(func(): return s.intro_done)
	s._damage_enemy(99999.0, true)
	_check(s._cena50 == 1 and not s.enemy.get("dead", false), "a Sombra não morre: a cena espera")
	s._on_settled(0)
	_check(await _passa_dialogos(190) >= 2, "conversas da Sombra e do despertar")
	_check(GameData.seen_story.has("x50") and GameData.seen_story.has("w50"), "cenas da fase 50 marcadas como vistas")
	_check(await _espera(func(): return _btn(main.current, "Continuar", true) != null), "a fase 50 conta como vitória")
	_check(not GameData.act_done and GameData.stage_stars(50) > 0 and GameData.unlocked >= 51 and GameData.hp > 1.0, "0.12: fase 50 abre a 51 (o Ato 2 continua)")
	await _wait(2.5)
	_press(main.current, "Continuar")
	_check(await _wait_screen(MapScreen), "depois da 50, o mapa")
	GameData.seen_story.erase("m51")
	main.goto_battle(51)
	_check(await _passa_dialogos(120) >= 1 and GameData.seen_story.has("m51"), "0.12: Oren conta a história ao abrir a 51")
	_check(await _wait_screen(Battle, 8.0), "0.12: a fase 51 abre")
	main.current._quit_stage()
	await _wait_screen(MapScreen)
	GameData.settings.touch_qte = 0


## No começo só existe o match-3; cada fase libera uma novidade.
func _test_unlocks() -> void:
	GameData.reset_progress(false)
	main.goto_title()
	_check(await _wait_screen(Title), "tela de abertura")
	await _snap("qa11_titulo")
	main.current.play.pressed.emit()
	_check(await _wait_screen(MapScreen), "Jogar abre o mapa")
	_check(main.current.vila_btn == null and main.current.bau_btn == null, "fase 1: sem Vila nem Baú")
	main.current._open_stage(1)
	await _wait(0.3)
	_check(_btn(main.current.popup, "Detalhes") == null and _btn(main.current.popup, "Colheita") == null, "fase 1: janela só com Jogar")
	main.current._close_popup()
	for par in [[4, false, true], [5, true, true]]:
		GameData.unlocked = par[0]
		main.goto_map({})
		await _wait_screen(MapScreen)
		_check((main.current.vila_btn != null) == par[1] and (main.current.bau_btn != null) == par[2], "fase %d: botões certos no mapa" % par[0])
	for par in [[5, 0], [7, 3], [12, 4]]:
		GameData.unlocked = par[0]
		main.goto_village()
		await _wait_screen(Village)
		var abas := 0
		for k in main.current.tab_btns:
			if main.current.tab_btns[k].is_visible_in_tree():
				abas += 1
		_check(abas == par[1], "fase %d: %d aba(s) na Vila (%d)" % [par[0], par[1], abas])


func _test_chest() -> void:
	_rich_state()
	main.goto_map({})
	await _wait_screen(MapScreen)
	var m = main.current
	var c0 := GameData.chests_opened
	m._open_bau()
	await _wait(0.4)
	_press(m.popup, "Abrir!")
	await _wait(1.0)
	_check(GameData.chests_opened == c0 + 1, "baú aberto pelo mapa")
	var shows: Array = m.get_children().filter(func(c): return c is CanvasLayer and c.layer == 36)
	_check(shows.size() == 1, "abertura em tela cheia aparece")
	for i in 80:
		if shows.is_empty() or not is_instance_valid(shows[0]):
			break
		await _wait(0.2)
	_check(shows.is_empty() or not is_instance_valid(shows[0]), "abertura termina e devolve o mapa")
	await _wait_screen(MapScreen)


## Vidas e anúncios com o anúncio simulado (só roda com --ads).
func _test_ads() -> void:
	if not GameData.args.has("ads") or GameData.beta():
		return
	_rich_state()
	GameData.settings.age = "18"
	GameData.lives = 0
	GameData.lives_t = int(Time.get_unix_time_from_system())
	main.goto_map({})
	await _wait_screen(MapScreen)
	main.current._open_stage(8)
	await _wait(0.3)
	_press(main.current.popup, "Jogar")
	await _wait(0.6)
	var lv = _layer_with(Lives)
	_check(lv != null and _is(MapScreen), "sem vidas, Jogar abre a janela de vidas")
	for i in 2:
		lv.ad_btn.pressed.emit()
		await _wait(0.3)
		var t0 := Time.get_ticks_msec()
		while Ads._busy and Time.get_ticks_msec() - t0 < 20000:
			var x := _btn(Ads, "Fechar", true)
			if x:
				x.pressed.emit()
			await _wait(0.2)
		await _wait(0.4)
	_check(GameData.lives == 1, "dois anúncios assistidos = 1 vida")
	if is_instance_valid(lv):
		lv._close()
	await _wait(0.4)


## Modo desenvolvedor: pular para a fase 50 e para a 100 com progresso de quem jogou.
func _test_dev() -> void:
	var D = load("res://scripts/dev_panel.gd")
	D.estado(50, true)
	_check(GameData.unlocked == 50 and GameData.upg("arco") >= 9 and GameData.pet >= 2 and GameData.gear.size() >= 4, "dev: fase 50 com melhorias, lobo e forja")
	_check(GameData.seen_story.has("m49") and not GameData.seen_story.has("m50") and GameData.bld("oficina") == 3, "dev: história vista até a 49, a da 50 fica")
	main.goto_map({})
	_check(await _wait_screen(MapScreen), "dev: mapa abre depois do salto")
	main.open_dev()
	await _wait(0.6)
	_check(_layer_with(load("res://scripts/dev_panel.gd")) != null, "dev: painel abre")
	D.estado(100, true)
	_check(GameData.unlocked == 100 and GameData.level_cap() == 100 and GameData.power_id() == "solar" and GameData.tree_points() > 0, "dev: fase 100 com Flecha Solar e árvore")
	D.libera(30, true)
	_check(GameData.unlocked == 30 and GameData.stage_stars(31) == 0, "dev: só liberar até a 30")
	main.goto_map({})
	await _wait_screen(MapScreen)


## 0.12: peça de cores, combos secretos e peças novas no tabuleiro, sem travar.
func _test_012() -> void:
	_rich_state()
	GameData.unlocked = 60
	GameData.pet = 2
	GameData.settings.touch_qte = 2
	for k in GameData.STORY:
		GameData.seen_story[k] = true
	for k in ["tut_lobo", "tut_pedra", "tut_escuro"]:
		GameData.seen_story[k] = true
	GameData.secrets = {}
	main.goto_battle(59)
	await _wait_screen(Battle)
	await _wait(2.5)
	var b = main.current
	var bd = b.board
	_check(b.lobo_btn != null, "0.12: botão do lobo na luta")
	_check(bd.escuro > 0 and int(b.st.tochas) > 0, "0.12: escuridão e tochas na 59")
	var casos := [
		["cor+normal", [[Vector2i(2, 2), bd.COR, bd.SP_COLOR], [Vector2i(3, 2), 0, bd.SP_NONE]], ""],
		["aurora", [[Vector2i(2, 2), bd.COR, bd.SP_COLOR], [Vector2i(3, 2), bd.COR, bd.SP_COLOR]], "aurora"],
		["chuva", [[Vector2i(2, 2), bd.COR, bd.SP_COLOR], [Vector2i(3, 2), 1, bd.SP_LINE_H]], "chuva"],
		["rosa", [[Vector2i(2, 4), 0, bd.SP_LINE_H], [Vector2i(3, 4), 2, bd.SP_LINE_V], [Vector2i(4, 4), 3, bd.SP_LINE_H]], "rosa"],
		["terremoto", [[Vector2i(2, 5), 0, bd.SP_BOMB], [Vector2i(3, 5), 1, bd.SP_BOMB], [Vector2i(4, 5), 2, bd.SP_BOMB]], "terremoto"],
	]
	for c in casos:
		await _espera(func(): return not (bd.busy or bd.locked) or b.ended, 20.0)
		if b.ended:
			break
		# sem especiais sobrando de cascatas: um vizinho mudaria o combo
		for x in bd.W:
			for y in bd.H:
				if bd.grid[x][y] != null and bd.grid[x][y].special != bd.SP_NONE:
					bd.grid[x][y].set_special(bd.SP_NONE)
					bd.grid[x][y].set_kind(x % 5 if (x + y) % 2 == 0 else (y + 2) % 5)
		for q in c[1]:
			var p = bd.grid[q[0].x][q[0].y]
			if p == null:
				continue
			p.set_ice(0)
			p.set_kind(q[1])
			p.set_special(q[2])
		var a: Vector2i = c[1][0][0]
		var z: Vector2i = c[1][1][0]
		b.board.try_swap(a, z)
		await _wait(0.4)
		_check(await _espera(func(): return not (bd.busy or bd.locked) or b.ended, 25.0), "0.12: %s não trava" % c[0])
		if c[2] != "":
			_check(GameData.secrets.has(c[2]), "0.12: combo secreto %s descoberto" % c[2])
	b._quit_stage()
	await _wait_screen(MapScreen)


## 0.11: cópia de segurança, vida só na derrota, medição, opinião e vibração.
func _test_011() -> void:
	const Vibra = preload("res://scripts/vibra.gd")
	const Opiniao = preload("res://scripts/opiniao.gd")
	var sp := GameData.save_path
	_rich_state()
	GameData.reset_progress()
	GameData.unlocked = 9
	GameData.save_game()
	# a cópia só troca quando o principal já descansou 45 s; aqui ela é refeita na hora
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sp + ".bak"))
	GameData.coins = 77
	GameData.save_game()
	_check(FileAccess.file_exists(sp) and FileAccess.file_exists(sp + ".bak") and not FileAccess.file_exists(sp + ".tmp"), "gravar deixa o principal e a cópia")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sp))
	GameData.load_game()
	_check(GameData.unlocked == 9 and GameData.recovered, "principal sumiu: volta da cópia")
	GameData.save_game()
	_write_save("")
	GameData.load_game()
	_check(GameData.unlocked == 9 and GameData.recovered, "principal vazio: volta da cópia")
	_write_save(char(1) + char(2) + "xx")
	GameData.save_game()
	var bk := FileAccess.get_file_as_string(sp + ".bak")
	_check(JSON.parse_string(bk) is Dictionary, "arquivo estragado nunca vira cópia")
	GameData.load_game()
	_check(not GameData.recovered and GameData.unlocked == 9, "save normal não avisa recuperação")
	GameData.reset_progress()
	_check(not FileAccess.file_exists(sp + ".bak"), "apagar progresso apaga a cópia")
	# vidas: precisa de --vidas para cobrar de verdade
	_rich_state()
	GameData.settings.touch_qte = 2
	for caso in ["vitoria", "derrota", "desistir", "sair sem jogar"]:
		GameData.lives = 3
		GameData.lives_t = int(Time.get_unix_time_from_system())
		GameData.tally = {}
		for k in GameData.STORY:
			GameData.seen_story[k] = true
		main.goto_battle(8)
		await _wait_screen(Battle)
		await _wait(2.5)
		var b = main.current
		var v0: int = Vibra.count
		match caso:
			"vitoria":
				b._fecha_fase()
				await _wait(3.0)
				_check(Vibra.count > v0, "estrelas da vitória pedem vibração")
			"derrota":
				if GameData.args.has("ads") and not GameData.beta():
					# 0.12: Arch caiu → anúncio para voltar (uma vez por fase)
					GameData.hp = 0.0
					b._defeat(false)
					await _wait(0.5)
					var vb = b.find_child("VoltarALuta", true, false)
					_check(vb != null, "derrota: oferece voltar à luta")
					if vb:
						vb.pressed.emit()
					var t0 := Time.get_ticks_msec()
					while Ads._busy or Time.get_ticks_msec() - t0 < 600:
						var x := _btn(Ads, "Fechar", true)
						if x:
							x.pressed.emit()
						await _wait(0.2)
						if Time.get_ticks_msec() - t0 > 20000:
							break
					await _wait(0.4)
					_check(not b.ended and GameData.hp >= GameData.max_hp() * 0.49, "voltou à luta com metade da saúde")
				b.revived = true
				b._defeat(false)
			"desistir":
				b.moves_used = 3
				b._quit_stage()
			_:
				b._quit_stage()
		await _wait(1.5)
		var custo: int = 0 if caso in ["vitoria", "sair sem jogar"] or GameData.beta() or not GameData.args.has("vidas") else 1
		_check(GameData.lives == 3 - custo, "%s: gasta %d vida(s)" % [caso, custo])
		var r: Array = GameData.tally.get("8", [0, 0, 0, 0])
		_check([r[0], r[1], r[2]] == {"vitoria": [1, 0, 0], "derrota": [0, 1, 0], "desistir": [0, 0, 1]}.get(caso, [0, 0, 0]), "%s: medição %s" % [caso, str(r)])
		main.goto_map({})
		await _wait_screen(MapScreen)
	GameData.lives = 0
	GameData.lives_t = int(Time.get_unix_time_from_system())
	_check(GameData.can_play() == GameData.beta(), "sem vidas: %s" % ("a versão de teste joga" if GameData.beta() else "não joga"))
	GameData.tally = {"12": [2, 3, 1, 640], "8": [1, 0, 0, 95]}
	GameData.save_game()
	GameData.tally = {}
	GameData.load_game()
	_check(Opiniao.table() == "8:1-0-0-95 12:2-3-1-640", "medição salva e lida")
	for i in range(1, 51):
		GameData.tally[str(i)] = [12, 34, 5, 12345]
	var o = Opiniao.open(main, 12)
	await _wait(0.4)
	_press(o, "Está difícil")
	var m: String = o.mailto()
	print("QA info mailto ", m.length(), " ", m.substr(0, 420))
	_check(m.begins_with("mailto:anthonybr000@gmail.com?subject=") and not (" " in m) and not ("\n" in m), "endereço do e-mail bem formado")
	_check(m.length() < 4000, "e-mail cabe mesmo com 50 fases (%d)" % m.length())
	_press(o, "Abrir e-mail")
	_check(o.status.visible, "mensagem depois de abrir o e-mail")
	_press(o, "Fechar")
	await _wait(0.2)
	_check(not is_instance_valid(o), "janela de opinião fecha")
	GameData.settings.vibrate = false
	var c0: int = Vibra.count
	await _wait(0.4)
	Vibra.ev("boss")
	_check(Vibra.count == c0, "vibração desligada não vibra")
	GameData.settings.vibrate = true
	Vibra.ev("boss")
	Vibra.ev("4")
	_check(Vibra.count == c0 + 1, "vibração fraca não corta a forte")


func _test_reset() -> void:
	_rich_state()
	main.goto_map({})
	await _wait_screen(MapScreen)
	main.open_settings()
	await _wait(0.5)
	const SettingsPanel = preload("res://scripts/settings_panel.gd")
	var sp = _layer_with(SettingsPanel)
	_press(sp, "Apagar progresso")
	await _wait(0.3)
	# Esc cancela a confirmação (não fecha tudo)
	await _key(KEY_ESCAPE)
	await _wait(0.3)
	_check(GameData.unlocked == 12 and _layer_with(SettingsPanel) != null, "Esc na confirmação mantém o progresso e as configurações")
	_press(sp, "Apagar progresso")
	await _wait(0.3)
	_press(sp, "Apagar tudo")
	_check(await _wait_screen(MapScreen), "mapa recarrega após apagar")
	_check(GameData.unlocked == 1 and GameData.coins == 0 and GameData.buildings.is_empty(), "progresso apagado")
	_check(_layer_with(SettingsPanel) == null, "configurações fecham após apagar")


const OURO_PECAS := 26        # peças de Moeda que saem numa luta comum (medido com o robô)

## --conta: quanto o jogo dá (3 estrelas, uma vez por fase) e quanto as melhorias pedem até cada fase.
func _conta_materiais() -> void:
	for ate in [30, 40, 50, 60, 70, 80, 90, 100]:
		GameData.reset_progress(false)
		GameData.unlocked = ate
		var da := {}
		for n in range(1, ate + 1):
			var l := GameData.stage_loot(n, 3)
			for k in l:
				da[k] = int(da.get(k, 0)) + int(l[k])
		var pede := {}
		var moedas := 0
		var custos := []
		for u in GameData.UPGRADES:
			for lv in GameData.upg_cap():
				custos.append(GameData.upgrade_cost(u, lv))
		for b in Meta.BUILDINGS:
			for lv in b["levels"]:
				if int(lv["req"]) <= ate:
					custos.append(lv["cost"])
		for d in GameData.PET:
			if ate >= maxi(36, int(d.get("req", 0))):
				custos.append(d["cost"])
		for g in GameData.GEAR:
			if ate >= maxi(42, int(g.get("req", 0))):
				custos.append(g["cost"])
		if ate >= GameData.ARVORE_AT:
			for el in GameData.TREE_ORDER:
				GameData.tree = {}
				for i in mini(4, (ate / 10 + 1 + 3) / 4):
					custos.append(GameData.tree_cost(el))
					GameData.tree[el] = i + 1
		for c in custos:
			for k in c:
				if k == "coins":
					moedas += int(c[k])
				else:
					Meta._abre_receita(k, int(c[k]), pede, {})
		var ganha := 0
		for n in range(1, ate + 1):
			ganha += GameData.ouro_fase(n, true)
			for id in GameData.stage(n)["enemies"]:
				ganha += GameData.ouro_inimigo(n, bool(GameData.ENEMIES[id].get("boss", false)))
			ganha += int(OURO_PECAS * GameData.ouro_peca(n))
		var linha := "ate %d moedas=%d/%d" % [ate, ganha, moedas]
		for k in GameData.MATERIAL_ORDER:
			if pede.has(k) or da.has(k):
				linha += "  %s %d/%d" % [k, int(da.get(k, 0)), int(pede.get(k, 0))]
		print("CONTA ", linha)
		var det := ""
		for u in GameData.UPGRADES:
			var x := {}
			for lv in GameData.upg_cap():
				var cc := GameData.upgrade_cost(u, lv)
				for k in cc:
					if k != "coins":
						Meta._abre_receita(k, int(cc[k]), x, {})
			det += " %s(p%d f%d)" % [u.id, int(x.get("presa", 0)), int(x.get("ferro", 0))]
		for g in GameData.GEAR:
			var x := {}
			for k in g["cost"]:
				if k != "coins":
					Meta._abre_receita(k, int(g["cost"][k]), x, {})
			det += " %s@%d(p%d f%d)" % [g["id"], int(g.get("req", 0)), int(x.get("presa", 0)), int(x.get("ferro", 0))]
		print("DET ", ate, det)


func _cabe(raiz: Node, nome: String) -> void:
	for c in raiz.find_children("*", "PanelContainer", true, false):
		if c.is_visible_in_tree() and c is UiKit.WinPanel:
			var r: Rect2 = c.get_global_rect()
			var ok: bool = r.position.x >= -1.0 and r.end.x <= 901.0 and r.position.y >= -30.0 and r.end.y <= preload("res://scripts/lay.gd").h() + 1.0
			if not ok:
				_check(false, "janela cabe na tela: %s %s" % [nome, str(r)])
				return
	janelas += 1

var janelas := 0


func _test_013() -> void:
	GameData.settings.touch_qte = 2
	# 1. janelas dentro da tela nos 6 idiomas
	var Loc = preload("res://scripts/loc.gd")
	for lg in ["pt", "en", "es", "zh", "ja", "ko"]:
		main._state_010(60)
		GameData.settings.lang = lg
		Loc.apply()
		UiKit.reload_fonts()
		main.goto_map({})
		await _wait_screen(MapScreen)
		var m = main.current
		for est in [0, 1]:
			GameData.chests_opened = 0 if est == 0 else GameData.total_stars() / Meta.CHEST_STEP
			m._open_bau()
			await _wait(0.35)
			_cabe(m, "baú %d %s" % [est, lg])
			m._close_popup()
			await _wait(0.1)
		for n in [10, 60, 58]:
			m._open_stage(n)
			await _wait(0.3)
			_cabe(m, "fase %d %s" % [n, lg])
			m._details(n)
			await _wait(0.3)
			_cabe(m, "detalhes %d %s" % [n, lg])
			for c in m.get_children():
				if c is CanvasLayer and c.layer == 16:
					c.queue_free()
			m._close_popup()
			await _wait(0.1)
		m._open_segredos()
		await _wait(0.3)
		_cabe(m, "segredos " + lg)
		m._close_popup()
	_check(janelas >= 54, "0.13: janelas cabem na tela nos 6 idiomas (%d)" % janelas)
	GameData.settings.lang = "pt"
	Loc.apply()
	UiKit.reload_fonts()
	# 2. baús: moedas e no máximo 2 itens
	var pior := 0
	for f in [12, 45, 70, 100]:
		main._state_010(f)
		for k in 24:
			for ti in 4:
				pior = maxi(pior, Meta.chest_tiered(k, ti).size())
	_check(pior == 3, "0.13: nenhum baú passa de 3 prêmios (%d)" % pior)
	# 3. QTE de 3 e 4 toques conta todos
	for id in ["gaivota", "centopeia", "dente_frio_furia"]:
		var q = preload("res://scripts/qte.gd").new()
		q.setup(id, 0.4, false)
		main.add_child(q)
		var i := 0
		while not q.resolved:
			if i < q.beats.size() and q.t >= float(q.beats[i]):
				i += 1
				_finger(Vector2(300, 900))
			await get_tree().process_frame
		_check(q.completo and q.acertos == q.beats.size() and i == q.beats.size(), "0.13: %s conta os %d toques" % [id, q.beats.size()])
	# 4. poder: 99,5% é pronto, e o toque no meio da cascata fica na fila
	main._state_010(66)
	GameData.awake = {"despertar": 1}
	GameData.pet = 4
	GameData.hp = GameData.max_hp()
	for k in ["tut_desp", "tut_vento", "tut_lobo", "tut_escuro", "tut_pedra"]:
		GameData.seen_story[k] = true
	main.goto_battle(66)
	await _wait_screen(Battle, 8.0)
	await _espera(func(): return main.current.intro_done and not main.current.board.locked)
	var b = main.current
	b.enemy.hp_cur = 99999.0
	b.enemy.hp = 99999.0
	b.enemy.every = 90
	b.countdown = 90
	b.meter = 0.0
	b._land(3, 0.9955)
	_check(b.meter == 1.0 and b.skill_btn.ready_to_fire(), "0.13: 99,5% de carga já é pronto")
	b.board.busy = true
	b.skill_btn.try_fire()
	_check(b._fila == "arco" and b.meter == 1.0, "0.13: toque durante a cascata entra na fila")
	b.board.busy = false
	_check(await _espera(func(): return b.meter < 0.5 and b._fila == ""), "0.13: e dispara quando as peças param")
	await _espera(func(): return not b.board.locked, 8.0)
	# 5. a dica não mostra peça escondida
	b.board.luz = {}
	for c in b.board.casas_tocha():
		b.board.grid[c.x][c.y].acesa = false
	_check(b.board.best_move(true).is_empty() and not b.board.best_move().is_empty(), "0.13: tudo escuro, nenhuma dica")
	b.board.ilumina(Vector2i(4, 4), 2, 3)
	var h: Array = b.board.best_move(true)
	_check(h.is_empty() or (not b.board.escura(h[0]) and not b.board.escura(h[1])), "0.13: a dica só usa peças claras")
	# 6. Despertar
	b.desp = 0.0
	b._perde_vida(GameData.max_hp() * 0.35)
	var meio: float = b.desp
	GameData.hp = GameData.max_hp()
	b._land(2, 50.0)
	_check(absf(meio - 0.5) < 0.02 and b.desp == meio, "0.13: a barra enche com saúde perdida e a cura não a esvazia")
	b._perde_vida(GameData.max_hp() * 0.40)
	b._update_ui()
	_check(b.desp_bar.pronto(), "0.13: barra do Despertar cheia")
	var atk0: float = b.hooks.attack_damage()
	b._on_despertar()
	await _espera(func(): return b.desp_t == 3 and not b.board.locked, 8.0)
	_check(is_equal_approx(b.hooks.attack_damage(), roundf(atk0 * 2.0)) or absf(b.hooks.attack_damage() - atk0 * 2.0) <= 1.0, "0.13: desperto, o golpe do inimigo dobra")
	var e0 := float(b.enemy.hp_cur)
	b._damage_enemy(100.0, false, true, true)
	_check(absf(e0 - float(b.enemy.hp_cur) - 200.0) < 1.0, "0.13: desperto, Arch causa o dobro")
	for k in 3:
		b.board.auto_move()
		await _espera(func(): return b.board.busy or b.board.locked, 3.0)
		await _espera(func(): return not (b.board.busy or b.board.locked) or b.ended, 20.0)
	_check(b.desp_t == 0, "0.13: o Despertar dura 3 jogadas (%d)" % b.desp_t)
	# 7. todo truque de inimigo roda sem travar o tabuleiro
	var vistos := {}
	for id in GameData.ENEMIES:
		var ab := str(GameData.ENEMIES[id].get("ability", ""))
		if ab == "" or vistos.has(ab):
			continue
		vistos[ab] = true
		if not GameData.ABILITY_INFO.has(ab):
			_check(false, "truque sem explicação: " + ab)
		b.enemy = GameData.enemy_stats(id, 66)
		b._enemy_id = id
		b.enemy["phase2"] = false
		b.enemy.hp_cur = float(b.enemy.hp) * 0.52
		b.hooks.preview()
		b._damage_enemy(float(b.enemy.hp) * 0.05, false)
		b.hooks.preview()
		GameData.hp = GameData.max_hp()
		for g in 5:
			b.hooks.after_attack()
			b.hooks.preview()
			b._update_ui()
			b.hooks.on_turn_end()
		b.hooks.quebra_defesas()
		b.hooks.acorda()
		b.poison = 0
	await _wait(0.8)
	await b.board.garante_jogada()
	_check(vistos.size() >= 30 and not b.board.find_moves().is_empty(), "0.13: %d truques de inimigo rodam e sobra jogada" % vistos.size())
	var rep := {}
	for id in GameData.ENEMIES:
		var ab := str(GameData.ENEMIES[id].get("ability", ""))
		rep[ab] = int(rep.get(ab, 0)) + 1
	_check(int(rep.get("fases", 0)) + int(rep.get("furia", 0)) == 1, "0.13: só o Lobo Alfa se enfurece")
	# 8. duas derrotas seguidas: presente e sugestão
	GameData.loss_row = {}
	var tem0 := 0
	for k in GameData.BOOSTER_ORDER:
		tem0 += GameData.mat(k)
	b._prepara_ajuda()
	_check(b._ajuda.is_empty(), "0.13: 1 derrota, sem ajuda")
	b._prepara_ajuda()
	var tem1 := 0
	for k in GameData.BOOSTER_ORDER:
		tem1 += GameData.mat(k)
	_check(b._ajuda.has("item") and tem1 == tem0 + 1 and GameData.next_booster == b._ajuda["item"], "0.13: 2 derrotas, 1 consumível de presente")
	# 9. Melhorar tudo, loja e sobras
	main._state_010(41)
	GameData.coins = 60000
	var antes := 0
	for u in GameData.UPGRADES:
		antes += GameData.upg(u.id)
	var mats0: Dictionary = GameData.mats.duplicate()
	var pl: Dictionary = Meta.melhorar_tudo(10, true)
	_check(GameData.mats == mats0 and GameData.coins == 60000, "0.13: ver o plano não gasta nada")
	var rr: Dictionary = Meta.melhorar_tudo(10)
	var depois := 0
	var neg := false
	for u in GameData.UPGRADES:
		depois += GameData.upg(u.id)
	for k in GameData.mats:
		neg = neg or int(GameData.mats[k]) < 0
	_check(rr["pecas"] == pl["pecas"] and depois > antes and not neg and int(rr["feitos"]) > 0, "0.13: Melhorar tudo sobe %d níveis e fabrica %d itens" % [depois - antes, int(rr["feitos"])])
	_check(GameData.coins >= 0 and (Meta.melhorar_tudo(10, true)["pecas"] as Dictionary).is_empty(), "0.13: gasta até não dar mais")
	var c0 := GameData.coins
	GameData.mats["ferro"] = 0
	_check(Meta.loja_compra("ferro", 6) and not Meta.loja_compra("ferro", 1) and GameData.mat("ferro") == 6 and GameData.coins == c0 - 240, "0.13: loja vende até o estoque do dia")
	_check(Meta.loja_vende("ferro", 6) == 60 and GameData.mat("ferro") == 0, "0.13: comprar custa 4 vezes a venda")
	GameData.shop_day = "2000-01-01"
	_check(Meta.loja_estoque("ferro") == 6, "0.13: o estoque volta no outro dia")
	GameData.mats["pelagem"] = 400
	var sb := Meta.sobras()
	_check(int(sb.get("pelagem", 0)) > 200 and int(sb.get("pelagem", 0)) < 400, "0.13: sobras guardam o que as melhorias pedem")
	GameData.save_game()
	GameData.awake = {"despertar": 1}
	GameData.loss_row = {"41": 2}
	GameData.save_game()
	GameData.awake = {}
	GameData.loss_row = {}
	GameData.load_game()
	_check(GameData.awake.has("despertar") and int(GameData.loss_row.get("41", 0)) == 2, "0.13: Despertar e derrotas ficam salvos")
	main.goto_village("loja")
	await _wait_screen(Village)
	_check(main.current.tab == "loja" and main.current.content.find_child("VenderSobras", true, false) != null, "0.13: aba Loja abre")
	# 10. desbloqueios e ponto do Despertar
	const Un := preload("res://scripts/unlocks.gd")
	GameData.act_done = false
	GameData.unlocked = 41
	_check(Un.at("loja") == 21 and not Un.has("forja") and Un.at("alcor") == 36 and Un.at("poder") == 37, "0.13: forja só na 42, loja na 21")
	main._state_010(100)
	GameData.awake = {}
	GameData.stars.erase("100")
	_check(GameData.awake_free() == 0 and not GameData.awake_up("despertar"), "0.13: sem vencer a 100, sem ponto")
	GameData.stars["100"] = 1
	main.goto_city("arvore")
	await _wait_screen(City)
	_check(main.current.pagina == "despertar", "0.13: Alcor abre na página do Despertar quando há ponto")
	main.current._aprende_despertar()
	await _wait(0.4)
	_check(GameData.awake.has("despertar") and GameData.awake_free() == 0 and not GameData.awake_up(""), "0.13: o ponto da 100 libera só o Despertar")
	# 11. fase 100 sem festa
	GameData.settings.touch_qte = 2
	GameData.stars.erase("100")
	main.goto_battle(100)
	await _wait_screen(Battle, 8.0)
	await _espera(func(): return main.current.intro_done)
	b = main.current
	for k in ["x100", "y100", "z100", "w100", "m100"]:
		GameData.seen_story[k] = true
	b._despertar = true
	b.enemy.hp_cur = 1.0
	b._damage_enemy(50.0, true)
	b._victory()
	await _wait(1.4)
	_check(b.hero.a_cel < 0.05 and b.hero.mood < 0.0, "0.13: Arch não comemora na fase 100")
	_check(await _espera(func(): return _btn(b, "Ir para Alcor", true) != null or _btn(b, "Continuar", true) != null, 15.0), "0.13: a 100 fecha e leva a Alcor")
	GameData.act_done = false
	# 12. reta final variada
	var ini := {}
	for n in range(91, 101):
		for id in GameData.stage(n)["enemies"]:
			ini[id] = int(ini.get(id, 0)) + 1
	_check(ini.size() >= 11 and ini.values().max() <= 3, "0.13: fases 91 a 100 com %d inimigos diferentes" % ini.size())
	main.goto_map({})
	await _wait_screen(MapScreen)


# ======================= 0.14 =======================

func _luta(n: int) -> Node:
	main.goto_battle(n)
	await _wait_screen(Battle, 8.0)
	await _espera(func(): return main.current.has_method("_luta_pronta") or bool(main.current.intro_done) and not main.current.board.locked, 12.0)
	return main.current


func _test_014() -> void:
	GameData.settings.touch_qte = 2
	# 1. fase 100: a Sombra nunca cai antes de Bram, nem com dano absurdo
	for caso in ["de uma vez", "na contagem", "lobo"]:
		main._state_010(100)
		GameData.stars.erase("100")
		GameData.pet = 5
		for k in ["x100", "y100", "z100", "w100", "m100"]:
			GameData.seen_story[k] = true
		var b = await _luta(100)
		if caso == "na contagem":
			b.enemy.hp_cur = float(b.enemy.hp) * 0.4
			await b._final_turno()
			_check(b._golpe == 3 and not b._despertar, "0.14: 100, a contagem começa com metade da vida")
		if caso == "lobo":
			b.lobo_meter = 1.0
			b.enemy.hp_cur = 5.0
			b._on_lobo()
			await _espera(func(): return not b.board.locked, 8.0)
		b._damage_enemy(999999.0, true, true)
		_check(float(b.enemy.hp_cur) == 1.0 and not b.enemy.get("dead", false) and not b.victory_pending, "0.14: 100 (%s), a Sombra fica com 1 de vida" % caso)
		_check(not b.bram.get("dead"), "0.14: 100 (%s), Bram ainda de pé" % caso)
		await b._final_turno()
		_check(b.bram.get("dead") and b._despertar, "0.14: 100 (%s), Bram cai e Arch desperta" % caso)
		_check(float(b.enemy.hp_cur) >= float(b.enemy.hp) * 0.24, "0.14: 100 (%s), a parte final tem luta" % caso)
		b._damage_enemy(999999.0, true, true)
		_check(b.enemy.get("dead", false) and b.victory_pending, "0.14: 100 (%s), agora ela cai" % caso)
	# 2. bônus do lobo só em quem levou a mordida
	main._state_010(100)
	GameData.pet = 4
	var b = await _luta(96)
	b.enemy.hp_cur = 1.0
	b.lobo_meter = 1.0
	var primeiro: Dictionary = b.enemy
	b._on_lobo()
	await _espera(func(): return not is_same(primeiro, b.enemy) and not b.board.locked, 10.0)
	_check(b.wave == 1 and b.marca_t == 0 and b.countdown == int(b.enemy.every), "0.14: a marca e o susto não passam para o próximo inimigo")
	b.lobo_meter = 1.0
	b._on_lobo()
	await _espera(func(): return not b.board.locked, 8.0)
	_check(b.marca_t == 2 and b.countdown == int(b.enemy.every) + 1, "0.14: em quem levou a mordida, valem")
	_check(b.block >= GameData.max_hp() * 0.14, "0.14: a mordida do Guardião dá escudo")
	# 3. o lobo não dá vida extra
	GameData.hp = 5.0
	b.block = 0.0
	b.enemy["atk"] = 9999.0
	b._struck = false
	b._enemy_strike()
	_check(GameData.hp <= 0.0, "0.14: o lobo não salva mais do golpe final")
	# 4. posturas e golpe mágico
	main._state_010(100)
	GameData.pet = 5
	GameData.postura = "elemental"
	b = await _luta(96)
	var d0: float = b.hooks.attack_damage()
	GameData.postura = "defensiva"
	_check(b.magico() and absf(b.hooks.attack_damage() - roundf(d0 * 0.9)) <= 1.0, "0.14: Defensiva corta 10% do golpe mágico")
	b.enemy["tipo"] = "fisico"
	_check(b.hooks.attack_damage() == d0, "0.14: Defensiva não vale para golpe físico")
	b.enemy["tipo"] = "magico"
	GameData.postura = "ofensiva"
	var e0: float = b._elem("raio")
	GameData.postura = "elemental"
	_check(absf(b._elem("raio") / e0 - 1.05) < 0.001, "0.14: Elemental dá +5% aos elementos")
	GameData.pet = 4
	_check(b.postura() == "", "0.14: postura só com o Lobo da Serra")
	# 5. reações: o poder consome todas as cargas, elemento por elemento
	for pw in ["mira", "corda", "solar"]:
		main._state_010(100)
		GameData.pet = 5
		GameData.tree = {"fogo": 3, "gelo": 3, "raio": 3}
		GameData.power = pw
		b = await _luta(98)
		b.enemy.hp = 99999.0
		b.enemy.hp_cur = 99999.0
		b.burn = 4
		b.frost = 3
		b.raios = 4
		b.meter = 1.0
		GameData.hp = 100.0
		var esc: float = b.block
		b._on_skill()
		var ok: bool = await _espera(func(): return not b.board.locked and b.meter < 1.0, 14.0)
		_check(ok and b.burn == 0 and b.frost == 0 and b.raios == 0, "0.14: %s consome as cargas dos três elementos" % pw)
		_check(float(b.enemy.hp_cur) < 99999.0 - GameData.skill_dmg() * 0.6, "0.14: %s, a reação causa dano" % pw)
		if pw == "corda":
			_check(int(b.laco[1]) > 0 and b.meter >= 0.25, "0.14: corda deixa o laço em chamas e devolve carga")
		elif pw == "solar":
			_check(GameData.hp > 100.0 and b.block > esc, "0.14: solar cura e dá escudo")
	_check(GameData.TREE_ORDER.size() == 3 and not GameData.TREE.has("veneno"), "0.14: o Veneno saiu da árvore")
	for el in GameData.TREE_ORDER:
		for g in 5:
			var a: Array = GameData.tree_info(el, g)
			var c: Array = GameData.tree_info(el, g + 1)
			_check(a.size() == c.size() and range(a.size()).any(func(i): return a[i][1] != c[i][1]), "0.14: %s, o grau %d melhora algum número" % [el, g + 1])
	# 6. Flecha Solar em dobro
	main._state_010(100)
	GameData.tree = {}
	GameData.pet = 0
	GameData.power = "solar"
	b = await _luta(97)
	b.skill_mult = 1.0
	b.in_flight = 1
	var h0 := float(b.enemy.hp_cur)
	b._skill_hit("solar")
	_check(absf(h0 - float(b.enemy.hp_cur) - roundf(GameData.skill_dmg() * 1.6)) <= 2.0, "0.14: Flecha Solar causa o dobro em espectro")
	# 7. conjunto 2x2
	var m: Array = b.board.arma_quadrado(0)
	_check(m.size() == 2, "0.14: o tutorial arma um 2x2")
	if m.size() == 2:
		var q0 := int(GameData.counters.get("quad", 0))
		b.board.so_troca = m
		b.board.try_swap(m[0], m[1])
		await _espera(func(): return not b.board.busy and not b.board.locked or b.ended, 12.0)
		_check(int(GameData.counters.get("quad", 0)) > q0, "0.14: quatro iguais em quadrado formam conjunto")
	main._state_010(60)
	GameData.pet = 2
	b = await _luta(55)
	b.enemy.hp = 99999.0
	b.enemy.hp_cur = 99999.0
	b.enemy["every"] = 0
	var v0 := float(b.enemy.hp_cur)
	b._on_group("Q", 0, Vector2(450, 900), 4, 1)
	b._on_group("Q", 5, Vector2(450, 900), 4, 1)
	await _espera(func(): return b._botes == 0, 8.0)
	_check(v0 - float(b.enemy.hp_cur) >= roundf(GameData.skill_dmg() * 0.5 * 0.25) * 2.0 - 2.0 and b.lobo_meter < 0.05, "0.14: 2x2 de Flechas ou Patas chama o lobo, sem gastar a barra (%d)" % int(v0 - float(b.enemy.hp_cur)))
	# 8. bolsa
	GameData.mats = {"b_perf": 2, "b_cha": 3, "b_capa": 3, "b_isca": 3}
	GameData.hp = GameData.max_hp() * 0.4
	b.enemy["every"] = 3
	b.bolsa.usados = 0
	b.board.locked = false
	var hp0 := GameData.hp
	var mv: int = b.moves_used
	b.bolsa.abre()
	await _wait(0.2)
	_check(b.bolsa.painel != null and b.board.locked, "0.14: a bolsa abre e o tabuleiro espera")
	b.bolsa.usa("b_cha")
	_check(GameData.hp > hp0 and GameData.mat("b_cha") == 2 and not b.board.locked and b.moves_used == mv, "0.14: o Chá cura no meio da luta sem gastar jogada")
	var cd: int = b.countdown
	b.bolsa.usa("b_isca")
	_check(b.countdown == cd + 2, "0.14: a Isca atrasa o inimigo atual")
	b.bolsa.usa("b_perf")
	_check(b.board.escolhe.is_valid() and GameData.mat("b_perf") == 2, "0.14: a Perfurante espera a escolha da peça")
	for x in b.board.W:
		for y in b.board.H:
			var p = b.board.grid[x][y]
			if b.board.escolhe.is_valid() and p.kind < 9 and p.ice == 0 and p.special == 0:
				b.board.escolhe.call(Vector2i(x, y))
				_check(p.special in [1, 2] and GameData.mat("b_perf") == 1, "0.14: a peça tocada vira Perfurante")
	b.bolsa.usa("b_capa")
	_check(GameData.mat("b_capa") == 3 and b.bolsa.usados == 3, "0.14: no máximo 3 itens por luta")
	# 9. baús de uma vez
	main._state_010(90)
	GameData.chests_opened = 0
	var prontos := Meta.chests_ready()
	var c0 := GameData.coins
	var got := Meta.open_all()
	_check(prontos > 5 and Meta.chests_ready() == 0 and GameData.coins == c0 + int(got["coins"]) and (got["_conta"] as Array).reduce(func(a, x): return a + x, 0) == prontos, "0.14: %d baús abertos de uma vez" % prontos)
	# 10. missões do lugar e troca
	for f in [12, 30, 45, 65, 80, 100]:
		main._state_010(f)
		GameData.quests = []
		GameData.quest_next = 0
		var ruins := 0
		for i in 30:
			Meta.fill_quests()
			for qq in GameData.quests:
				if not Meta.quest_ok(Meta.QUESTS[int(qq["q"]) % Meta.QUESTS.size()]["key"]):
					ruins += 1
			GameData.quests.remove_at(0)
		_check(ruins == 0, "0.14: na fase %d, só pedidos do lugar" % f)
	main._state_010(65)
	GameData.quests = []
	Meta.fill_quests()
	GameData.coins = 5000
	var antigo: Dictionary = GameData.quests[0]
	_check(Meta.quest_troca(0) and GameData.coins == 5000 - Meta.quest_troca_custo() and not is_same(antigo, GameData.quests[0]), "0.14: trocar missão custa moedas")
	# 11. colheita: o ouro sobe na tela na hora
	GameData.stars["64"] = 3
	main.goto_map({})
	await _wait_screen(MapScreen)
	var txt0: String = main.current.moeda_chip.lbl.text
	Meta.quick_farm(64)
	await _wait(0.1)
	_check(main.current.moeda_chip.lbl.text != txt0 and main.current.moeda_chip.lbl.text == UiKit.fmt_int(GameData.coins), "0.14: o contador de moedas acompanha a colheita")
	# 12. save antigo com Veneno: pontos, moedas e fungos voltam
	GameData.reset_progress(false)
	var velho := {"v": 4, "unlocked": 90, "coins": 100, "mats": {"fungo": 1}, "tree": {"fogo": 2, "veneno": 3}, "xp": 8000, "pet": 5, "quests": [{"q": 25, "base": 3}], "quest_next": 27, "seen_story": {}}
	var fh := FileAccess.open(GameData.save_path, FileAccess.WRITE)
	fh.store_string(JSON.stringify(velho))
	fh.close()
	GameData.load_game()
	_check(GameData.coins == 100 + 600 + 1050 + 1500 and GameData.mat("fungo") == 1 + 3 + 6 + 9 and GameData.tree_spent() == 2 and GameData.tree_rank("fogo") == 2, "0.14: quem investiu em Veneno recebe tudo de volta")
	_check(Meta.QUESTS[int(GameData.quests[0]["q"]) % Meta.QUESTS.size()]["key"] == Meta.QUESTS[25 % 19]["key"], "0.14: a missão em curso continua a mesma")
	# 13. 95 com tochas; 96 a 100 só espectros
	_check(int(GameData.stage(95)["tochas"]) > 0, "0.14: a 95 tem tochas")
	var todos := true
	for f in range(96, 101):
		for id in GameData.stage(f)["enemies"]:
			todos = todos and bool(GameData.ENEMIES[id].get("espectro", false))
	_check(todos, "0.14: 96 a 100 só com espectros")
	main._state_010(41)
	main.goto_map({})
	await _wait_screen(MapScreen)


## Estado de quem chegou à fase n do Ato 3, com os tutoriais já vistos.
func _ato3(n: int) -> void:
	load("res://scripts/dev_panel.gd").estado(n)
	GameData.autotest = false
	for k in ["tut_cav", "tut_cav_peca", "tut_cav_golpe", "tut_cav_oracao", "tut_duo", "tut_duo0", "tut_lanterna", "tut_esporo", "tut_escuro", "tut_pedra", "tut_lobo", "tut_vento", "tut_desp", "tut_quad", "tut_quad_lobo", "tut_bolsa", "tut_tipo", "tut_reac", "qte_def", "qte_sk", "tut_igreja", "tut_postura"]:
		GameData.seen_story[k] = true
	for k in GameData.STORY:
		GameData.seen_story[k] = true


func _test_015() -> void:
	# 1. dados das fases 101 a 150
	var ruins := []
	for n in range(101, 151):
		var st: Dictionary = GameData.stage(n)
		for id in st["enemies"]:
			if not GameData.ENEMIES.has(id):
				ruins.append("%d %s" % [n, id])
	_check(GameData.stages.size() == 150 and ruins.is_empty(), "0.15: 150 fases, todas com inimigos que existem %s" % str(ruins))
	for id in ["cavaleiro", "cavalo", "cavalo_natal", "coracao_fungico"]:
		_check(ResourceLoader.exists("res://art/pers/%s/atlas.png" % id), "0.15: desenho de %s" % id)
	# 2. save de quem terminou o Ato 2 abre a 101
	GameData.reset_progress(false)
	var est := {}
	for i in range(1, 101):
		est[str(i)] = 2
	var fh := FileAccess.open(GameData.save_path, FileAccess.WRITE)
	fh.store_string(JSON.stringify({"v": 5, "unlocked": 100, "act_done": true, "coins": 777, "stars": est, "mats": {}, "xp": 9900, "seen_story": {}, "buildings": {"horta": 3}}))
	fh.close()
	GameData.load_game()
	_check(GameData.unlocked == 101 and not GameData.act_done and GameData.coins == 777 and GameData.bld("horta") == 3, "0.15: quem venceu a 100 começa a 101 com tudo guardado")
	# 3. sem Cavaleiro até a 134; com ele, Escudo e Moeda saem
	_ato3(134)
	var b = await _luta(134)
	_check(b.cav == null and b.board.grid[0][0].kind != 6, "0.15: na 134 ele ainda não luta")
	_ato3(137)
	b = await _luta(137)
	var tipos := {}
	for x in b.board.W:
		for y in b.board.H:
			tipos[int(b.board.grid[x][y].kind)] = true
	_check(b.cav != null and tipos.has(6) and not tipos.has(1) and not tipos.has(4), "0.15: na 137 as peças são %s" % str(tipos.keys()))
	b.block = 0.0
	var v0: float = b.enemy.hp_cur
	b.cav.peca(3.0, 0.2, false)
	_check(b.block > 0.0 and float(b.enemy.hp_cur) < v0 and b.cav.meter >= 0.19, "0.15: a peça de aço dá dano, escudo e carga")
	# 4. um círculo: golpe; dois: oração que protege por duas jogadas
	b.cav.meter = 1.0
	b.block = 0.0
	v0 = b.enemy.hp_cur
	await b.cav.toque()
	_check(b.block > 0.0 and (float(b.enemy.hp_cur) < v0 or b.enemy.get("dead", false)) and b.cav.meter < 0.5, "0.15: golpe de um círculo")
	await _espera(func(): return not b.board.locked and not b.enemy.get("dead", false), 10.0)
	b.cav.meter = 2.0
	await b.cav.toque()
	_check(b.cav.bencao == 2 and b.cav.meter < 0.05, "0.15: oração vale duas jogadas")
	b.block = 0.0
	var h0 := GameData.hp
	await b._enemy_attack()
	_check(GameData.hp == h0, "0.15: abençoados não perdem saúde")
	b.cav.passa_jogada()
	b.cav.passa_jogada()
	_check(b.cav.bencao == 0, "0.15: a bênção acaba")
	# 5. dois inimigos ao mesmo tempo
	_ato3(140)
	b = await _luta(140)
	_check(b.duo != null and b.duo.vivo(0) and b.duo.vivo(1), "0.15: a 140 tem dois inimigos de pé")
	if b.duo:
		var um: float = b.enemy.hp_cur
		var a0: int = b.duo.alvo
		b.duo.escolhe(1 - a0)
		_check(b.duo.alvo == 1 - a0, "0.15: tocar no outro muda o alvo")
		b._damage_enemy(50.0, true)
		b.duo.usa(a0)
		_check(float(b.enemy.hp_cur) == um, "0.15: o dano fica só no alvo")
		b.duo.usa(1 - a0)
		b._damage_enemy(9999999.0, true, true)
		await _espera(func(): return b.duo.alvo == a0 and not b.board.locked, 12.0)
		_check(not b.ended and not b.victory_pending and b.duo.vivo(a0), "0.15: um cai, a luta continua com o outro")
		b._damage_enemy(9999999.0, true, true)
		if not b.board.locked:
			b.board.locked = true
			b._depois_do_poder()
		_check(await _espera(func(): return b.ended, 15.0), "0.15: os dois no chão, vitória")
	# 6. mina: lanterna em dois terços e esporos
	_ato3(143)
	b = await _luta(143)
	_check(await _espera(func(): return b.board.lanterna, 8.0) and b.board.cipo_left() > 0, "0.15: na 143 há lanterna e %d esporos" % b.board.cipo_left())
	var e0: int = b.board.cipo_left()
	b.board.cortou = false
	h0 = GameData.hp
	await b._fim_da_jogada()
	_check(b.board.cipo_left() > e0 and GameData.hp < h0, "0.15: esporo que ninguém limpa cresce e envenena")
	# 7. Coração Fúngico: regenera com esporos, não sem eles
	_ato3(150)
	b = await _luta(150)
	b.enemy.hp_cur = float(b.enemy.hp) * 0.5
	if b.board.cipo_left() == 0:
		b.board.semeia(3)
		await _wait(0.6)
	v0 = b.enemy.hp_cur
	b.hooks.on_turn_end()
	_check(float(b.enemy.hp_cur) > v0, "0.15: com esporos o Coração se cura")
	# 8. fase inteira de cada grupo joga sem travar
	for n in [104, 112, 127, 133, 139, 141, 148, 150]:
		_ato3(n)
		b = await _luta(n)
		for i in 4:
			if b.ended:
				break
			var mv: Array = b.board.find_moves()
			if mv.is_empty():
				break
			b.board.try_swap(mv[0][0], mv[0][1])
			await _espera(func(): return b.board.busy or b.board.locked, 3.0)
			await _espera(func(): return not (b.board.busy or b.board.locked) or b.ended, 25.0)
		_check(not (b.board.busy or b.board.locked) or b.ended, "0.15: fase %d joga sem travar" % n)
	# 9. combos do Despertar com três cargas
	for c in [["fogo", "solar"], ["gelo", "mira"], ["raio", "corda"]]:
		_ato3(120)
		GameData.power = c[1]
		b = await _luta(120)
		b.enemy.hp = 999999.0
		b.enemy.hp_cur = 999999.0
		b.desp_t = 3
		match c[0]:
			"fogo": b.burn = 4
			"gelo": b.frost = 3
			"raio": b.raios = 4
		b.meter = 1.0
		b._on_skill()
		_check(await _espera(func(): return GameData.seen_story.has("desp_%s_%s" % c) and not b.board.locked, 16.0), "0.15: Despertar com %s e %s libera o combo novo" % c)
	# 10. Igreja: comprar, trocar arma e aparência
	_ato3(140)
	GameData.coins = 99999
	for m in ["joia", "ferro", "couro"]:
		GameData.mats[m] = 99
	var dano0 := GameData.cav_pec_dano()
	var esc0 := GameData.cav_pec_escudo()
	_check(GameData.cav_up("galope") and GameData.cav_pec_dano() > dano0 and GameData.cav_pec_escudo() > esc0, "0.15: o cavalo melhora dano e escudo")
	main.goto_igreja()
	await _wait(1.4)
	main.current._set_tab("cavalo")
	await _wait(0.4)
	_check(main.current.find_child("Aparencias", true, false) == null, "0.15: sem aparência ganha, sem seletor")
	# 11. presente do dia: sete dias, cavalo de Natal só no teste e uma vez só
	GameData.args["beta"] = "1"
	GameData.daily_i = 0
	for i in 7:
		GameData.daily_last = ""
		var r := GameData.daily_reward(GameData.daily_i)
		_check(not r.is_empty() and r.has("skin_cavalo_natal") == (i == 6), "0.15: presente do dia %d: %s" % [i + 1, str(r)])
		GameData.daily_take()
	_check(GameData.skins.has("cavalo_natal") and GameData.cavalo_look() == "cavalo_natal", "0.15: no 7º dia, o Cavalo de Natal")
	_check(not GameData.daily_reward(13).has("skin_cavalo_natal"), "0.15: na semana seguinte vem só o baú")
	GameData.args.erase("beta")
	GameData.load_game()
	_check(GameData.cavalo_look() == "cavalo_natal", "0.15: o cavalo ganho continua fora do teste")
	GameData.skins = {}
	_check(not GameData.daily_reward(6).has("skin_cavalo_natal"), "0.15: fora do teste não aparece")
	GameData.skins = {"cavalo_natal": 1}
	main.current._refresh()
	await _wait(0.3)
	_check(main.current.find_child("Aparencias", true, false) != null, "0.15: o seletor aparece na Igreja")
	# 12. cenas antes da 101, da 104 e da 150 existem
	for k in ["festa", "cinzas", "tesouro"]:
		_check(Cinema.tem(k), "0.15: cena %s" % k)
	main._state_010(41)
	main.goto_map({})
	await _wait_screen(MapScreen)
