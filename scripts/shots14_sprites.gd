extends RefCounted
## Capturas dos bonecos e das conversas (0.14).
## --v14=sprites:poses:mastim,cervo      cada boneco parado, ameaçando, golpeando, com dor, triste e fugindo
## --v14=sprites:falas:w50               todas as falas de um trecho da história, uma captura por fala
## --v14=sprites:rede:N                  o golpe da rede do Armadilheiro na fase N

const Actor = preload("res://scripts/actor.gd")


func run(main, args: Array) -> void:
	match str(args[0]) if args.size() > 0 else "":
		"poses":
			await _poses(main, str(args[1]).split(","), str(args[2]).split(",") if args.size() > 2 else PackedStringArray())
		"falas":
			for k in str(args[1]).split(","):
				await _falas(main, k)
		"medalhas":
			await _medalhas(main, str(args[1]).split(",") if args.size() > 1 and str(args[1]) != "" else PackedStringArray(Actor.ARQ.keys()))
		"luta":
			# --v14=sprites:luta:96,97: a cena da luta parada
			for n in str(args[1]).split(","):
				main._state_010(int(n))
				main.goto_battle(int(n))
				await main._wait_real(4.2)
				await main._snap("l_%s" % n)
		"rede":
			await _rede(main, int(args[1]) if args.size() > 1 else 26)


func _palco(main, cor := Color("7fae72")) -> Node2D:
	var n := Node2D.new()
	main.current = n
	main.add_child(n)
	main.fade.color.a = 0.0
	var f := ColorRect.new()
	f.color = cor
	f.size = Vector2(900, 2600)
	n.add_child(f)
	return n


func _poses(main, looks: PackedStringArray, fases: PackedStringArray) -> void:
	var palco := _palco(main)
	var atores := []
	var col := 2 if looks.size() <= 6 else 3
	var esc := 1.75 if col == 2 else 1.15
	for i in looks.size():
		var a = Actor.new()
		a.look = looks[i]
		a.position = Vector2(900.0 / col * (i % col + 0.5) + 10.0, (560.0 if col == 2 else 370.0) * (i / col + 1) - 20.0)
		a.scale = Vector2(esc, esc)
		a.attack_reach = 40.0
		palco.add_child(a)
		atores.append(a)
	var quer := func(f: String) -> bool: return fases.is_empty() or f in fases
	await main._wait_real(0.7)
	if quer.call("parado"):
		await main._snap("p0_parado")
	if quer.call("ameaca"):
		for a in atores:
			a.anticipate(true)
		await main._wait_real(0.5)
		await main._snap("p1_ameaca")
		for a in atores:
			a.anticipate(false)
	if quer.call("golpe"):
		for a in atores:
			a.play_attack()
		for k in 4:
			await main._wait_real(0.16)
			await main._snap("p2_golpe%d" % k)
		await main._wait_real(1.4)
	if quer.call("dor"):
		for a in atores:
			a.hurt(1.0)
		await main._wait_real(0.05)
		await main._snap("p3_dor")
		await main._wait_real(1.0)
	if quer.call("triste"):
		for a in atores:
			a.mood = -1.0
		await main._wait_real(0.4)
		await main._snap("p4_triste")
		for a in atores:
			a.mood = 0.0
	if quer.call("fuga"):
		for a in atores:
			a.defeat(false)
		await main._wait_real(0.22)
		await main._snap("p5_fuga")


func _falas(main, chave: String) -> void:
	GameData.autotest = false
	_palco(main, Color("4a6a5a"))
	var camada := CanvasLayer.new()
	camada.layer = 90
	main.add_child(camada)
	var D = load("res://scripts/dialog.gd")
	var linhas: Array = GameData.story(chave) if GameData.has_method("story") else load("res://scripts/historia.gd").STORY[chave]
	var d = D.new()
	d.setup(linhas)
	camada.add_child(d)
	for i in linhas.size():
		if i > 0:
			d._show(i)
		await main._wait_real(0.75)
		d.text_lbl.visible_characters = -1
		d.shown_chars = 9999.0
		await main._wait_real(0.35)
		await main._snap("f_%s_%02d" % [chave, i])
	camada.queue_free()
	await main._wait_real(0.1)


func _rede(main, n: int) -> void:
	main._state_010(n)
	main.goto_battle(n)
	await main._wait_real(3.0)
	var b = main.current
	b._enemy_attack()
	# espera a defesa passar e o braço subir
	for _i in 900:
		if b.enemy_node._atk > 0.2:
			break
		await main.get_tree().process_frame
	for k in 12:
		await main._snap("r_%02d" % k)
		await main._wait_real(0.075)


## Medalhão de cada inimigo (o mesmo Portrait das janelas).
func _medalhas(main, looks: PackedStringArray) -> void:
	var palco := _palco(main, Color("efe0bd"))
	var P = load("res://scripts/widgets.gd").Portrait
	for i in looks.size():
		var p = P.new()
		p.look = looks[i]
		p.size = Vector2(130, 130)
		p.custom_minimum_size = p.size
		p.position = Vector2(20 + (i % 6) * 146, 30 + (i / 6) * 176)
		palco.add_child(p)
		var l := Label.new()
		l.text = looks[i]
		l.add_theme_color_override("font_color", Color.BLACK)
		l.add_theme_font_size_override("font_size", 17)
		l.position = p.position + Vector2(0, 130)
		palco.add_child(l)
	await main._wait_real(0.8)
	await main._snap("medalhas")
