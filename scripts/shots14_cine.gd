extends RefCounted
## Capturas da 0.14: --shots=/pasta --v14=cine:farol[:plano[:quadros]]  |  --v14=cine:arvore[:0|2|5]

var m: Node


func run(main: Node, args: Array) -> void:
	m = main
	var que: String = args[0] if args.size() > 0 else "farol"
	if que == "arvore":
		await _arvore(args)
		return
	GameData.autotest = false
	if que == "fluxo":
		await _fluxo()
		return
	GameData.settings.terms_seen = true
	m.fade.color.a = 0.0
	var Cinema = load("res://scripts/cinema.gd")
	var so := int(args[1]) if args.size() > 1 and args[1] != "" else -1
	var nq := int(args[2]) if args.size() > 2 else 3
	var c = Cinema.new()
	c.id = que
	m.add_child(c)
	await m._wait_real(0.8)
	for i in c.planos.size():
		if so >= 0 and i != so:
			continue
		c._abre(i)
		for q in nq:
			# salta no tempo em passos curtos, para as partículas e os bonecos andarem de verdade
			var alvo: float = c.dur * (float(q) + 0.7) / nq * 0.97
			# (pede --fixed-fps 60; tirar se o jogo passar a ter partículas de GPU)
			RenderingServer.render_loop_enabled = false
			while c.t < alvo and c.n == i:
				await m.get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for k in 3:
				await m.get_tree().process_frame
			await m._snap("%s_%d_%d" % [que, i + 1, q])
	c.queue_free()


## Confere sem fotos: cada cinemática termina sozinha, no toque e no "Pular", e não deixa nada para trás.
func _fluxo() -> void:
	RenderingServer.render_loop_enabled = false
	var Cinema = load("res://scripts/cinema.gd")
	for par in Cinema.ids():
		for modo in ["sozinha", "toque", "pular"]:
			var t0 := Engine.get_process_frames()
			var fim := {"ok": false}
			var nos := m.get_child_count()
			var f := func():
				await Cinema.toca(m, par[0])
				fim.ok = true
			f.call()
			var c = m.get_child(m.get_child_count() - 1)
			while not fim.ok and Engine.get_process_frames() - t0 < 60 * 60:
				if modo == "toque" and is_instance_valid(c):
					c._avanca()
				elif modo == "pular" and Engine.get_process_frames() - t0 == 90:
					c.pular.pressed.emit()
				await m.get_tree().process_frame
			await m.get_tree().process_frame
			print("FLUXO %s %s %s %.1fs sobras=%d" % [par[0], modo, "ok" if fim.ok else "TRAVOU", (Engine.get_process_frames() - t0) / 60.0, m.get_child_count() - nos])


func _arvore(args: Array) -> void:
	var graus: Array = [int(args[1])] if args.size() > 1 and args[1] != "" else [0, 2, 5]
	var extra: String = args[2] if args.size() > 2 else ""
	m._state_010(100)
	m.fade.color.a = 0.0
	GameData.stars["100"] = 3
	GameData.unlocked = 101
	GameData.xp = 100 * 100
	GameData.coins = 60000
	for k in ["brasa", "gelo_eterno", "cristal"]:
		GameData.mats[k] = 99
	for g in graus:
		GameData.tree = {"fogo": g, "gelo": g, "raio": g} if extra != "flor" else {"gelo": 4, "raio": 2}
		if extra == "flor":
			GameData.awake = {"despertar": 1}
			m.goto_city("arvore")
			await m._wait_real(1.2)
			m.current.ramo = "gelo"
			m.current._refresh()
			await m._wait_real(0.3)
			m.current.find_child("Aprender", true, false).pressed.emit()
			for q in 8:
				await m._wait_real(0.22)
				await m._snap("arvore_flor%d" % q)
			return
		GameData.tree_lock = 0
		if extra == "despertar":
			GameData.awake = {}
		else:
			GameData.awake = {"despertar": 1}
		m.goto_city("arvore")
		await m._wait_real(1.6)
		if extra == "despertar":
			m.current.pagina = "despertar"
			m.current._refresh()
			await m._wait_real(0.8)
		if extra == "raio":
			m.current.ramo = "raio"
			m.current._refresh()
			await m._wait_real(0.4)
			await m._snap("arvore_topo%d" % g)
			m.current.scroller.scroll_vertical = 700
			await m._wait_real(0.4)
		await m._snap("arvore_%s%d" % [extra, g])
		if extra == "aprende":
			var b = m.current.find_child("Aprender", true, false)
			b.pressed.emit()
			for q in 8:
				await m._wait_real(0.22)
				await m._snap("arvore_%d_aprende%d" % [g, q])
		if extra == "despertar":
			m.current._aprende_despertar()
			for q in 5:
				await m._wait_real(0.35)
				await m._snap("arvore_desp%d" % q)
