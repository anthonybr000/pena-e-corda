extends RefCounted
## Capturas da guilda: --shots=/pasta --vg=<cena>[:args]
##   chegada:ids | sede:aba | prepara:m | luta:m[:s] | poder:m:heroi:1|2 | ataque:m:i | fim:m:destaque | visita
const Guilda = preload("res://scripts/guilda.gd")
var main


func run(mm, a: Array) -> void:
	main = mm
	GameData.autotest = false
	GameData.args["qa"] = "1"
	GameData.args["dev"] = "1"
	GameData.settings.touch_qte = 0
	GameData.guilda = {}
	var x := str(a[1]) if a.size() > 1 else ""
	var y := str(a[2]) if a.size() > 2 else ""
	var z := str(a[3]) if a.size() > 3 else ""
	var eq: Array = str(GameData.args.get("eq", "kaia,toras,mirela")).split(",")
	match str(a[0]):
		"fluxo":
			await _fluxo()
		"chegada":
			main.fade.color.a = 0.0
			var C = load("res://scripts/guilda_cena.gd")
			C.chegada(main, Array(x.split(",")))
			for i in int(y if y != "" else "10"):
				await main._wait_real(1.4)
				await main._snap("chegada_%02d" % i)
		"fim":
			main.fade.color.a = 0.0
			_todos()
			Guilda.feita(x)["v"] = 1
			load("res://scripts/guilda_cena.gd").fim(main, {"missao": x, "equipe": eq, "destaque": y, "obj": int(z if z != "" else "3"), "sem_poder": false})
			for i in 12:
				await main._wait_real(1.4)
				await main._snap("fim_%02d" % i)
		"g":        # g:<tela>:<lugar ou herói>:<nível das obras>  tela = mapa | lugar | missoes | herois | heroi | encomendas | mercador | despensa | reuniao | obra | inaugura
			GameData.unlocked = int(GameData.args.get("fase", "60"))
			if GameData.args.has("zero"):
				for h in ["kaia", "toras", "mirela"]:
					Guilda.entra(h)
			else:
				_todos()
				Guilda.e()["mat"] = {"carne": 6, "erva": 4, "minerio": 7, "la": 3, "seda": 1, "prego": 1}
				Guilda.e()["itens"] = {"sopa": 2, "antidoto": 1, "broquel": 1}
				Guilda.e()["selo"] = 130
				Guilda.e()["vistos"]["ordem"] = 1
				for h in Guilda.ORDEM:
					Guilda.h(h)["xp"] = Guilda.xp_ate(int(GameData.args.get("nv", "4")))
					Guilda.h(h)["tar"] = Guilda.PROF[Guilda.HEROIS[h]["prof"]]["faz"][0]
				Guilda.h("mirela")["tar"] = "treina"
				Guilda.h("toras")["cansa"] = Guilda.agora() + 1100
				Guilda.h("toras")["dorme"] = true
				Guilda.e()["lacos"] = {"kaia+toras": 2, "kaia+mirela": 1}
				for h in Guilda.ORDEM:
					Guilda.h(h)["papo"] = 1
				var nz := int(z if z != "" else "3")
				for q in Guilda.SALAS:
					Guilda.e()["salas"][q] = nz
				for q in ["celeiro", "ninho", "estrada"]:
					Guilda.feita(q)["v"] = 2
					Guilda.feita(q)["est"] = [true, false, true]
			if GameData.args.has("viaja"):
				Guilda.parte("celeiro", ["kaia", "toras", "mirela"] if GameData.args.has("zero") else ["kaia", "dorn", "teo"])
			if x == "obra" or x == "inaugura" or GameData.args.has("obra"):
				var qo: String = str(GameData.args.get("obra", y))
				Guilda.e()["obras"][qo] = {"tot": 900, "resta": 500.0 if x != "inaugura" else 0.0, "t": Guilda.agora()}
				if Guilda.tem("dorn"):
					Guilda.h("dorn")["tar"] = "obra"
			main.goto_guilda()
			await main._wait_real(1.4)
			var g = main.current
			match x:
				"lugar", "obra", "inaugura", "reuniao", "fala", "folhaobra": g.entra("salao" if x == "reuniao" else y)
				"missoes": g._abre_missoes()
				"herois": g._abre_herois()
				"encomendas": g._abre_encomendas()
				"mercador": g._abre_mercador()
				"despensa": g._abre_despensa()
				"heroi": g.abre_heroi(y, str(GameData.args.get("aba", "poderes")))
			await main._wait_real(0.9)
			if x == "reuniao":
				g.lugar._abre_reuniao()
				await main._wait_real(1.4)
			elif x == "fala":
				g.lugar._fala_com(g.lugar.gente.keys()[0])
				await main._wait_real(1.2)
			elif x == "folhaobra":
				g.lugar._folha_obra()
				await main._wait_real(0.8)
			elif x == "inaugura":
				g.lugar._inaugura()
			for i in int(GameData.args.get("nq", "1")):
				await main._snap("g_%s_%s_%s%d" % [x, y, str(GameData.args.get("aba", "")), i])
				await main._wait_real(float(GameData.args.get("dt", "0.5")))
		"ano":
			GameData.unlocked = int(x)
			GameData.args.erase("qa")
			GameData.args["festa"] = "1"
			GameData.daily_last = Time.get_date_string_from_system()
			for q in 30:
				GameData.seen_story["r%d" % q] = true
			main.goto_map({})
			for i in 5:
				await main._wait_real(1.2)
				await main._snap("ano_%d" % i)
		"campanha":      # vitória na fase x (selos do chefe) e o presente do dia y
			GameData.unlocked = int(x)
			for n in range(1, int(x)):
				GameData.stars[str(n)] = 2
			main._switch(main._make_battle.bind(int(x)))
			await main._wait_real(4.0)
			var b0 = main.current
			b0._dev_vencer()
			await main._wait_real(9.0)
			await main._snap("campanha_vitoria")
			GameData.args.erase("qa")
			GameData.daily_i = 3
			GameData.daily_last = ""
			main.goto_map({})
			await main._wait_real(2.0)
			main.current._open_diario()
			await main._wait_real(1.2)
			await main._snap("campanha_dia")
			var s0 := Guilda.tem_mat("selo")
			await _toca("Pegar")
			await main._wait_real(4.5)
			await main._snap("campanha_presente")
			print("selos do dia: ", Guilda.tem_mat("selo") - s0)
		"mapa":
			_todos()
			main.goto_guilda()
			await main._wait_real(1.2)
			Guilda.parte(x, eq)
			var M = load("res://scripts/guilda_mapa.gd")
			if y == "chega":
				M.chega(main, x)
			else:
				M.ida(main, x)
			for i in 6:
				await main._wait_real(0.65)
				await main._snap("mapa_%s_%d" % [x, i])
				if i == 4 and y != "chega":
					Guilda.viagem(x)["ini"] = Guilda.agora() - 30
					Guilda.viagem(x)["fim"] = Guilda.agora() + 20
					await main._wait_real(2.0)
		"papo":
			_todos()
			main.fade.color.a = 0.0
			load("res://scripts/guilda_cena.gd").fogueira(main, x, int(y))
			for i in 9:
				await main._wait_real(0.9)
				await main._snap("papo_%s_%d" % [x, i])
				if i < 4 or i > 5:
					for q in 2:
						await _clica(Vector2(450, 700))
						await main._wait_real(0.2)
				else:
					var b := _acha("Resposta_0")
					if b:
						await _clica(b.get_global_rect().get_center())
		"prepara":
			_todos()
			main.goto_guilda()
			await main._wait_real(1.4)
			main.current._prepara(x)
			await main._wait_real(0.8)
			await main._snap("prepara_" + x)
		"resultado":
			_todos()
			Guilda.parte(x, eq)
			var r := Guilda.vence(x, [true, false, true])
			main.goto_guilda()
			await main._wait_real(1.2)
			main.current._resultado({"missao": x, "est": [true, false, true], "res": r})
			await main._wait_real(0.8)
			await main._snap("resultado")
		"luta", "poder", "ataque":
			_todos()
			Guilda.e()["viagens"][x] = {"equipe": eq, "fim": 0, "casa": Guilda.em_casa(eq), "moch": Array(str(GameData.args.get("moch", "sopa,oleo,amolar")).split(",", false))}
			main.goto_guilda_luta(x)
			await main._wait_real(1.0)
			var b = main.current
			while not b.pronto or b.board.locked:
				await main._wait_real(0.1)
			if str(a[0]) == "luta" and y == "item":
				b.usos = 3
				b.eq[0]["meter"] = 2.0
				b.eq[1]["meter"] = 1.4
				b.eq[2]["meter"] = 0.6
				b.escudo = 30.0
				b._atualiza()
				await main._wait_real(0.5)
				await main._snap("item_a")
				b._usa_item(int(z))
				for q in 6:
					await main._wait_real(0.22)
					await main._snap("item_%d" % q)
				b.hino = 3
				b.calmo = 2
				b.provoca = 1
				b._atualiza()
				await main._wait_real(1.2)
				await main._snap("item_z")
			elif str(a[0]) == "luta":
				for i in int(y if y != "" else "1"):
					await main._snap("luta_%s_%02d" % [x, i])
					b.board.auto_move()
					await main._wait_real(0.9)
					await main._snap("luta_%s_%02db" % [x, i])
					while b.board.busy or b.board.locked:
						await main._wait_real(0.1)
				await main._snap("luta_%s_fim" % x)
			elif str(a[0]) == "poder":
				var k := eq.find(y)
				for i in 3:
					if b.eq[i]["id"] == y:
						k = i
				b.eq[k]["meter"] = float(z)
				b._atualiza()
				if y == "kaia" or y == "pim":
					for c in b.board.soltas().slice(0, 7):
						b.board.prende(c, false)
				await main._wait_real(0.4)
				await main._snap("poder_%s%s_a" % [y, z])
				b._poder(k)
				for q in int(GameData.args.get("nq", "4")):
					await main._wait_real(0.24)
					await main._snap("poder_%s%s_%d" % [y, z, q])
			else:
				var al := int(z if z != "" else "0")
				b.ini[al]["i"] = int(y)
				b.ini[al]["cd"] = 1
				b._mostra_planos()
				await main._wait_real(0.3)
				await main._snap("ataque_%s_%s_a" % [x, y])
				b._age(al)
				for q in 6:
					await main._wait_real(0.24)
					await main._snap("ataque_%s_%s_%d" % [x, y, q])
	main.get_tree().quit()


func _todos() -> void:
	for h in Guilda.ORDEM:
		if not Guilda.tem(h):
			Guilda.entra(h)


# ---------------- o caminho inteiro, com toques de verdade ----------------

func _clica(p: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = d
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await main._wait_real(0.06)


func _acha(txt: String) -> Control:
	var ls: Array = main.get_tree().root.find_children("*", "Button", true, false)
	ls.reverse()
	for b in ls:
		if b.is_visible_in_tree() and not b.disabled and (b.name == txt or b.text.strip_edges().begins_with(txt)):
			return b
	return null


func _toca(txt: String, espera := 12.0) -> bool:
	var t := 0.0
	while t < espera:
		var b := _acha(txt)
		if b:
			await main._wait_real(0.45)
			if is_instance_valid(b):
				await _clica(b.get_global_rect().get_center())
				print("ok toque: ", txt)
				await main._wait_real(0.3)
				return true
		await main._wait_real(0.2)
		t += 0.2
	print("FALHA: nao achei ", txt)
	await _foto("falha_" + txt.validate_filename())
	return false


## Toca num ponto do nó (Control que não é botão).
func _no(nome: String, espera := 12.0) -> bool:
	var t := 0.0
	while t < espera:
		var l: Array = main.get_tree().root.find_children(nome, "Control", true, false).filter(func(c): return c.is_visible_in_tree())
		if not l.is_empty():
			await main._wait_real(0.4)
			if is_instance_valid(l[0]):
				await _clica(l[0].get_global_rect().get_center())
				print("ok toque: ", nome)
				await main._wait_real(0.3)
				return true
		await main._wait_real(0.2)
		t += 0.2
	print("FALHA: nao achei ", nome)
	await _foto("falha_" + nome.validate_filename())
	return false


func _luta_sozinha(pre: String, dev_em := 6) -> void:
	while not (main.current.has_method("_poder")):
		await main._wait_real(0.2)
	var b = main.current
	var n := 0
	var fotos := 0
	while is_instance_valid(b) and not b.ended:
		await main._wait_real(0.25)
		if not is_instance_valid(b) or b.ended:
			break
		var g := _acha("Entendi") if _acha("Entendi") else _acha("Continuar")
		if g:
			if fotos < 14:
				await _foto("%s_guia_%02d" % [pre, fotos])
			fotos += 1
			await _clica(g.get_global_rect().get_center())
			continue
		var foc: Array = main.get_children().map(func(c): return c) if false else main.get_tree().root.find_children("*", "CanvasLayer", true, false).filter(func(c): return c.layer == 33)
		if b.ficha != null:
			await _foto(pre + "_ficha")
			await _clica(Vector2(450, 300))
			await main._wait_real(0.4)
			continue
		if not foc.is_empty():
			if fotos < 14:
				await _foto("%s_foco_%02d" % [pre, fotos])
			fotos += 1
			var f = foc[0]
			if f.d.has("arrasta"):
				b.board.try_swap(b.board.so_troca[0], b.board.so_troca[1])
				await main._wait_real(2.0)
				continue
			var p: Vector2 = f.r.get_center()
			if "Segure" in str(f.d["txt"]):
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = true
				e.position = p
				e.global_position = p
				Input.parse_input_event(e)
				await main._wait_real(0.8)
				var e2 = e.duplicate()
				e2.pressed = false
				Input.parse_input_event(e2)
				await main._wait_real(0.3)
			else:
				await _clica(p)
				await main._wait_real(0.7)
			continue
		if b.board.busy or b.board.locked or not b.pronto:
			continue
		var tocou := false
		for h in b.eq:
			if h["btn"].pronto() and h["meter"] >= 1.95:
				await _clica(h["btn"].get_global_rect().get_center())
				await main._wait_real(1.0)
				tocou = true
				break
		if tocou:
			continue
		n += 1
		if n > dev_em:
			b.toggle_pause()
			await main._wait_real(0.5)
			await _foto(pre + "_pausa")
			await _toca("DEV: vencer")
			break
		b.board.auto_move()
		await main._wait_real(0.8)


func _fluxo() -> void:
	GameData.args.erase("qa")
	GameData.settings.age = "18"
	GameData.unlocked = 26
	GameData.daily_last = Time.get_date_string_from_system()
	for q in 30:
		GameData.seen_story["r%d" % q] = true
	var pasta = GameData.args["shots"]
	GameData.args["pasta"] = pasta
	GameData.args.erase("shots")
	main.goto_map({})
	await main._wait_real(2.6)
	await _foto("fx_00_mapa")
	await _toca("Ver agora")
	await main._wait_real(1.2)
	await _guias("fx_01")
	await _toca("Pular")
	await main._wait_real(0.8)
	await _guias("fx_02")
	await main._wait_real(0.5)
	await _foto("fx_03_foco")
	await _no("Lugar_salao")
	await main._wait_real(0.8)
	await _foto("fx_04_salao")
	await _toca("Faz_Missoes")
	await main._wait_real(0.9)
	await _foto("fx_05_missoes")
	await _toca("Equipe_celeiro")
	await main._wait_real(0.8)
	await _guias("fx_06")
	await _foto("fx_06_preparo")
	await _toca("Partir")
	await main._wait_real(5.4)
	await _guias("fx_07")
	await _foto("fx_07_mapa")
	await _toca("MapaJa")
	await main._wait_real(1.0)
	await _toca("MapaLutar")
	await _luta_sozinha("fx_08", 7)
	await _toca("Pular", 25.0)
	await main._wait_real(1.0)
	await _foto("fx_09_resultado")
	await _toca("Ótimo")
	await main._wait_real(0.8)
	await _guias("fx_10")
	await main._wait_real(0.6)
	await _foto("fx_10_foco")
	await _no("Lugar_cozinha")
	await main._wait_real(0.8)
	await _foto("fx_11_ruina")
	await _toca("Faz_Obra")
	await main._wait_real(0.6)
	await _foto("fx_12_obra")
	await _toca("ComecaObra")
	await main._wait_real(0.8)
	await _guias("fx_13")
	await _foto("fx_13_obra")
	await _toca("VoltaMapa")
	await main._wait_real(0.8)
	await _foto("fx_14_mapa")
	Guilda.e()["obras"]["cozinha"]["resta"] = 1.0
	await main._wait_real(2.0)
	await _foto("fx_15_pronta")
	await _no("Lugar_cozinha")
	await _toca("Faz_Inaugura")
	await main._wait_real(1.0)
	await _foto("fx_16_fita")
	await _no("CortaFita")
	await main._wait_real(1.0)
	await _foto("fx_17_corte")
	await main._wait_real(2.4)
	await _guias("fx_18")
	await main._wait_real(1.0)
	await _foto("fx_19_cozinha")
	await _toca("VoltaMapa")
	await main._wait_real(1.0)
	await _foto("fx_20_foco")
	await _no("Lugar_salao")
	await main._wait_real(0.6)
	await _toca("Faz_Reuniao")
	await main._wait_real(1.6)
	await _foto("fx_21_reuniao")
	await _toca("Q_kaia")
	await main._wait_real(0.5)
	await _foto("fx_22")
	await _toca("Faz_carne")
	await _toca("Q_toras")
	await _toca("Encerra")
	await main._wait_real(0.6)
	await _foto("fx_23_saem")
	print("tarefas: ", Guilda.todos().map(func(x): return [x, Guilda.h(x)["tar"], Guilda.lugar_de(x)]))
	await main._wait_real(1.2)
	await _toca("VoltaMapa")
	await main._wait_real(0.8)
	await _foto("fx_24_mapa")
	# adiante: visita, portão, aprimoramento e conversa
	GameData.unlocked = 41
	Guilda.feita("celeiro")["v"] = 3
	Guilda.descansa_ja()
	Guilda.h("kaia")["xp"] = 160
	main.goto_guilda()
	await main._wait_real(1.8)
	await _foto("fx_25_porta")
	await _toca("Porta")
	await _toca("Pular")
	await main._wait_real(0.9)
	await _guias("fx_26")
	await main._wait_real(0.8)
	await _foto("fx_27_papo")
	await _no("Lugar_mirante")
	await _toca("Faz_Conversar")
	await _toca("Pular")
	await main._wait_real(0.6)
	await _foto("fx_28_escolha")
	await _toca("Resposta_1")
	await _toca("Pular")
	await main._wait_real(0.8)
	await _guias("fx_29")
	await _toca("VoltaMapa")
	await main._wait_real(0.8)
	await _toca("Bt_herois")
	await main._wait_real(0.6)
	await _toca("Detalhes_kaia")
	await main._wait_real(0.8)
	await _guias("fx_30")
	await main._wait_real(1.0)
	await _foto("fx_31_escolha")
	await _toca("Caminho1")
	await main._wait_real(1.6)
	await _foto("fx_32_outro")
	await _toca("Confirma")
	await main._wait_real(1.9)
	await _foto("fx_33_mudou")
	await _clica(Vector2(450, 500))
	await main._wait_real(1.0)
	await _foto("fx_34_depois")
	await _toca("Aba_caderno")
	await main._wait_real(0.5)
	await _foto("fx_35_caderno")
	await _toca("FechaHeroi")
	await _toca("FechaFolha")
	Guilda.e()["salas"]["aloj"] = 1
	Guilda.e()["salas"]["portao"] = 1
	Guilda.e()["obras"]["portao"] = {"tot": 60, "resta": 0.0, "t": Guilda.agora()}
	Guilda.e()["mat"] = {"carne": 9, "erva": 9, "minerio": 9, "la": 9, "seda": 9, "prego": 9}
	main.goto_guilda()
	await main._wait_real(1.6)
	await _foto("fx_36_mapa")
	await _no("Lugar_portao")
	await _toca("Faz_Inaugura")
	await main._wait_real(1.0)
	await _no("CortaFita")
	await main._wait_real(3.4)
	await _guias("fx_37")
	await main._wait_real(1.0)
	await _toca("Faz_Mercador")
	await main._wait_real(0.6)
	await _toca("vcarne_max")
	await main._wait_real(0.4)
	await _foto("fx_38_mercador")
	var c0 := Guilda.tem_mat("carne")
	await _toca("Vende_carne")
	print("vendeu ", c0 - Guilda.tem_mat("carne"))
	await _toca("FechaFolha")
	await _toca("Faz_Visita")
	await main._wait_real(0.6)
	await _foto("fx_39_visita")
	await _toca("Atende_1")
	await main._wait_real(0.5)
	await _guias("fx_40")
	await main._wait_real(0.5)
	await _foto("fx_41")
	GameData.load_game()
	print("recarregou: ", Guilda.todos(), Guilda.e()["salas"], Guilda.h("kaia")["tal"])


func _guias(pre: String) -> void:
	for i in 6:
		var b := _acha("Continuar")
		if b == null:
			b = _acha("Entendi")
		if b == null:
			return
		await _foto("%s_%d" % [pre, i])
		await _toca("Continuar" if b.text.strip_edges().begins_with("Continuar") else "Entendi")
		await main._wait_real(0.5)


func _foto(n: String) -> void:
	GameData.args["shots"] = GameData.args["pasta"]
	await main._snap(n)
	GameData.args.erase("shots")
