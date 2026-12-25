extends RefCounted
## Só para capturas (--nv): um jogador novo do zero. Abre o jogo, toca em Jogar e segue
## as fases 1 a N como alguém faria: lê cada fala, fecha cada cartão, joga devagar.
## Cada tela vira uma foto com o tempo desde a abertura no nome.

var m: Node
var t0 := 0
var k := 0
var ate := 4


func _secs() -> float:
	return (Time.get_ticks_msec() - t0) / 1000.0


func _shot(tag: String) -> void:
	k += 1
	await m._snap("%03d_%05.1fs_%s" % [k, _secs(), tag])


func _wait(s: float) -> void:
	await m.get_tree().create_timer(s, true, false, true).timeout


func _find(script_path: String) -> Node:
	for c in m.get_tree().root.find_children("*", "", true, false):
		var sc = c.get_script()
		if sc and sc.resource_path == script_path:
			return c
	return null


func run(main: Node) -> void:
	m = main
	ate = int(GameData.args.get("nv", "4"))
	GameData.autotest = false
	GameData.reset_progress(false)
	GameData.settings.terms_seen = false
	t0 = Time.get_ticks_msec()
	m.goto_title()
	await _wait(2.0)
	await _shot("titulo")
	m.current._play()
	var ultima := ""
	var fim := false
	var passos := 0
	while not fim and passos < 900:
		passos += 1
		await _wait(0.7)
		var dlg = _find("res://scripts/dialog.gd")
		if dlg:
			await _wait(1.6)
			await _shot("fala")
			dlg._advance()
			if is_instance_valid(dlg):
				dlg._advance()
			continue
		var g = _find("res://scripts/guide.gd")
		if g:
			await _wait(0.6)
			await _shot("cartao")
			g.next()
			continue
		var op = _find("res://scripts/opiniao.gd")
		if op:
			await _shot("opiniao")
			op.queue_free()
			op.closed.emit() if op.has_signal("closed") else null
			continue
		var cur = m.current
		if passos % 10 == 0:
			print("NV passo %d t=%.0f cur=%s ts=%.3f paused=%s" % [passos, _secs(), cur, Engine.time_scale, m.get_tree().paused])
		if cur == null:
			continue
		var nome: String = cur.get_script().resource_path.get_file()
		if nome == "map.gd":
			if GameData.unlocked > ate:
				await _shot("mapa_fim")
				fim = true
				continue
			await _wait(1.5)
			await _shot("mapa")
			if cur.popup == null:
				cur._open_stage(GameData.unlocked)
			await _wait(0.8)
			await _shot("janela_fase%d" % GameData.unlocked)
			cur._play(GameData.unlocked)
			await _wait(1.0)
		elif nome == "battle.gd":
			var tag := "luta%d" % cur.n
			if cur.ended:
				await _wait(5.5)
				await _shot(tag + "_resultado")
				var res := []
				for c in cur.get_children():
					if c is CanvasLayer and c.layer == 20:
						res = c.find_children("*", "Button", true, false)
				var b: Button = null
				for x in res:
					if x.text in ["Continuar", "Tentar de novo", "Ir para Alcor"]:
						b = x
				if b:
					b.pressed.emit()
				await _wait(1.5)
			else:
				if ultima != tag:
					ultima = tag
					await _wait(0.3)
					await _shot(tag + "_entrada")
					for i in 4:
						await _wait(0.9)
						await _shot(tag + "_dica%d" % i)
				elif passos % 6 == 0:
					await _shot(tag)
		else:
			await _shot("outra_" + nome)
	print("NV fim em %.1fs, fases vencidas: %d" % [_secs(), GameData.unlocked - 1])
