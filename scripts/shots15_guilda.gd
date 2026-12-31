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
		"sede":
			_todos()
			Guilda.e()["mat"] = {"carne": 6, "erva": 4, "minerio": 7, "obra": 9}
			Guilda.e()["itens"] = {"sopa": 2, "antidoto": 1, "broquel": 1}
			Guilda.h("toras")["cansa"] = Guilda.agora() + 1100
			Guilda.h("toras")["dorme"] = true
			Guilda.h("mirela")["tar"] = "treina"
			Guilda.h("dorn")["cansa"] = Guilda.agora() + 1900
			Guilda.h("kaia")["papo"] = 2 if x == "herois" else 0
			Guilda.e()["selo"] = 130
			if y != "":
				Guilda.e()["salas"] = {"mesa": int(y), "aloj": int(y), "cozinha": int(y), "patio": int(y)}
			Guilda.h("kaia")["xp"] = 190
			Guilda.e()["lacos"] = {"kaia+toras": 2, "kaia+mirela": 1}
			Guilda.feita("ninho")["v"] = 2
			Guilda.feita("ninho")["est"] = [true, false, true]
			if z != "":
				Guilda.parte("ninho", eq)
				if z == "chegou":
					Guilda.apressa("ninho")
			main.goto_guilda()
			await main._wait_real(1.4)
			main.current._troca(x)
			await main._wait_real(1.0)
			await main._snap("sede_%s_%s" % [x, y])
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
		"ordem":
			_todos()
			main.goto_guilda()
			await main._wait_real(1.4)
			main.current._ordem(x)
			await main._wait_real(0.8)
			await main._snap("ordem_" + x)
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
				for q in int(GameData.args.get("nq", "6")):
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


func _fluxo() -> void:
	GameData.args.erase("qa")
	GameData.settings.age = "18"
	var pasta = GameData.args["shots"]
	main.goto_map({})
	await main._wait_real(2.0)
	await main._snap("fx_00_mapa")
	GameData.args.erase("shots")
	await _toca("Guilda")
	await _toca("Pular")
	await main._wait_real(0.8)
	GameData.args["pasta"] = pasta
	await _foto("fx_01_abriu")
	await _toca("Continuar")
	await _toca("Entendi")
	await main._wait_real(0.8)
	await _foto("fx_02_foco")
	await _toca("Equipe_ninho")
	await _toca("Partir")
	await main._wait_real(2.2)
	await _foto("fx_03_partiu")
	await _toca("Entendi")
	await main._wait_real(1.0)
	await _foto("fx_03b_mapa")
	await _toca("MapaVoltar")
	await main._wait_real(0.6)
	await _foto("fx_03c_volta")
	await _toca("Mapa_ninho")
	await _toca("MapaJa")
	await main._wait_real(1.5)
	await _foto("fx_03d_chegou")
	await _toca("MapaLutar")
	await _toca("Entendi", 20.0)
	await main._wait_real(0.8)
	await _foto("fx_04_aula")
	var b = main.current
	b.board.try_swap(b.board.so_troca[0], b.board.so_troca[1])
	await main._wait_real(3.5)
	await _foto("fx_05_pecas")
	await _toca("Continuar")
	await _toca("Entendi")
	await main._wait_real(1.0)
	await _foto("fx_06")
	for i in 9:
		if not is_instance_valid(b) or b.ended:
			break
		for q in 60:
			var g := _acha("Entendi")
			if g:
				await _foto("fx_guia_%02d" % i)
				await _toca("Entendi")
			for sl in b.slots:
				if is_instance_valid(b) and sl.pode and not sl.usado and sl.item != "" and not b.board.busy and not b.ended:
					await main._wait_real(0.4)
					await _foto("fx_mochila_%02d" % i)
					await _clica(sl.get_global_rect().get_center())
					await main._wait_real(1.6)
			for h in b.eq:
				if is_instance_valid(b) and h["btn"].pronto() and not b.board.busy:
					await main._wait_real(0.3)
					var foc: bool = main.get_tree().root.find_children("*", "CanvasLayer", true, false).any(func(c): return c.layer == 33)
					if foc:
						await _foto("fx_poder_%s" % h["id"])
					await _clica(h["btn"].get_global_rect().get_center())
					await main._wait_real(1.0)
			if not is_instance_valid(b) or b.ended or not b.board.locked and not b.board.busy:
				break
			await main._wait_real(0.2)
		if not is_instance_valid(b) or b.ended:
			break
		b.board.auto_move()
		await main._wait_real(1.2)
	print("fim da luta: ", is_instance_valid(b))
	if is_instance_valid(b) and not b.ended:
		b.toggle_pause()
		await main._wait_real(0.5)
		await _foto("fx_07_pausa")
		await _toca("DEV: vencer")
	await _toca("Pular", 25.0)
	await main._wait_real(1.0)
	await _foto("fx_08_resultado")
	await _toca("Ótimo")
	await main._wait_real(0.6)
	await _foto("fx_09_porta")
	await _toca("Porta")
	await _toca("Pular")
	await main._wait_real(0.8)
	await _foto("fx_10_teo")
	await _toca("Entendi")
	print("herois: ", Guilda.todos(), " selos ", Guilda.tem_mat("selo"))
	await main._wait_real(1.0)
	await _foto("fx_11_ordem")
	await _guias("fx_11g")
	await main._wait_real(0.8)
	await _foto("fx_12_foco_casa")
	await _toca("Aba_casa")
	await main._wait_real(0.8)
	await _foto("fx_13_casa")
	await _toca("Mudar_kaia")
	await main._wait_real(0.6)
	await _foto("fx_14_tarefas")
	await _toca("Faz_erva")
	await main._wait_real(0.5)
	print("teo faz: ", Guilda.h("teo")["tar"], "  cansados: ", Guilda.cansados(), " kaia ", Guilda.descansa_em("kaia"))
	await _toca("VideoDescanso")
	await main._wait_real(1.0)
	await _foto("fx_15_anuncio")
	for q in 60:      # tela de teste do anúncio (e a pergunta de idade, uma vez)
		var b2 := _acha("16") if _acha("16") else _acha("Sim")
		if b2:
			await _clica(b2.get_global_rect().get_center())
		var x := _acha("Fechar") if _acha("Fechar") else _acha("Receber")
		if x:
			await _clica(x.get_global_rect().get_center())
		if Guilda.anuncios_restam() < 5:
			break
		await main._wait_real(0.4)
	await main._wait_real(0.6)
	await _foto("fx_16_descansou")
	print("anuncios restam ", Guilda.anuncios_restam(), " kaia ", Guilda.descansa_em("kaia"))
	await _toca("Aba_pedidos")
	await main._wait_real(0.8)
	await _foto("fx_17_pedidos")
	await _toca("Atende_1")
	await _guias("fx_17g")
	await _toca("Aba_sede")
	print("obra ", Guilda.tem_mat("obra"), " minerio ", Guilda.tem_mat("minerio"), " selo ", Guilda.tem_mat("selo"))
	await _toca("Sobe_mesa")
	await main._wait_real(0.8)
	await _foto("fx_18_mesa")
	await _toca("Conversar")
	await _toca("Pular")
	await main._wait_real(0.6)
	await _foto("fx_19_escolha")
	await _toca("Resposta_1")
	await _toca("Pular")
	await main._wait_real(0.8)
	await _foto("fx_20_caderno")
	await _guias("fx_20g")
	await _toca("Aba_herois")
	await main._wait_real(0.6)
	await _foto("fx_21_herois")
	await _toca("Aba_missoes")
	await main._wait_real(0.6)
	await _foto("fx_22_missoes")
	GameData.load_game()
	print("depois de recarregar: ", Guilda.todos(), " mesa ", Guilda.sala("mesa"), " papos ", Guilda.todos().map(func(x): return Guilda.h(x)["papo"]))
	await _toca("DEV")
	await main._wait_real(0.5)
	await _foto("fx_23_dev")
	await _toca("Passar 1 hora")
	await main._wait_real(2.0)
	await _foto("fx_24_resumo")
	await _toca("Muito bem")
	await main._wait_real(1.0)
	await _foto("fx_25")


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
