extends RefCounted
## Capturas das novidades de regra: --v14=regras:<cena>  (quad, bolsa, tipo, reac, treino, treinod, postura, bau, missoes, opcoes)

const Lay = preload("res://scripts/lay.gd")

var main


func run(mm, a: Array) -> void:
	main = mm
	var cena := str(a[0]) if a.size() > 0 else "bolsa"
	main._state_010(int(a[1]) if a.size() > 1 else 60)
	GameData.pet = 2
	GameData.args["qa"] = "1"
	GameData.args["tut"] = "1"
	for k in ["tut_lobo", "tut_pedra", "tut_vento", "tut_desp", "tut_escuro", "tut_quad", "tut_quad_lobo", "tut_bolsa", "tut_tipo", "tut_reac", "treino_elem"]:
		GameData.seen_story[k] = true
	GameData.settings.touch_qte = 2
	match cena:
		"quad", "bolsa", "tipo", "reac":
			GameData.mats["b_cha"] = 2
			GameData.mats["b_isca"] = 1
			GameData.seen_story.erase({"quad": "tut_quad_lobo", "bolsa": "tut_bolsa", "tipo": "tut_tipo", "reac": "tut_reac"}[cena])
			if cena in ["tipo", "reac"]:
				main._state_010(97)
				GameData.pet = 5
				GameData.tree = {"fogo": 3, "gelo": 2, "raio": 2}
				for k in ["tut_vento", "tut_desp", "tut_quad", "tut_quad_lobo", "tut_bolsa", "tut_reac", "tut_tipo", "tut_lobo"]:
					GameData.seen_story[k] = true
				GameData.seen_story.erase({"tipo": "tut_tipo", "reac": "tut_reac"}[cena])
			main.goto_battle(55 if cena in ["quad", "bolsa"] else 96)
			await main._wait_real(4.2)
			var b = main.current
			if cena == "reac":
				b.burn = 4
				b.meter = 1.0
				b._update_ui()
				b._ensina_reacao()
				await main._wait_real(0.8)
			await main._snap("r_%s_1" % cena)
			if cena == "quad":
				var m: Array = b.board.so_troca
				if m.size() == 2:
					b.board.try_swap(m[0], m[1])
				for k in 9:
					await main._wait_real(0.13)
					await main._snap("r_quad_%d" % (k + 2))
			elif cena == "bolsa":
				b.bolsa.abre()
				await main._wait_real(1.3)
				await main._snap("r_bolsa_2")
			elif cena == "reac":
				b._on_skill()
				for k in 10:
					await main._wait_real(0.22)
					await main._snap("r_reac_%d" % (k + 2))
		"treino", "treinod":
			main.goto_city("arvore")
			await main._wait_real(1.2)
			var T = load("res://scripts/treino.gd")
			var c = T.new()
			c.modo = "despertar" if cena == "treinod" else "elementos"
			main.add_child(c)
			await main._wait_real(1.6 if cena == "treino" else 3.2)
			await main._snap("t_1")
			if cena == "treino":
				c.el = str(a[2]) if a.size() > 2 else "fogo"
				c._sinal = "el"
				await main._wait_real(1.0)
				for i in 3:
					c._sinal = "tiro"
					await main._wait_real(0.9)
				await main._snap("t_2")
				c._sinal = "arco"
				for k in 6:
					await main._wait_real(0.2)
					await main._snap("t_3%d" % k)
				await main._wait_real(2.0)
				await main._snap("t_4")
			else:
				c._sinal = "fio"
				for k in 4:
					await main._wait_real(0.35)
					await main._snap("t_2%d" % k)
				await main._wait_real(1.2)
				c._sinal = "tiro"
				await main._wait_real(0.55)
				await main._snap("t_3")
		"postura":
			main._state_010(95)
			GameData.pet = 5
			GameData.seen_story["tut_postura"] = true
			main.goto_city("cura")
			await main._wait_real(1.6)
			main.current.scroller.scroll_vertical = 900
			await main._wait_real(0.4)
			await main._snap("p_1")
		"bau":
			GameData.chests_opened = 3
			main.goto_map({})
			await main._wait_real(1.4)
			main.current._open_bau()
			await main._wait_real(0.8)
			await main._snap("b_1")
			main.current._do_open_todos()
			for k in 14:
				await main._wait_real(0.7)
				for c in main.current.get_children():
					if c is CanvasLayer and c.layer == 36:
						c._tap()
				if k % 3 == 2:
					await main._snap("b_2%02d" % k)
		"final":
			# a fase 100 inteira até o "Obrigado por jogar", tocando na tela como um jogador
			main._state_010(100)
			GameData.pet = 5
			GameData.awake = {}
			GameData.args.erase("qa")
			GameData.args.erase("tut")
			for k in ["cine_trono", "m100", "cine_fim100", "z100", "w100", "fim2", "tut_despertar", "treino_desp"]:
				GameData.seen_story.erase(k)
			for k in ["tut_vento", "tut_desp", "tut_quad", "tut_quad_lobo", "tut_bolsa", "tut_reac", "tut_tipo", "tut_lobo"]:
				GameData.seen_story[k] = true
			main.goto_battle(100)
			var foi := ""
			for k in 420:
				await main._wait_real(0.35)
				var onde := await _toca(k)
				if onde != foi:
					foi = onde
					print("FINAL ", k, " ", onde)
					await main._snap("z_%03d" % k)
				if GameData.seen_story.has("fim2"):
					break
			await main._wait_real(1.0)
			await main._snap("z_fim")
			print("FINAL fim2=", GameData.seen_story.has("fim2"), " awake=", GameData.awake)
		"missoes":
			GameData.quests = []
			load("res://scripts/meta.gd").fill_quests()
			main.goto_village("missoes")
			await main._wait_real(1.6)
			await main._snap("m_1")
		"opcoes":
			main.goto_map({})
			await main._wait_real(1.2)
			main.open_settings()
			await main._wait_real(0.8)
			await main._snap("o_1")


## Um toque onde o jogador tocaria. Devolve o nome do que estava na tela.
func _toca(k: int) -> String:
	var tree: SceneTree = main.get_tree()
	var alvo := Vector2(450, 1300)
	var onde := "?"
	var fala := false
	for no in tree.root.find_children("*", "", true, false):
		var sc: Script = no.get_script()
		if sc == null:
			continue
		var arq := sc.resource_path.get_file()
		if arq == "cinema.gd":
			_clica(alvo)
			return "cinema %s %s" % [no.id, str(no.get("n_plano"))]
		if arq == "dialog.gd":
			fala = true
		if arq == "foco.gd" and no.get("_acabou") == false:
			onde = "foco"
			alvo = (no.r as Rect2).get_center()
	if fala:
		_clica(alvo)
		return "conversa %d" % (k / 6)
	if onde == "foco":
		_clica(alvo)
		return "foco %s" % str(alvo.round())
	var b = main.current
	if b != null and b.get("enemy") is Dictionary and not b.get("ended"):
		if not b.board.locked and not b.victory_pending:
			b._damage_enemy(float(b.enemy.hp) * 0.2, false, true, false)
			GameData.hp = GameData.max_hp()
			if not b.victory_pending:
				b.board.auto_move()
		return "luta golpe=%s despertar=%s fim=%s" % [str(b._golpe), str(b._despertar), str(b.victory_pending)]
	for nome in ["Fio", "Arco"]:
		for c in tree.root.find_children(nome, "Control", true, false):
			if c.is_visible_in_tree() and k % 2 == 0:
				_clica(c.get_global_rect().get_center())
				return "treino " + nome
	var nomes := ["Continuar", "Coletar", "Entendi!", "Aprender", "Despertar", "Atirar!", "Próximo", "Alcor", "Ir para Alcor", "Mapa"]
	for alvo_nome: String in nomes:
		for c in tree.root.find_children("*", "Button", true, false):
			if c.is_visible_in_tree() and not c.disabled and (c.text == alvo_nome or c.name == alvo_nome) and c.get_global_rect().get_center().y < Lay.h():
				_clica(c.get_global_rect().get_center())
				return "botao " + alvo_nome
	_clica(alvo)
	return "nada"


func _clica(p: Vector2) -> void:
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = ap
		e.position = p
		e.global_position = p
		main.get_viewport().push_input(e, true)
