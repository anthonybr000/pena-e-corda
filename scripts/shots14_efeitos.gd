extends RefCounted
## Capturas dos efeitos da 0.14. Cada cena vira uma folha de contato (vários quadros numa imagem só).
##   --shots=/pasta --fixed-fps 30 --v14=efeitos:reac:fogo:mira[:cargas]   só a reação
##   --v14=efeitos:arco:fogo:mira      o poder inteiro (preparação, tiro e reação)
##   --v14=efeitos:cargas              cargas dos três elementos no inimigo
##   --v14=efeitos:cena100:entrada|metade|bram|desperta|queda
##   --v14=efeitos:brilho:quadrado|mordida|mordida2|escudo|b_perf|b_cha|b_capa|b_isca
##   --v14=efeitos:tab:3|4|L|5|linha|bomba|cruz|mega|cor|cascata
##   --v14=efeitos:desp | bau[:n] | parado[:fase]   (parado: para medir com --perf)

var main
var b
var quadros: Array[Image] = []


func run(m, a: Array) -> void:
	main = m
	var cena := str(a[0]) if a.size() > 0 else "cargas"
	main._state_010(100)
	GameData.stars["100"] = 3
	GameData.awake = {"despertar": 1}
	GameData.tree = {"fogo": 3, "gelo": 3, "raio": 3}
	GameData.pet = 5
	GameData.settings.touch_qte = 2
	for k in ["tut_desp", "tut_vento", "tut_lobo", "tut_pedra", "tut_escuro", "tut_quad", "tut_quad_lobo", "tut_bolsa", "tut_tipo", "tut_reac"]:
		GameData.seen_story[k] = true
	match cena:
		"reac": await _reac(str(a[1]), str(a[2]), int(a[3]) if a.size() > 3 else 5)
		"arco": await _arco(str(a[1]), str(a[2]), int(a[3]) if a.size() > 3 else 5)
		"cargas": await _cargas()
		"cena100": await _cena100(str(a[1]) if a.size() > 1 else "tudo")
		"desp": await _desp()
		"bau": await _bau(int(a[1]) if a.size() > 1 else 10, int(a[2]) if a.size() > 2 else 3)
		"brilho": await _brilho(str(a[1]))
		"tab": await _tab(str(a[1]))
		"parado": await _parado(int(a[1]) if a.size() > 1 else 96)


func _luta(n: int, poder := "mira") -> void:
	GameData.power = poder
	main.goto_battle(n)
	RenderingServer.render_loop_enabled = false
	while not is_instance_valid(main.current) or main.current.get("intro_done") != true:
		await main.get_tree().process_frame
	b = main.current
	b._demo = true
	RenderingServer.render_loop_enabled = true
	b.board.idle_t = -1000.0


## Passa o tempo sem desenhar (sem placa de vídeo, desenhar é o que demora). Precisa de --fixed-fps e só vale
## porque o jogo não tem partículas de GPU.
func _espera(seg: float) -> void:
	RenderingServer.render_loop_enabled = false
	await main._wait_real(seg)
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw


## Guarda um quadro a cada `passo` quadros do jogo e monta a folha.
func _filma(nome: String, n: int, passo: int, rec := Rect2(0, 0, 1, 0.52), col := 0, larg := 270) -> void:
	quadros.clear()
	for i in n:
		await RenderingServer.frame_post_draw
		quadros.append(main.get_viewport().get_texture().get_image())
		for k in passo:
			await main.get_tree().process_frame
	_monta(nome, rec, col if col > 0 else n, larg)


## Um quadro inteiro, no tamanho da janela.
func _um(nome: String) -> void:
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png(str(GameData.args.shots).path_join(nome + ".png"))


func _monta(nome: String, rec: Rect2, col: int, larg: int) -> void:
	var tam := Vector2(quadros[0].get_size())
	var r := Rect2i(Rect2(rec.position * tam, rec.size * tam))
	var alt := int(larg * r.size.y / float(r.size.x))
	var lin := ceili(quadros.size() / float(col))
	var folha := Image.create(col * (larg + 4), lin * (alt + 4), false, Image.FORMAT_RGB8)
	for i in quadros.size():
		var q := quadros[i].get_region(r)
		q.convert(Image.FORMAT_RGB8)
		q.resize(larg, alt, Image.INTERPOLATE_BILINEAR)
		folha.blit_rect(q, Rect2i(0, 0, larg, alt), Vector2i((i % col) * (larg + 4), (i / col) * (alt + 4)))
	folha.save_png(str(GameData.args.shots).path_join(nome + ".png"))


func _poe(el: String, c: int) -> void:
	b.burn = c if el in ["fogo", "todos"] else 0
	b.frost = mini(c, 5) if el in ["gelo", "todos"] else 0
	b.raios = c if el in ["raio", "todos"] else 0
	b._update_ui()


func _reac(el: String, poder: String, c: int) -> void:
	await _luta(96, poder)
	b.enemy.hp_cur = b.enemy.hp
	_poe(el, c)
	if poder == "corda":
		b.poderes.aperto = 1.0
		b._corda_t = 2
	await _espera(0.9)
	b.meter = 0.0
	_cronometra(poder)
	await _filma("reac_%s_%s" % [el, poder], 16, 3, Rect2(0, 0.04, 1, 0.42 if poder != "solar" or el != "raio" else 0.9), 8)


func _cronometra(poder: String) -> void:
	var t0: float = b.game_time
	await b._reage(poder)
	print("PERF reacao ", poder, " durou ", snappedf(b.game_time - t0, 0.01), " s")


func _arco(el: String, poder: String, c: int) -> void:
	await _luta(96, poder)
	b.enemy.hp_cur = b.enemy.hp
	_poe(el, c)
	await _espera(0.6)
	b.meter = 1.0
	b._on_skill()
	await _filma("arco_%s_%s" % [el, poder], 24, 4, Rect2(0, 0.04, 1, 0.42), 8)


func _cargas() -> void:
	await _luta(96)
	for k in 3:
		_poe("todos", [2, 4, 5][k])
		await _espera(0.7)
		quadros.append(main.get_viewport().get_texture().get_image())
	_monta("cargas", Rect2(0, 0.04, 1, 0.42), 3, 520)


func _cena100(q: String) -> void:
	GameData.power = "solar"
	if q == "entrada":
		main.goto_battle(100)
		while not is_instance_valid(main.current) or main.current.get("cena100") == null:
			await main.get_tree().process_frame
		b = main.current
		b._demo = true
		b.cena100.entrada()
		await _filma("c100_entrada", 16, 7, Rect2(0, 0, 1, 1), 8, 230)
		return
	await _luta(100, "solar")
	await _espera(0.3)
	b.cena100.entrada()
	await _espera(3.0)
	b.board.locked = true
	await _um("c100_noite")
	match q:
		"metade":
			b.cena100.metade()
			await _filma("c100_metade", 4, 12, Rect2(0, 0, 1, 1), 8, 230)
			var todos := quadros.duplicate()
			for f in [2, 1, 0]:
				b.cena100.contagem(f)
				await _filma("x", 4, 10, Rect2(0, 0, 1, 1), 8, 230)
				todos.append_array(quadros)
				await _um("c100_conta%d" % f)
				await _espera(0.8)
			quadros = todos
			_monta("c100_metade", Rect2(0, 0, 1, 1), 8, 230)
		"bram", "desperta":
			b.cena100.metade()
			for f in [2, 1, 0]:
				b.cena100.contagem(f)
				await _espera(0.9)
			GameData.autotest = q == "desperta"      # sem as falas
			GameData.seen_story["y100"] = true
			b._golpe = 0
			b._cena_bram()
			if q == "bram":
				await _espera(1.2)
				await _filma("c100_bram", 24, 4, Rect2(0, 0, 1, 1), 8, 230)
				return
			while not b._despertar:
				await main.get_tree().process_frame
			await _filma("c100_desperta", 24, 5, Rect2(0, 0, 1, 1), 8, 230)
		"queda":
			GameData.seen_story["cine_fim100"] = true
			b.cena100.metade()
			b.cena100.contagem(0)
			b._despertar = true
			b._golpe = -2
			b.hero.modulate = Color(1.25, 1.12, 0.72)
			b.cena100.despertar(b._hero_pos())
			await _espera(3.0)
			b._sombra_desfaz()
			await _filma("c100_queda", 24, 6, Rect2(0, 0, 1, 1), 8, 230)
		"tiro":
			b._despertar = true
			b._golpe = -2
			b.cena100.despertar(b._hero_pos())
			await _espera(3.0)
			b.board.locked = false
			b.board.auto_move()
			await _filma("c100_tiro", 16, 3, Rect2(0, 0, 1, 1), 8, 230)


func _brilho(q: String) -> void:
	await _luta(96)
	b.enemy.hp_cur = b.enemy.hp
	await _espera(0.3)
	var rec := Rect2(0, 0.04, 1, 0.42)
	match q:
		"mordida": b._morde(1.0)
		"mordida2": b._morde(0.4)
		"escudo": b.brilhos.escudo_lobo(b._hero_pos())
		"b_perf":
			rec = Rect2(0, 0.38, 1, 0.42)
			b.board.grid[3][3].set_special(1)
			b.brilhos.item(q, b.board.wpos(Vector2i(3, 3)))
		"b_isca": b.brilhos.item(q, b._enemy_hit_pos())
		_: b.brilhos.item(q, b._hero_pos())
	await _filma("brilho_" + q, 16, 3, rec, 8)


## Monta o desenho no tabuleiro (fundo sem nenhum conjunto pronto) e faz a troca que o completa.
func _tab(q: String) -> void:
	await _luta(96)
	b.enemy.hp_cur = b.enemy.hp
	var bd = b.board
	for x in bd.W:
		for y in bd.H:
			var p = bd.grid[x][y]
			p.set_ice(0)
			p.set_special(0)
			p.set_kind([1, 2, 3, 4][(x + 2 * y) % 4])
	var pos: Array = {
		"3": [[2, 3], [3, 3], [4, 4]], "4": [[1, 3], [2, 3], [4, 3], [3, 4]], "5": [[1, 3], [2, 3], [4, 3], [5, 3], [3, 4]],
		"L": [[3, 1], [3, 2], [4, 3], [5, 3], [3, 4]], "Q": [[3, 3], [4, 3], [3, 4], [5, 4]],
	}.get(q, [[2, 3], [3, 3], [4, 4]])
	var troca: Array = {"3": [4, 4, 4, 3], "Q": [5, 4, 4, 4]}.get(q, [3, 4, 3, 3] if q in ["4", "5", "L"] else [4, 4, 4, 3])
	for c in pos:
		bd.grid[c[0]][c[1]].set_kind(0)
	match q:
		"linha": bd.grid[2][3].set_special(1)
		"bomba": bd.grid[3][3].set_special(3)
		"cruz", "mega", "cruz3":
			bd.grid[4][4].set_special(3 if q != "cruz" else 2)
			bd.grid[4][3].set_special(3 if q == "mega" else 1)
		"cor":
			bd.grid[4][4].set_kind(bd.COR)
	await _espera(0.3)
	bd.locked = false
	if q == "cascata":
		for c in [3, 4, 5, 6]:
			bd.combo = c
			bd.busy = true
			bd.cascade.emit(c)
			bd.juice.emit("cascade", c, bd.wpos(Vector2i(3, 3)), Vector2.ZERO)
			await _filma("tab_cascata%d" % c, 8, 2, Rect2(0, 0.04, 1, 0.84), 8, 270)
		return
	bd.try_swap(Vector2i(troca[0], troca[1]), Vector2i(troca[2], troca[3]))
	await _filma("tab_" + q, 16, 2, Rect2(0, 0.36, 1, 0.52), 8, 270)


## Abertura com n tipos de item (vários baús somados) e a raridade dada.
func _bau(n: int, raro: int) -> void:
	main.goto_map({})
	await main._wait_real(1.6)
	var got := {"_tier": raro, "coins": 2480}
	for k in ["palha", "pelagem", "penas", "couro", "ferro", "presa", "corda_ref", "manta", "b_perf", "b_cha", "b_capa"]:
		if got.size() < n + 1:
			got[k] = 3 + got.size() * 4
	var r = load("res://scripts/reward_show.gd").open(main.current, got, true, main.tr("%d baús de uma vez") % 12, "7 Madeira, 3 Ferro, 1 Ouro, 1 Lendário")
	while r.state != "wait":
		await main.get_tree().process_frame
	await _espera(0.4)
	quadros.clear()
	await RenderingServer.frame_post_draw
	quadros.append(main.get_viewport().get_texture().get_image())
	r._tap()
	while r.state != "summary":
		await _espera(0.55)
		if quadros.size() < 15:
			quadros.append(main.get_viewport().get_texture().get_image())
		r._tap()
	await _espera(1.2)
	quadros.append(main.get_viewport().get_texture().get_image())
	_monta("bau_%d_%d" % [n, raro], Rect2(0, 0, 1, 1), 8, 230)
	await _um("bau_resumo_%d" % n)


func _desp() -> void:
	await _luta(96)
	b.desp = 1.0
	b._update_ui()
	await _espera(0.6)
	b._on_despertar()
	await _filma("desp", 16, 5, Rect2(0, 0.04, 1, 0.5), 8, 270)
	await _espera(1.0)
	await _um("desp_fica")


func _parado(n: int) -> void:
	await _luta(n)
	_poe("todos", 5)
	await main._wait_real(8.0)
