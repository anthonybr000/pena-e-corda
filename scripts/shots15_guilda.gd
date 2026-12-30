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
			Guilda.e()["mat"] = {"carne": 6, "erva": 4, "minerio": 7}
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
			Guilda.e()["viagens"][x] = {"equipe": eq, "fim": 0, "casa": Guilda.em_casa(eq), "prov": Guilda.provisao(Guilda.em_casa(eq))}
			main.goto_guilda_luta(x)
			await main._wait_real(1.0)
			var b = main.current
			while not b.pronto or b.board.locked:
				await main._wait_real(0.1)
			if str(a[0]) == "luta":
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
				for q in 6:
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
	await main._wait_real(1.6)
	await _foto("fx_03_partiu")
	await _toca("Entendi")
	await _toca("DEV: chegar")
	await main._wait_real(0.5)
	await _toca("Lutar_ninho")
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
	for i in 16:
		if b.ended:
			break
		for q in 60:
			var g := _acha("Entendi")
			if g:
				await _foto("fx_guia_%02d" % i)
				await _toca("Entendi")
			for h in b.eq:
				if is_instance_valid(b) and h["btn"].pronto() and not b.board.busy:
					await main._wait_real(0.3)
					var foc: bool = main.get_tree().root.find_children("*", "CanvasLayer", true, false).any(func(c): return c.layer == 33)
					if foc:
						await _foto("fx_poder_%s" % h["id"])
					await _clica(h["btn"].get_global_rect().get_center())
					await main._wait_real(1.0)
			if b.ended or not b.board.locked and not b.board.busy:
				break
			await main._wait_real(0.2)
		if b.ended:
			break
		b.board.auto_move()
		await main._wait_real(1.2)
	print("fim da luta: ended=", b.ended, " hp=", b.hp)
	if not b.ended:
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
	await _toca("Aba_sede")
	await _toca("Sobe_mesa")
	await main._wait_real(0.8)
	await _foto("fx_11_mesa")
	await _toca("Aba_missoes")
	await main._wait_real(0.5)
	await _foto("fx_12")
	GameData.load_game()
	print("depois de recarregar: ", Guilda.todos(), " mesa ", Guilda.sala("mesa"))
	await _toca("DEV")
	await main._wait_real(0.5)
	await _foto("fx_13_dev")


func _foto(n: String) -> void:
	GameData.args["shots"] = GameData.args["pasta"]
	await main._snap(n)
	GameData.args.erase("shots")
