extends RefCounted
## Capturas da 0.15: --shots=/pasta --v15=<cena>[:args]
##   luta:N[:segundos]  | golpe:N[:maca|espada] | oracao:N | duo:N | ataque:N | meio:N (chefe na metade)
##   cine:id | mapa:N | janela:N | igreja[:aba] | bairro | alcor | historia:chave | tut:N

const Cinema = preload("res://scripts/cinema.gd")
var main


func _pronto(n: int) -> void:
	load("res://scripts/dev_panel.gd").estado(n)
	GameData.autotest = false
	GameData.args["qa"] = "1"
	for k in ["tut_cav", "tut_cav_peca", "tut_cav_golpe", "tut_cav_oracao", "tut_duo", "tut_duo0", "tut_lanterna", "tut_esporo", "tut_escuro", "tut_pedra", "tut_lobo", "tut_vento", "tut_desp", "tut_quad", "tut_quad_lobo", "tut_bolsa", "tut_tipo", "tut_reac", "qte_def", "qte_sk", "tut_igreja", "tut_postura"]:
		GameData.seen_story[k] = true
	for k in GameData.STORY:
		GameData.seen_story[k] = true
	GameData.settings.touch_qte = 2


func run(mm, a: Array) -> void:
	main = mm
	var cena := str(a[0])
	var x := str(a[1]) if a.size() > 1 else ""
	var n := int(x) if x.is_valid_int() else 140
	var y := str(a[2]) if a.size() > 2 else ""
	match cena:
		"cine":
			var c = Cinema.new()
			c.id = x
			main.add_child(c)
			main.fade.color.a = 0.0
			for p in (Cinema.CENAS[x] as Array).size():
				if p > 0:
					c._abre(p)
				for q in 3:
					await main._wait_real(1.9)
					await main._snap("cine_%s_%d_%d" % [x, p, q])
		"mapa", "janela":
			_pronto(n)
			main.goto_map({})
			await main._wait_real(2.0)
			if cena == "janela":
				main.current._open_stage(n)
				await main._wait_real(1.0)
			await main._snap("%s_%d" % [cena, n])
		"igreja", "bairro", "alcor":
			_pronto(140)
			GameData.mats["joia"] = 30
			GameData.skins["cavalo_natal"] = 1
			GameData.skin_cavalo = "natal"
			if cena == "igreja":
				main.goto_igreja()
			elif cena == "bairro":
				main.goto_village("obras")
			else:
				main.goto_city("treino")
			await main._wait_real(1.5)
			if x != "":
				main.current._set_tab(x)
				await main._wait_real(0.8)
			await main._snap(cena + "_" + x)
		"diario":
			# diario:N:dia[:pego]
			_pronto(n)
			GameData.args["dev"] = "1"
			GameData.daily_i = int(y)
			GameData.daily_last = ""
			main.goto_map({})
			await main._wait_real(1.6)
			main.current._open_diario()
			await main._wait_real(1.0)
			await main._snap("diario_%d_%s" % [n, y])
			if a.size() > 3:
				main.current._ganhou_cavalo()
				await main._wait_real(1.4)
				await main._snap("diario_%d_%s_ganhou" % [n, y])
		"historia":
			_pronto(140)
			main.goto_map({})
			await main._wait_real(1.4)
			main.show_story(x)
			for i in GameData.STORY[x].size():
				await main._wait_real(1.4)
				await main._snap("hist_%s_%d" % [x, i])
				var d = main.get_children().filter(func(q): return q is CanvasLayer and q.layer == 90)[0].get_child(0)
				d.shown_chars = 9999.0
				await main._wait_real(0.2)
				d._advance()
		"tut":
			_pronto(n)
			GameData.args["tut"] = "1"
			for k in GameData.seen_story.keys():
				if str(k).begins_with("tut_cav") or str(k).begins_with("tut_duo") or str(k) in ["tut_lanterna", "tut_esporo"]:
					GameData.seen_story.erase(k)
			if y != "":
				for k in ["tut_cav", "tut_cav_peca", "tut_duo0", "tut_lanterna", "tut_esporo"] + (["tut_duo"] if y == "poder" else []):
					GameData.seen_story[k] = true
			main.goto_battle(n)
			if y == "poder":
				await main._wait_real(4.5)
				main.current.cav.enche(1.0)
				main.current.cav.ensina_poder()
			for i in 8:
				await main._wait_real(1.6)
				await main._snap("tut_%d_%d" % [n, i])
				for g in main.get_children() + main.current.get_children():
					if g.get_script() == preload("res://scripts/guide.gd"):
						for q in g.find_children("*", "Button", true, false):
							q.pressed.emit()
					elif g.has_method("_next"):
						g._next()
					elif g.has_signal("closed") and g.has_method("_close"):
						g._close()
		_:
			_pronto(n)
			if GameData.CAV_ARMAS.has(y):
				GameData.cav_arma = y
			main.goto_battle(n)
			if cena == "entrada":
				for i in 14:
					await main._wait_real(0.28)
					await main._snap("entra_%d_%02d" % [n, i])
				return
			await main._wait_real(4.4)
			var b = main.current
			match cena:
				"luta":
					await main._snap("luta_%d" % n)
				"golpe", "oracao":
					b.cav.meter = 1.0 if cena == "golpe" else 2.0
					b.meter = 0.6
					b.lobo_meter = 0.4
					b._update_ui()
					await main._snap("%s_%d_a" % [cena, n])
					b.cav.toque()
					for i in 12:
						await main._wait_real(0.13)
						await main._snap("%s_%d_%02d" % [cena, n, i])
				"desp":
					# desp:N:fogo,gelo,raio:poder  (cargas: fogo5 = 5 cargas)
					b.desp_t = 3
					GameData.power = str(a[3]) if a.size() > 3 else "solar"
					b.enemy.hp = 99999.0
					b.enemy.hp_cur = 99999.0
					for parte in y.split(","):
						if parte.begins_with("fogo"):
							b.burn = int(parte.substr(4)) if parte.length() > 4 else 4
						elif parte.begins_with("gelo"):
							b.frost = int(parte.substr(4)) if parte.length() > 4 else 3
						elif parte.begins_with("raio"):
							b.raios = int(parte.substr(4)) if parte.length() > 4 else 4
					b.meter = 1.0
					b._update_ui()
					await main._wait_real(0.8)
					b._on_skill()
					var tot := int(a[4]) if a.size() > 4 else 26
					for i in tot:
						await main._wait_real(0.11)
						await main._snap("desp_%s_%s_%02d" % [y.replace(",", "-"), GameData.power, i])
				"ataque", "meio":
					if cena == "meio":
						b._damage_enemy(float(b.enemy.hp) * 0.52, false)
						await main._wait_real(0.6)
					b.countdown = 1
					b._enemy_attack()
					for i in 14:
						await main._wait_real(0.14)
						await main._snap("%s_%d_%02d" % [cena, n, i])
				"duo":
					await main._snap("duo_%d_a" % n)
					b.duo.escolhe(1)
					await main._wait_real(0.5)
					await main._snap("duo_%d_b" % n)
					b._damage_enemy(99999.0, true)
					await main._wait_real(1.6)
					await main._snap("duo_%d_c" % n)
