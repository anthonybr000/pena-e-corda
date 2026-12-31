extends RefCounted
## Peças de interface da guilda: cartão do herói (retrato e os dois poderes), mochila, aviso do golpe, reforços e os
## efeitos grandes (hino, bomba e foguetes).

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Guilda = preload("res://scripts/guilda.gd")
const Lay = preload("res://scripts/lay.gd")


class BotaoHeroi extends Control:
	signal tocou
	signal segurou
	var id := "kaia"
	var visual := "kaia"
	var sono := 0
	var _preso := -1.0        # há quanto tempo o dedo está em cima (-1 = não está)
	var meter := 0.0
	var visto := 0.0
	var veneno := 0
	var ferido := 0
	var travado := 0
	var mira := false
	var provoca := 0
	var fila := false
	var t := 0.0
	var aperta := 0.0
	var pulo := 0.0
	var font: Font

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_STOP

	func pronto() -> bool:
		return meter >= 0.995 and travado <= 0 and sono <= 0

	## Toque solta o poder; segurar abre os detalhes.
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				aperta = 1.0
				_preso = 0.0
			elif _preso >= 0.0:
				_preso = -1.0
				tocou.emit()
			accept_event()

	func _process(d: float) -> void:
		t += d
		if _preso >= 0.0:
			_preso += d / maxf(0.05, Engine.time_scale)
			aperta = 1.0
			if _preso > 0.36:
				_preso = -1.0
				segurou.emit()
		aperta = move_toward(aperta, 0.0, d * 5.0)
		pulo = move_toward(pulo, 0.0, d * 3.0)
		visto = lerpf(visto, meter, minf(1.0, d * 9.0))
		queue_redraw()

	func _draw() -> void:
		var h: Dictionary = Guilda.HEROIS[id]
		var cor: Color = h["cor"]
		var ok := pronto()
		var bate := 0.5 + 0.5 * sin(t * 6.0)
		draw_set_transform(size * 0.5 * (0.04 * aperta - 0.05 * pulo), 0.0, Vector2.ONE * (1.0 - 0.04 * aperta + 0.05 * pulo))
		# placa
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(cor.darkened(0.74), 0.97)
		sb.border_color = Color("ffe08a") if ok else (Color("ff5a4a") if mira else cor.darkened(0.25))
		sb.set_border_width_all(5 if ok or mira else 3)
		sb.set_corner_radius_all(24)
		if ok:
			sb.shadow_color = Color(1, 0.8, 0.3, 0.28 + 0.25 * bate)
			sb.shadow_size = 16
		draw_style_box(sb, Rect2(Vector2(2, 4), size - Vector2(4, 6)))
		# retrato
		var c := Vector2(48, 49)
		var r := 39.0
		draw_circle(c, r, cor.darkened(0.35))
		draw_circle(c, r - 3, cor.lightened(0.30))
		var im := Art.tex("gr_" + visual)
		if im:
			var pts := PackedVector2Array()
			var uv := PackedVector2Array()
			for i in 40:
				var v := Vector2.from_angle(TAU * i / 40.0)
				pts.append(c + v * (r - 3))
				uv.append(Vector2(0.5, 0.5) + v * 0.48)
			draw_colored_polygon(pts, Color(0.45, 0.45, 0.5) if travado > 0 or ferido > 0 or sono > 0 else Color.WHITE, uv, im)
		_txt(Vector2(96, 38), str(h["nome"]), 25, Color("fff4dc"), 100)
		# males, ao lado do nome
		var px := size.x - 24.0
		for m in [["ic_veneno", veneno, Color("c8ff8a")], ["ic_sono", sono, Color("cfe0ff")], ["ui_saude", ferido, Color("ffb0a0")], ["ui_espada", 1 if mira else 0, Color("ff8a7a")], ["eq_torre", provoca, Color("bcd8ff")]]:
			if int(m[1]) > 0:
				Art.draw(self, str(m[0]), Vector2(px, 30), 36)
				if m[0] != "ui_espada":
					_txt(Vector2(px + 2, 46), str(m[1]), 19, m[2], 30)
				px -= 40.0
		if travado > 0:
			_txt(Vector2(96, 70), tr("Travado: %d") % travado, 20, Color("ff9a8a"), size.x - 104)
		elif sono > 0:
			_txt(Vector2(96, 70), tr("Dormindo: %d") % sono, 20, Color("cfe0ff"), size.x - 104)
		elif ok:
			_txt(Vector2(96, 70), tr("Toque para usar!"), 20, Color("ffe08a").lerp(Color.WHITE, bate * 0.6), size.x - 104)
		else:
			_txt(Vector2(96, 70), str(Guilda.PAPEL[h["papel"]]["nome"]), 20, Guilda.PAPEL[h["papel"]]["cor"], size.x - 104)
		# os dois poderes: enchem da esquerda para a direita e ficam dourados quando dá para usar
		var usa := 2 if meter >= 1.99 else (1 if meter >= 0.995 else 0)
		for i in 2:
			var q := Rect2(12 + 134 * i, 96, 130, size.y - 108)
			var v := clampf(visto - i, 0.0, 1.0)
			var cheio := v >= 0.985
			var vez := usa == i + 1 and travado <= 0
			var fundo := StyleBoxFlat.new()
			fundo.bg_color = Color(0.05, 0.04, 0.07, 0.95)
			fundo.set_corner_radius_all(14)
			draw_style_box(fundo, q)
			if v > 0.02:
				var ench := StyleBoxFlat.new()
				ench.bg_color = (Color("ffc52e").lerp(Color("fff0a0"), bate * 0.5) if vez else Color("a8842c")) if cheio else cor.darkened(0.12)
				ench.set_corner_radius_all(14)
				draw_style_box(ench, Rect2(q.position, Vector2(maxf(28.0, q.size.x * v), q.size.y)))
				if not cheio:
					draw_rect(Rect2(q.position + Vector2(maxf(26.0, q.size.x * v) - 5, 4), Vector2(4, q.size.y - 8)), Color(1, 1, 1, 0.65))
			var borda := StyleBoxFlat.new()
			borda.draw_center = false
			borda.set_corner_radius_all(14)
			borda.set_border_width_all(4 if vez else 2)
			borda.border_color = Color("fffbe0") if vez else (Color("d8b048") if cheio else Color(1, 1, 1, 0.28))
			draw_style_box(borda, q)
			# número do poder
			var cn := q.position + Vector2(19, q.size.y * 0.5)
			draw_circle(cn, 15.0, Color("7a4a08") if cheio else Color(0, 0, 0, 0.6))
			draw_circle(cn, 12.5, Color("fff3c0") if cheio else Color(1, 1, 1, 0.16))
			var ns := str(i + 1)
			draw_string(font, cn + Vector2(-font.get_string_size(ns, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x * 0.5, 8), ns, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("5a3400") if cheio else Color(1, 1, 1, 0.75))
			var ls := _quebra(tr(h["p1" if i == 0 else "p2"][0]).trim_suffix("!"), 17, q.size.x - 44)
			for w in ls.size():
				_txt(q.position + Vector2(38, q.size.y * 0.5 + 6 + (w - (ls.size() - 1) * 0.5) * 19), ls[w], 17, Color.WHITE if cheio or v > 0.4 else Color(1, 1, 1, 0.72), q.size.x - 42)
			if travado > 0:
				var tr2 := StyleBoxFlat.new()
				tr2.bg_color = Color(0.1, 0.1, 0.14, 0.62)
				tr2.set_corner_radius_all(14)
				draw_style_box(tr2, q)
				Art.draw(self, "ui_cadeado", q.get_center(), 46)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _quebra(s: String, tam: int, w: float) -> Array:
		s = tr(s)
		if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= w:
			return [s]
		var p := s.rfind(" ")
		var q := s.find(" ", s.length() / 3)
		if q > 0:
			p = q
		return [s.substr(0, p), s.substr(p + 1)] if p > 0 else [s]

	func _txt(p: Vector2, s: String, tam: int, cor: Color, w: float) -> void:
		s = tr(s)
		var larg := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		if larg > w:
			tam = int(tam * w / larg)
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.05, 0.03, 0.02, 0.9))
		draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## Aviso em cima da cabeça do inimigo: o que ele vai fazer, em quantas jogadas e com quanta força.
class Balao extends Node2D:
	var art := "ui_fisico"
	var turnos := 2
	var dano := 0
	var couro := false
	var t := 0.0
	var pulo := 0.0
	var font: Font

	func _ready() -> void:
		font = UiKit.bold_font()

	func poe(a: String, n: int, d: int, c: bool) -> void:
		if n != turnos or a != art:
			pulo = 1.0
			if n <= 1:
				Sfx.play("intent", 1.0, -4.0)
		art = a
		turnos = n
		dano = d
		couro = c

	func _process(d: float) -> void:
		t += d
		pulo = move_toward(pulo, 0.0, d * 3.5)
		queue_redraw()

	func _draw() -> void:
		var ja := turnos <= 1
		var k := 1.0 + 0.22 * pulo + (0.05 * sin(t * 10.0) if ja else 0.0)
		draw_set_transform(Vector2(sin(t * 34.0) * 2.0 if ja else 0.0, sin(t * 2.4) * 3.0), 0.0, Vector2(k, k))
		var w := 128.0
		var h := 90.0 if dano > 0 else 62.0
		var cor := Color("d8352c") if ja else Color("fff3dc")
		var tinta := Color.WHITE if ja else Color("4a2a18")
		var q := Rect2(-w * 0.5, -h - 14, w, h)
		draw_colored_polygon(PackedVector2Array([Vector2(-15, -17), Vector2(15, -17), Vector2(0, 5)]), Color("3a1c12"))
		var sb := StyleBoxFlat.new()
		sb.bg_color = cor
		sb.border_color = Color("3a1c12")
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(20)
		sb.shadow_color = Color(1, 0.25, 0.15, 0.55) if ja else Color(0, 0, 0, 0.35)
		sb.shadow_size = 12 if ja else 6
		draw_style_box(sb, q)
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -19), Vector2(11, -19), Vector2(0, -2)]), cor)
		Art.draw(self, art, Vector2(-32, q.position.y + 32), 54)
		# ampulheta e jogadas
		var s := str(maxi(1, turnos))
		draw_string_outline(font, Vector2(2, q.position.y + 45), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, 8, Color(0.2, 0.05, 0.02) if ja else Color(1, 1, 1, 0.8))
		draw_string(font, Vector2(2, q.position.y + 45), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color("ffe45a") if ja else Color("b8481c"))
		var c := Vector2(43, q.position.y + 30)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -13), c + Vector2(10, -13), c]), tinta)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(10, 13), c + Vector2(-10, 13)]), tinta)
		if dano > 0:
			var ds := "-%d" % dano
			var lw := font.get_string_size(ds, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
			Art.draw(self, "ui_saude", Vector2(-lw * 0.5 - 4, q.position.y + 71), 26)
			draw_string_outline(font, Vector2(-lw * 0.5 + 14, q.position.y + 81), ds, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, 6, Color(0.2, 0.05, 0.02) if ja else Color(1, 1, 1, 0.8))
			draw_string(font, Vector2(-lw * 0.5 + 14, q.position.y + 81), ds, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color.WHITE if ja else Color("c0281c"))
		if couro:
			Art.draw(self, "pedra", Vector2(w * 0.5 - 2, q.position.y + 6), 40)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Reforço ativo: ícone, o que dá e quantas jogadas faltam (bolinhas).
class Pilula extends Control:
	var art := ""
	var txt := ""
	var n := 0
	var mx := 3
	var cor := Color.WHITE
	var t := 0.0
	var font: Font

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(font.get_string_size(tr(txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 78, 62)

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(cor.darkened(0.62), 0.95)
		sb.border_color = cor.lerp(Color.WHITE, 0.25 + 0.25 * sin(t * 5.0))
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(30)
		sb.shadow_color = Color(cor, 0.5)
		sb.shadow_size = 10
		draw_style_box(sb, Rect2(Vector2(0, 3), size - Vector2(0, 6)))
		if art != "":
			Art.draw(self, art, Vector2(31, size.y * 0.5), 50 + 3 * sin(t * 5.0))
		else:
			draw_string(font, Vector2(16, 44), "♫", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE)
		draw_string_outline(font, Vector2(60, 32), tr(txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, Color(0.05, 0.02, 0.05, 0.9))
		draw_string(font, Vector2(60, 32), tr(txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		for i in maxi(n, mx):
			draw_circle(Vector2(67 + 17 * i, 45), 6.5, Color(0, 0, 0, 0.6))
			if i < n:
				draw_circle(Vector2(67 + 17 * i, 45), 5.0, cor.lightened(0.45))


## Espaço da mochila na luta.
class Espaco extends Control:
	signal tocou
	var item := ""
	var usado := false
	var pode := false
	var t := 0.0
	var aperta := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			aperta = 1.0
			tocou.emit()
			accept_event()

	func _process(d: float) -> void:
		t += d
		aperta = move_toward(aperta, 0.0, d * 5.0)
		queue_redraw()

	func _draw() -> void:
		var on := pode and item != "" and not usado
		var k := 1.0 - 0.08 * aperta + (0.05 * sin(t * 6.0) if on else 0.0)
		draw_set_transform(size * 0.5, 0.0, Vector2(k, k))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("6a4a1a") if on else Color(0.10, 0.07, 0.06, 0.92)
		sb.border_color = Color("ffe08a") if on else Color("7a5a3a")
		sb.set_border_width_all(4 if on else 3)
		sb.set_corner_radius_all(18)
		if on:
			sb.shadow_color = Color(1, 0.8, 0.3, 0.4 + 0.2 * sin(t * 6.0))
			sb.shadow_size = 12
		draw_style_box(sb, Rect2(-size * 0.5, size))
		if item != "":
			var im := Art.tex(str(Guilda.MAT[item][1]))
			var l := size.x - 14.0
			draw_texture_rect(im, Rect2(-l * 0.5, -l * 0.5, l, l), false, Color(0.3, 0.3, 0.34, 0.55) if usado else (Color.WHITE if on else Color(0.72, 0.72, 0.76)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Luz que fica nos heróis enquanto o reforço dura. `estado` devolve {hino, forja, calmo, provoca, escudo, pes, s, tank}.
class Aura extends Node2D:
	var estado: Callable
	var frente := false
	var t := 0.0
	var forca := {"hino": 0.0, "forja": 0.0, "calmo": 0.0, "provoca": 0.0, "escudo": 0.0}

	func _process(d: float) -> void:
		t += d
		var e: Dictionary = estado.call()
		for k in forca:
			forca[k] = move_toward(forca[k], clampf(float(e[k]), 0.0, 1.0), d * 2.6)
		queue_redraw()

	func _coluna(p: Vector2, w: float, h: float, cor: Color) -> void:
		var c0 := Color(cor, 0.0)
		draw_polygon(PackedVector2Array([p + Vector2(-w, 0), p, p + Vector2(0, -h), p + Vector2(-w * 0.8, -h)]), PackedColorArray([c0, cor, c0, c0]))
		draw_polygon(PackedVector2Array([p, p + Vector2(w, 0), p + Vector2(w * 0.8, -h), p + Vector2(0, -h)]), PackedColorArray([cor, c0, c0, c0]))

	func _elipse(p: Vector2, rx: float, cor: Color, larg: float, de := 0.0, ate := TAU) -> void:
		var pts := PackedVector2Array()
		for i in 33:
			var a := lerpf(de, ate, i / 32.0)
			pts.append(p + Vector2(cos(a) * rx, sin(a) * rx * 0.30))
		draw_polyline(pts, cor, larg, true)

	func _draw() -> void:
		var e: Dictionary = estado.call()
		var s: float = e["s"]
		var pes: Array = e["pes"]
		for i in pes.size():
			var p: Vector2 = pes[i]
			if forca["hino"] > 0.01:
				var f: float = forca["hino"]
				var cor := Color(1.0, 0.45, 0.78)
				if not frente:
					_coluna(p, 70 * s, (250 + 26 * sin(t * 4.0 + i)) * s, Color(cor, 0.9 * f))
					_elipse(p, (62 + 5 * sin(t * 6.0 + i)) * s, Color(1, 0.75, 0.92, 0.95 * f), 6.0 * s)
				else:
					for q in 3:      # notas que sobem em espiral
						var u := fposmod(t * 0.42 + q / 3.0 + i * 0.17, 1.0)
						var pp := p + Vector2(cos(u * 9.0 + i + q) * 48.0, -20.0 - 215.0 * u) * s
						var a := f * minf(1.0, 4.0 * (1.0 - u)) * minf(1.0, u * 6.0)
						draw_string_outline(UiKit.bold_font(), pp, "♪" if (q + i) % 2 == 0 else "♫", HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * s), 8, Color(0.62, 0.06, 0.38, a))
						draw_string(UiKit.bold_font(), pp, "♪" if (q + i) % 2 == 0 else "♫", HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * s), Color(1.0, 0.94, 0.72, a) if q == 1 else Color(1, 1, 1, a))
			if forca["forja"] > 0.01:
				var f2: float = forca["forja"]
				if not frente:
					_elipse(p + Vector2(0, 5) * s, 72 * s, Color(1.0, 0.62, 0.2, 0.9 * f2), 6.0 * s)
				else:
					for q in 5:
						var u := fposmod(t * 0.9 + q * 0.2 + i * 0.31, 1.0)
						var pp := p + Vector2(sin(q * 2.4 + i) * 52.0, -10.0 - 170.0 * u) * s
						draw_circle(pp, (5.5 - 4.0 * u) * s, Color(1.0, 0.75 - 0.3 * u, 0.25, f2 * (1.0 - u)))
			if forca["calmo"] > 0.01:
				var f3: float = forca["calmo"]
				for q in 7:
					var a := t * 1.1 + q * TAU / 7.0
					if (sin(a) > 0.0) == frente:
						var pp := p + Vector2(cos(a) * 66.0, sin(a) * 20.0 - 62.0 - 26.0 * sin(t * 1.7 + q)) * s
						draw_set_transform(pp, a * 2.0, Vector2(1.0, 0.55))
						draw_circle(Vector2.ZERO, 11.0 * s, Color("fff0f8") if q % 2 == 0 else Color("8fe59a"))
						draw_circle(Vector2(3, 0) * s, 6.0 * s, Color("ff9ac8") if q % 2 == 0 else Color("4fbf62"))
						draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if frente and forca["escudo"] > 0.02 and pes.size() > 0:
			# meia-lua de luz na frente do grupo: mais forte quanto mais escudo
			var c: Vector2 = (pes[0] + pes[pes.size() - 1]) * 0.5 + Vector2(0, -88) * s
			var rx: float = (absf(pes[pes.size() - 1].x - pes[0].x) * 0.5 + 92 * s)
			var ry := 138.0 * s
			var fe: float = 0.25 + 0.55 * forca["escudo"]
			var pts := PackedVector2Array()
			for q in 25:
				var a := lerpf(-1.25, 1.25, q / 24.0)
				pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
			draw_polyline(pts, Color(0.55, 0.78, 1.0, 0.35 * fe), 26.0 * s, true)
			draw_polyline(pts, Color(0.80, 0.92, 1.0, 0.95 * fe), 6.0 * s, true)
		if forca["provoca"] > 0.01 and not frente:
			var p: Vector2 = pes[int(e["tank"])]
			var f4: float = forca["provoca"]
			_coluna(p, 80 * s, 230 * s, Color(0.30, 0.55, 1.0, 0.8 * f4))
			for q in 2:
				var u := fposmod(t * 0.9 + q * 0.5, 1.0)
				_elipse(p, lerpf(130, 56, u) * s, Color(0.65, 0.82, 1.0, f4 * u), 7.0 * s)


## Pauta de música que atravessa a tela (Hino da Guilda).
class Pauta extends Node2D:
	var u := 0.0
	var alt := 1.0

	func _draw() -> void:
		var a := minf(1.0, u * 5.0) * clampf((1.0 - u) * 3.0, 0.0, 1.0)
		var ponta := -60.0 + 1150.0 * minf(1.0, u * 1.7)
		for l in 5:
			var pts := PackedVector2Array()
			var x := -40.0
			while x <= ponta:
				pts.append(Vector2(x, (l - 2) * 24.0 * alt + sin(x * 0.0085 + u * 5.0) * 46.0 * alt))
				x += 26.0
			if pts.size() > 1:
				draw_polyline(pts, Color(1.0, 0.45, 0.78, 0.45 * a), 13.0, true)
				draw_polyline(pts, Color(1.0, 0.92, 0.98, a), 5.0, true)
		var f := UiKit.bold_font()
		for n in 9:
			var x := 40.0 + 105.0 * n
			if x < ponta - 30.0:
				var y: float = (([0, 2, 1, 3, -1, 2, 0, 1, -1][n]) - 1) * 24.0 * alt + sin(x * 0.0085 + u * 5.0) * 46.0 * alt - absf(sin(u * 16.0 + n)) * 14.0
				var g := "♪" if n % 2 == 0 else "♫"
				draw_string_outline(f, Vector2(x, y + 30), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, 14, Color(0.50, 0.04, 0.30, a))
				draw_string(f, Vector2(x, y + 30), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, Color(1.0, 0.95, 0.70, a) if n % 3 == 0 else Color(1, 1, 1, a))


## Bomba de pavio aceso (Estopim) ou foguete (Kabum!).
class Projetil extends Node2D:
	var foguete := false
	var cor := Color("ff5a3a")
	var pavio := 1.0
	var t := 0.0

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _draw() -> void:
		if foguete:      # aponta para a direita
			for q in 3:
				var m := 1.0 - q * 0.28
				var l := (52.0 + 16.0 * sin(t * 60.0 + q)) * m
				draw_colored_polygon(PackedVector2Array([Vector2(-24, -9 * m), Vector2(-24 - l, 0), Vector2(-24, 9 * m)]), [Color("ff7a1e"), Color("ffc23a"), Color("fff6c8")][q])
			draw_colored_polygon(PackedVector2Array([Vector2(-28, -12), Vector2(20, -12), Vector2(20, 12), Vector2(-28, 12)]), Color("2a1420"))
			draw_colored_polygon(PackedVector2Array([Vector2(-28, -20), Vector2(-10, -9), Vector2(-10, 9), Vector2(-28, 20)]), Color("2a1420"))
			draw_rect(Rect2(-25, -9, 44, 18), cor)
			draw_rect(Rect2(-12, -9, 8, 18), Color("fff3d0"))
			draw_rect(Rect2(6, -9, 8, 18), Color("fff3d0"))
			draw_rect(Rect2(-25, -9, 44, 6), Color(1, 1, 1, 0.28))
			draw_colored_polygon(PackedVector2Array([Vector2(16, -17), Vector2(46, 0), Vector2(16, 17)]), Color("2a1420"))
			draw_colored_polygon(PackedVector2Array([Vector2(20, -11), Vector2(39, 0), Vector2(20, 11)]), Color("ffd23a"))
			return
		draw_circle(Vector2.ZERO, 34, Color("120c18"))
		draw_circle(Vector2.ZERO, 30, Color("3a3450"))
		draw_circle(Vector2(-4, -4), 24, Color("514a6e"))
		draw_circle(Vector2(-11, -12), 8, Color(1, 1, 1, 0.75))
		draw_rect(Rect2(-10, -43, 20, 13), Color("120c18"))
		draw_rect(Rect2(-7, -40, 14, 10), Color("c9a54a"))
		var pts := PackedVector2Array()
		for i in 9:
			var u := i / 8.0 * pavio
			pts.append(Vector2(u * 26.0, -41 - 26.0 * u + 8.0 * sin(u * 5.0)))
		if pts.size() > 1:
			draw_polyline(pts, Color("120c18"), 10.0, true)
			draw_polyline(pts, Color("e8d0a0"), 5.0, true)
		var f := pts[pts.size() - 1]
		for i in 7:
			draw_line(f, f + Vector2.from_angle(t * 14.0 + i * TAU / 7.0) * (16.0 + 9.0 * sin(t * 50.0 + i * 2.0)), Color("ffd84a"), 4.0, true)
		draw_circle(f, 9, Color("fff6c8"))


## Retrato redondo do herói (parado), com o anel da cor dele.
class Retrato extends Control:
	var id := "kaia"
	var visual := ""
	var apagado := false
	var marcado := false

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		var c := size * 0.5
		var cor: Color = Guilda.HEROIS[id]["cor"]
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.35))
		draw_circle(c, r, Color("ffe08a") if marcado else cor.darkened(0.3))
		draw_circle(c, r - (6 if marcado else 4), cor.lightened(0.3))
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 40:
			var v := Vector2.from_angle(TAU * i / 40.0)
			pts.append(c + v * (r - 5))
			uv.append(Vector2(0.5, 0.5) + v * 0.48)
		draw_colored_polygon(pts, Color(0.42, 0.42, 0.48) if apagado else Color.WHITE, uv, Art.tex("gr_" + visual))


static func retrato(id: String, d: float, apagado := false) -> Retrato:
	var r := Retrato.new()
	r.id = id
	r.visual = Guilda.look(id)
	r.apagado = apagado
	r.custom_minimum_size = Vector2(d, d)
	r.size = Vector2(d, d)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Botão com a altura exata (o de sempre cresce 35%).
static func bt(txt: String, tam: Vector2, primary := false, fonte := 22) -> Button:
	var b := UiKit.button(txt, Vector2(tam.x, 60), primary, fonte)
	b.custom_minimum_size = tam
	return b


static func etiqueta(papel: String, tam := 16) -> Label:
	return UiKit.label(str(Guilda.PAPEL[papel]["nome"]), tam, Guilda.PAPEL[papel]["cor"], 5, HORIZONTAL_ALIGNMENT_LEFT, true)


## Ícone de material + número.
static func item(k: String, txt: String, falta := false, lado := 46.0) -> HBoxContainer:
	var h := UiKit.hbox(4, false)
	var im := Art.rect(str(Guilda.MAT[k][1]), Vector2(lado, lado))
	im.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(im)
	h.add_child(UiKit.label(txt, 20, Color("ff9a8a") if falta else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	return h


## Folga para a barra do Android, que cobria os botões do rodapé das folhas.
static func folga() -> float:
	return clampf(Lay.h() - 1700.0, 0.0, 90.0)


## Caixa do material raro: ícone, nome, uma linha e, à direita, um número grande.
static func raro(k: String, linha: String, num: String, sob: String, quente: bool, larg := 832.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Raro_" + k
	p.custom_minimum_size = Vector2(larg, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := StyleBoxFlat.new()
	b.bg_color = Color("3d2a1a") if quente else Color("2c2119")
	b.border_color = Color("ffcf5a") if quente else Color("6a5238")
	b.set_border_width_all(4 if quente else 2)
	b.set_corner_radius_all(20)
	b.content_margin_left = 14
	b.content_margin_right = 20
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", b)
	var h := UiKit.hbox(14, false)
	p.add_child(h)
	var ic := Art.rect(str(Guilda.MAT[k][1]), Vector2(84, 84))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.add_theme_constant_override("separation", 0)
	h.add_child(t)
	t.add_child(UiKit.label(str(Guilda.MAT[k][0]), 24, Color("ffe08a"), 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	t.add_child(UiKit.wrap(UiKit.label(linha, 19, UiKit.CREAM, 3, HORIZONTAL_ALIGNMENT_LEFT), larg - 330.0))
	var d := VBoxContainer.new()
	d.custom_minimum_size = Vector2(170, 0)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.add_theme_constant_override("separation", -4)
	h.add_child(d)
	d.add_child(UiKit.label(num, 38, Color("fff2b0"), 7, HORIZONTAL_ALIGNMENT_CENTER, true))
	d.add_child(UiKit.label(sob, 16, Color(1, 1, 1, 0.75), 3, HORIZONTAL_ALIGNMENT_CENTER))
	return p
