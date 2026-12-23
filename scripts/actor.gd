extends Node2D
## Personagens desenhados por código: Arch, Mestre Oren, o Filhote e os inimigos do Ato 1.
##
## Cada personagem é desenhado em DUAS passadas: a passada 0 pinta a silhueta inteira
## engordada em tinta escura (contorno único), a passada 1 pinta os preenchimentos em
## 3 tons (sombra, base, luz) e os detalhes (olhos, brilhos, geada).
##
## API pública (outros scripts dependem disso):
##   Propriedades: look, t, pull, bob_amp, squash, face, dead, big,
##                 frost (0..1 cristais de geada), mood (-1 aflito..1 sorrindo, Arch/Oren),
##                 variant (1 = lobo de orelha rasgada), attack_reach (px do bote)
##   Sinal:   hit_frame — instante do impacto em play_attack() / soltura da flecha em shoot_pose()
##   Métodos: anticipate(on), play_attack() -> float, hurt(strength), defeat(expel) -> float,
##            celebrate(on := true), look_at_point(p), shoot_pose(strength) -> float,
##            head_point() -> Vector2 (posição global da cabeça)
##   Desenho ancorado no chão em (0,0). Inimigos olham para a esquerda (-x), Arch/Oren para a direita.

signal hit_frame

var look := "arch"
var t := 0.0
var pull := 0.0
var bob_amp := 1.0
var squash := Vector2.ONE
var face := 1.0
var dead := false
var big := 1.0
var frost := 0.0
var mood := 0.0
var variant := 0
var attack_reach := -1.0

# Estado de animação (tweenável). Valores em espaço do desenho.
var a_ant := 0.0
var a_hurt := 0.0
var a_kb := 0.0
var a_cel := 0.0
var a_power := 0.0
var a_twang := 0.0
var a_recoil := 0.0
var a_wind := 0.0
var a_lunge := 0.0
var a_jaw := 0.0
var a_run := 0.0
var a_fall := 0.0
var a_dizzy := 0.0
var a_flee := 0.0

const OW := 3.0
const FROST_COL := Color("cfeaff")
const FROSTY := ["coelho", "raposa", "corvo", "javali", "javali_rei", "lobo", "lobo_alfa"]
const FLASH_SHADER := "shader_type canvas_item;\nuniform vec4 flash_color : source_color = vec4(1.0);\nuniform float amount = 0.0;\nvoid fragment() {\n\tCOLOR.rgb = mix(COLOR.rgb, flash_color.rgb, clamp(amount, 0.0, 1.0));\n}\n"
const HEAD := {
	"arch": Vector2(14, -180), "oren": Vector2(16, -204), "filhote": Vector2(-30, -82),
	"alvo": Vector2(0, -160), "alvo2": Vector2(0, -122), "coelho": Vector2(-40, -98),
	"raposa": Vector2(-62, -106), "corvo": Vector2(-44, -146), "javali": Vector2(-78, -86),
	"javali_rei": Vector2(-78, -86), "lobo": Vector2(-90, -112), "lobo_alfa": Vector2(-92, -116),
}
const SHADOW_W := {
	"arch": 52.0, "oren": 56.0, "filhote": 46.0, "alvo": 58.0, "alvo2": 84.0, "coelho": 60.0,
	"raposa": 78.0, "corvo": 40.0, "javali": 92.0, "javali_rei": 96.0, "lobo": 92.0, "lobo_alfa": 100.0,
}
# janela de preparação, ida, volta, alcance, altura do arco, mergulho
const ATTACK := {
	"coelho": [0.16, 0.22, 0.26, 200.0, 70.0, 0.0],
	"raposa": [0.2, 0.22, 0.28, 230.0, 60.0, 0.0],
	"corvo": [0.18, 0.2, 0.3, 240.0, -10.0, 70.0],
	"javali": [0.3, 0.18, 0.34, 250.0, 0.0, 0.0],
	"javali_rei": [0.34, 0.18, 0.36, 260.0, 0.0, 0.0],
	"lobo": [0.22, 0.2, 0.3, 240.0, 55.0, 0.0],
	"lobo_alfa": [0.28, 0.2, 0.32, 260.0, 50.0, 0.0],
	"filhote": [0.12, 0.18, 0.2, 60.0, 40.0, 0.0],
	"alvo": [0.0, 0.1, 0.3, 0.0, 0.0, 0.0],
	"alvo2": [0.0, 0.1, 0.3, 0.0, 0.0, 0.0],
}

var _pass := 0
var _ink := Color("1a1410")
var _cur := Transform2D.IDENTITY
var _base_xf := Transform2D.IDENTITY
var _stack: Array = []
var _blink_next := 2.0
var _look := Vector2(-1, 0)
var _look_goal := Vector2(-1, 0)
var _look_pt := Vector2.ZERO
var _look_timer := 0.0
var _prev_mod := 1.0
var _prev_pull := 0.0
var _prev_pos := Vector2.ZERO
var _speed := 0.0
var _gait := 0.0
var _hurt_stamp := -10.0
var _mat: ShaderMaterial
var _flash := 0.0
var _stuck: Array = []
var _wobble := 0.0
var _wobble_v := 0.0
var _tw: Tween


func _ready() -> void:
	t = randf() * 5.0
	_blink_next = t + randf_range(0.8, 3.5)
	_prev_pos = position
	_look = Vector2(_fwd(), 0.05)
	_look_goal = _look
	if frost <= 0.0 and look in FROSTY:
		var p := get_parent()
		var b = p.get_parent() if p != null else null
		if b != null and "st" in b and "n" in b:
			var sn := int(b.get("n"))
			frost = clampf((sn - 5) / 22.0, 0.0, 1.0)
			# A Matilha: o lobo do meio tem a orelha rasgada.
			if look == "lobo" and sn == 20 and "wave" in b and int(b.get("wave")) == 1:
				variant = 1


func _fwd() -> float:
	return 1.0 if look == "arch" or look == "oren" else -1.0


func _process(delta: float) -> void:
	t += delta
	if t > _blink_next + 0.14:
		_blink_next = t + randf_range(2.0, 5.0)
		if randf() < 0.2:
			_blink_next = t + 0.25
	# Reação automática ao "flash" que battle.gd aplica via modulate.
	if modulate.r > 1.6 and _prev_mod <= 1.6 and t - _hurt_stamp > 0.2:
		hurt(0.6 if modulate.r < 3.5 else 1.0)
	_prev_mod = modulate.r
	# Soltar a corda (mesmo quando outro script mexe em pull) faz o arco vibrar.
	if _prev_pull > 0.45 and pull < 0.15:
		a_twang = 1.0
		a_recoil = 1.0
	_prev_pull = pull
	a_twang = move_toward(a_twang, 0.0, delta * 1.8)
	a_recoil = move_toward(a_recoil, 0.0, delta * 5.0)
	if _mat != null:
		_flash = move_toward(_flash, 0.0, delta / 0.09)
		if material == _mat:
			_mat.set_shader_parameter("amount", _flash)
			if _flash <= 0.0:
				material = null
				_mat = null
		else:
			_mat = null
	var v := (position - _prev_pos).length() / maxf(delta, 0.0001)
	_prev_pos = position
	_speed = lerpf(_speed, minf(v, 1500.0), 0.25)
	var run_k := clampf(_speed / 350.0, 0.0, 1.0) + a_run + a_lunge * 0.6
	_gait += delta * (2.0 + 14.0 * clampf(run_k, 0.0, 1.0))
	# Olhar: segue um ponto por um tempo, depois volta para frente.
	if _look_timer > 0.0:
		_look_timer -= delta
		var hp: Vector2 = HEAD.get(look, Vector2(0, -120))
		var lp := to_local(_look_pt)
		var d := lp - Vector2(hp.x * face * big, hp.y * big)
		d.x *= face
		if d.length() > 1.0:
			_look_goal = d.normalized()
	else:
		_look_goal = Vector2(_fwd(), 0.05)
	_look = _look.lerp(_look_goal, clampf(delta * 10.0, 0.0, 1.0))
	# Mola do alvo (balança quando leva flechada).
	_wobble_v += (-_wobble * 60.0 - _wobble_v * 5.0) * delta
	_wobble += _wobble_v * delta
	queue_redraw()


# ======================================================================
# API de animação
# ======================================================================

func anticipate(on: bool) -> void:
	var tw := create_tween()
	tw.tween_property(self, "a_ant", 1.0 if on else 0.0, 0.28 if on else 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func attack_lead() -> float:
	var p: Array = ATTACK.get(look, [0.2, 0.2, 0.3, 220.0, 40.0, 0.0])
	return float(p[0]) + float(p[1])


func play_attack() -> float:
	if look == "arch":
		return shoot_pose(0.6)
	if look == "oren":
		return shoot_pose(0.8)
	var p: Array = ATTACK.get(look, [0.2, 0.2, 0.3, 220.0, 40.0, 0.0])
	var wind: float = p[0]
	var out: float = p[1]
	var back: float = p[2]
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	if look == "alvo" or look == "alvo2":
		_tw.tween_callback(_emit_hit)
		_tw.tween_callback(_kick_wobble.bind(0.25))
		_tw.tween_interval(back)
		return out + back
	_tw.tween_property(self, "a_wind", 1.0, wind).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(self, "a_jaw", 0.5, wind)
	_tw.tween_property(self, "a_wind", 0.0, out * 0.6)
	_tw.parallel().tween_property(self, "a_lunge", 1.0, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(self, "a_jaw", 1.0, out)
	_tw.tween_callback(_emit_hit)
	_tw.tween_interval(0.05)
	_tw.tween_property(self, "a_lunge", 0.0, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(self, "a_jaw", 0.0, back)
	return wind + out + 0.05 + back


## Flash branco puro (shader) só se ninguém mais já aplicou um material neste nó
## (battle.gd usa Flash.apply; nesse caso deixamos o dele, com a cor que ele escolheu).
func _start_flash() -> void:
	if material != null and material != _mat:
		return
	if _mat == null:
		var sh := Shader.new()
		sh.code = FLASH_SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_meta("pc_flash", true)
		material = _mat
	_flash = 1.0
	_mat.set_shader_parameter("amount", _flash)


func _emit_hit() -> void:
	hit_frame.emit()


func _kick_wobble(v: float) -> void:
	_wobble_v += v * 10.0


func hurt(strength: float) -> void:
	var s := clampf(strength, 0.0, 1.5)
	_hurt_stamp = t
	_start_flash()
	a_hurt = clampf(0.45 + 0.55 * s, 0.0, 1.0)
	a_kb = 1.0
	if look == "alvo" or look == "alvo2":
		_kick_wobble(0.4 + 0.5 * s)
		if _stuck.size() < 6:
			_stuck.append(Vector2(randf_range(-34, 34), randf_range(-30, 30)))
	var tw := create_tween()
	tw.tween_property(self, "a_kb", 0.0, 0.32 + 0.15 * s).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "a_hurt", 0.0, 0.5 + 0.2 * s).set_delay(0.12)


func defeat(expel: bool) -> float:
	if _tw and _tw.is_valid():
		_tw.kill()
	a_lunge = 0.0
	a_wind = 0.0
	a_ant = 0.0
	_tw = create_tween()
	if expel:
		a_hurt = 0.8
		_tw.tween_interval(0.3)
		_tw.tween_callback(_turn_away)
		_tw.tween_property(self, "a_hurt", 0.0, 0.2)
		_tw.parallel().tween_property(self, "a_run", 1.0, 0.15)
		_tw.parallel().tween_property(self, "a_flee", 1.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.7)
		return 1.3
	_tw.tween_property(self, "a_dizzy", 1.0, 0.15)
	_tw.parallel().tween_property(self, "a_hurt", 1.0, 0.1)
	_tw.tween_interval(0.45)
	_tw.tween_property(self, "a_fall", 1.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.12)
	return 1.0


func _turn_away() -> void:
	face = -face


func celebrate(on := true) -> void:
	var tw := create_tween()
	tw.tween_property(self, "a_cel", 1.0 if on else 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if on:
		mood = 1.0


func look_at_point(p: Vector2) -> void:
	_look_pt = p
	_look_timer = 1.4


func head_point() -> Vector2:
	var hp: Vector2 = HEAD.get(look, Vector2(0, -120))
	return to_global(Vector2(hp.x * face * big, hp.y * big))


func shoot_pose(strength := 0.5) -> float:
	var s := clampf(strength, 0.0, 1.5)
	var certeiro := s >= 0.95
	var draw_t := 0.1 + 0.08 * s
	var hold := 0.04
	if certeiro:
		draw_t = 0.42
		hold = 0.16
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "pull", 1.0, draw_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if certeiro:
		_tw.parallel().tween_property(self, "a_power", 1.0, draw_t)
	_tw.tween_interval(hold)
	_tw.tween_callback(_release.bind(s))
	_tw.tween_property(self, "a_power", 0.0, 0.35)
	return draw_t + hold + 0.3


func _release(s: float) -> void:
	pull = 0.0
	_prev_pull = 0.0
	a_twang = 1.0
	a_recoil = 0.7 + 0.5 * s
	hit_frame.emit()


# ======================================================================
# Pincel: formas com contorno de silhueta + 3 tons
# ======================================================================

func _push(xf: Transform2D) -> void:
	_stack.append(_cur)
	_cur = _cur * xf
	draw_set_transform_matrix(_cur)


func _pop() -> void:
	_cur = _stack.pop_back()
	draw_set_transform_matrix(_cur)


func _rot_at(pivot: Vector2, ang: float) -> Transform2D:
	return Transform2D(ang, pivot) * Transform2D(0.0, -pivot)


func _ell_pts(c: Vector2, rx: float, ry: float, rot := 0.0, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	p.resize(n)
	var cr := cos(rot)
	var sr := sin(rot)
	for i in n:
		var a := TAU * i / n
		var x := cos(a) * rx
		var y := sin(a) * ry
		p[i] = c + Vector2(x * cr - y * sr, x * sr + y * cr)
	return p


func _fill(p: PackedVector2Array, col: Color) -> void:
	if p.size() < 3 or Geometry2D.triangulate_polygon(p).is_empty():
		return
	draw_colored_polygon(p, col)


func blob(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0, shade := true) -> void:
	if rx < 0.5 or ry < 0.5:
		return
	if _pass == 0:
		draw_colored_polygon(_ell_pts(c, rx + OW, ry + OW, rot), _ink)
		return
	if not shade:
		draw_colored_polygon(_ell_pts(c, rx, ry, rot), col)
		return
	var cr := cos(rot)
	var sr := sin(rot)
	draw_colored_polygon(_ell_pts(c, rx, ry, rot), col.darkened(0.3))
	var o1 := Vector2(-rx * 0.07, -ry * 0.13)
	draw_colored_polygon(_ell_pts(c + Vector2(o1.x * cr - o1.y * sr, o1.x * sr + o1.y * cr), rx * 0.9, ry * 0.84, rot), col)
	var o2 := Vector2(-rx * 0.2, -ry * 0.5)
	draw_colored_polygon(_ell_pts(c + Vector2(o2.x * cr - o2.y * sr, o2.x * sr + o2.y * cr), rx * 0.5, ry * 0.26, rot, 18), Color(col.lightened(0.32), 0.6))


func shape(pts: Array, col: Color, shade := true) -> void:
	var p := PackedVector2Array(pts)
	if p.size() < 3:
		return
	if _pass == 0:
		_fill(p, _ink)
		var q := p.duplicate()
		q.append(p[0])
		draw_polyline(q, _ink, OW * 2.0, true)
		return
	if not shade:
		_fill(p, col)
		return
	_fill(p, col.darkened(0.3))
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p:
		r = r.expand(v)
	var cen := r.get_center()
	var q2 := PackedVector2Array()
	for v in p:
		q2.append(cen + (v - cen) * 0.84 + Vector2(-r.size.x * 0.04, -r.size.y * 0.075))
	_fill(q2, col)


func limb(a: Vector2, b: Vector2, w: float, col: Color, w2 := -1.0) -> void:
	var wb := w if w2 < 0.0 else w2
	if a.distance_to(b) < 0.5:
		return
	if _pass == 0:
		_quad(a, b, w + OW * 2.0, wb + OW * 2.0, _ink)
		draw_circle(a, w * 0.5 + OW, _ink)
		draw_circle(b, wb * 0.5 + OW, _ink)
		return
	_quad(a, b, w, wb, col)
	draw_circle(a, w * 0.5, col)
	draw_circle(b, wb * 0.5, col)
	var n := (b - a).normalized().orthogonal()
	if n.y > 0.0:
		n = -n
	_quad(a + n * w * 0.18, b + n * wb * 0.18, w * 0.3, wb * 0.3, Color(col.lightened(0.25), 0.5))


func _quad(a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	draw_colored_polygon(PackedVector2Array([a + n * wa * 0.5, b + n * wb * 0.5, b - n * wb * 0.5, a - n * wa * 0.5]), col)


func _bez(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, s: float) -> Vector2:
	var u := 1.0 - s
	return p0 * u * u * u + p1 * 3.0 * u * u * s + p2 * 3.0 * u * s * s + p3 * s * s * s


## Forma afunilada ao longo de uma curva (caudas, capas): larguras w0 -> wm -> w1.
func _tube(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, w0: float, wm: float, w1: float, n := 12) -> Array:
	var left: Array = []
	var right: Array = []
	for i in n + 1:
		var s := float(i) / n
		var c := _bez(p0, p1, p2, p3, s)
		var c2 := _bez(p0, p1, p2, p3, minf(1.0, s + 0.02))
		var c1 := _bez(p0, p1, p2, p3, maxf(0.0, s - 0.02))
		var d := (c2 - c1).normalized().orthogonal()
		var w := lerpf(w0, wm, s * 2.0) if s < 0.5 else lerpf(wm, w1, (s - 0.5) * 2.0)
		left.append(c + d * w * 0.5)
		right.push_front(c - d * w * 0.5)
	return left + right


func dot(c: Vector2, r: float, col: Color) -> void:
	if _pass == 1:
		draw_circle(c, r, col)


func dell(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	if _pass == 1 and rx > 0.3 and ry > 0.3:
		draw_colored_polygon(_ell_pts(c, rx, ry, rot, 20), col)


func dpoly(pts: Array, col: Color) -> void:
	if _pass == 1:
		_fill(PackedVector2Array(pts), col)


func dline(a: Vector2, b: Vector2, col: Color, w := 2.0) -> void:
	if _pass == 1:
		draw_line(a, b, col, w, true)


func darc(c: Vector2, r: float, a0: float, a1: float, col: Color, w := 2.0) -> void:
	if _pass == 1:
		draw_arc(c, r, a0, a1, 14, col, w, true)


func _at(o: Vector2, pts: Array) -> Array:
	var r: Array = []
	for v in pts:
		r.append(o + v)
	return r


func _closed() -> bool:
	return dead or a_hurt > 0.35 or a_fall > 0.05 or (t > _blink_next and t < _blink_next + 0.13)


## Olho: anel escuro, íris, pupila que segue _look, brilho fixo. glow = halo (chefes).
func eye(c: Vector2, r: float, iris: Color, glow := 0.0, sclera := false, lid := Color(0, 0, 0, 0)) -> void:
	if _pass == 0:
		return
	if a_hurt > 0.35 or a_dizzy > 0.3 or dead:
		# olhos espremidos ">" / "x"
		var f := _fwd()
		var w := maxf(2.0, r * 0.38)
		if a_dizzy > 0.3 or dead:
			draw_line(c + Vector2(-r, -r) * 0.7, c + Vector2(r, r) * 0.7, _ink, w, true)
			draw_line(c + Vector2(-r, r) * 0.7, c + Vector2(r, -r) * 0.7, _ink, w, true)
		else:
			draw_line(c + Vector2(-f * r * 0.8, -r * 0.6), c + Vector2(f * r * 0.6, 0), _ink, w, true)
			draw_line(c + Vector2(f * r * 0.6, 0), c + Vector2(-f * r * 0.8, r * 0.6), _ink, w, true)
		return
	if _closed():
		draw_arc(c + Vector2(0, -r * 0.35), r * 0.95, 0.2, PI - 0.2, 10, _ink, maxf(2.0, r * 0.32), true)
		return
	if glow > 0.0:
		var pulse := 0.8 + 0.2 * sin(t * 4.0)
		draw_circle(c, r * 2.6, Color(iris, 0.12 * glow * pulse))
		draw_circle(c, r * 1.7, Color(iris, 0.22 * glow * pulse))
	if sclera:
		draw_colored_polygon(_ell_pts(c, r * 1.05 + 1.5, r * 1.2 + 1.5, 0.0, 20), _ink)
		draw_colored_polygon(_ell_pts(c, r * 1.05, r * 1.2, 0.0, 20), Color("fbf6ec"))
		var ic := c + _look * r * 0.3
		draw_circle(ic, r * 0.78, iris)
		draw_circle(ic + Vector2(0, r * 0.2), r * 0.5, iris.darkened(0.2))
		draw_circle(ic, r * 0.4, Color("140e0a"))
		draw_circle(ic + Vector2(-r * 0.28, -r * 0.32), r * 0.26, Color.WHITE)
		draw_circle(ic + Vector2(r * 0.25, r * 0.28), r * 0.12, Color(1, 1, 1, 0.8))
	else:
		draw_circle(c, r + 1.5, _ink)
		draw_circle(c, r, iris)
		draw_circle(c + Vector2(0, -r * 0.45), r * 0.62, Color(iris.darkened(0.35), 0.6))
		var pc := c + _look * r * 0.28
		draw_circle(pc, r * 0.46, Color("120d0a"))
		draw_circle(c + Vector2(-r * 0.32, -r * 0.36), r * 0.3, Color.WHITE)
		draw_circle(c + Vector2(r * 0.3, r * 0.3), r * 0.13, Color(1, 1, 1, 0.75))
	if lid.a > 0.0:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.4, -r * 1.5), c + Vector2(r * 1.4, -r * 1.5), c + Vector2(r * 1.4, -r * 0.35 - r * 0.4 * a_ant), c + Vector2(-r * 1.4, -r * 0.8 + r * 0.2 * a_ant)]), lid)


## Cristais de geada (#cfeaff) espalhados nos pontos dados, proporcionais a frost.
func _frost_marks(pts: Array, amount: float) -> void:
	if _pass != 1 or amount <= 0.01:
		return
	var n := int(ceil(pts.size() * clampf(amount, 0.0, 1.0)))
	for i in n:
		var p: Vector2 = pts[i]
		var s := 4.0 + float((i * 7) % 4)
		var tw := 0.75 + 0.25 * sin(t * 3.0 + i * 1.7)
		_crystal(p, s, tw)


func _crystal(p: Vector2, s: float, a := 1.0) -> void:
	var c := Color(FROST_COL, 0.95 * a)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.28, -s * 0.28), p + Vector2(s, 0), p + Vector2(s * 0.28, s * 0.28), p + Vector2(0, s), p + Vector2(-s * 0.28, s * 0.28), p + Vector2(-s, 0), p + Vector2(-s * 0.28, -s * 0.28)]), c)
	draw_circle(p, s * 0.3, Color(1, 1, 1, a))


func _leg_swing(phase: float, amp := 1.0) -> Vector2:
	var k := clampf(clampf(_speed / 350.0, 0.0, 1.0) + a_run + a_lunge * 0.8, 0.0, 1.0) * amp
	var s := sin(_gait + phase)
	return Vector2(s * 16.0 * k, -maxf(0.0, cos(_gait + phase)) * 12.0 * k)


# ======================================================================
# Desenho principal
# ======================================================================

func _draw() -> void:
	var fwd := _fwd()
	var breath := sin(t * TAU * 0.5) * bob_amp
	var p: Array = ATTACK.get(look, [0.2, 0.2, 0.3, 220.0, 40.0, 0.0])
	var reach: float = attack_reach if attack_reach >= 0.0 else float(p[3])
	var arc: float = p[4]
	var dive: float = p[5]
	# deslocamento em espaço do desenho (x para frente = fwd)
	var dx := fwd * (reach * a_lunge - 22.0 * a_wind) - fwd * (14.0 + 10.0 * a_hurt) * a_kb - fwd * 6.0 * a_recoil
	var lift := sin(PI * a_lunge) * arc + absf(sin(t * 5.5)) * 16.0 * a_cel
	var dy := dive * sin(PI * clampf(a_lunge, 0.0, 1.0))
	if a_flee > 0.0:
		dx += fwd * 900.0 * a_flee
		lift += absf(sin(_gait * 0.5)) * 14.0 * a_run
	var node_dx := dx * face * big
	# sombra no chão
	var sw: float = SHADOW_W.get(look, 60.0) * big * absf(squash.x)
	var fly := 0.55 if look == "corvo" else 1.0
	var sh := clampf(1.0 - (lift + maxf(0.0, -dy)) / 180.0, 0.35, 1.0) * fly
	draw_set_transform(Vector2(node_dx, 0), 0.0, Vector2.ONE)
	var sh_alpha := 0.32 * (1.0 - a_fall)
	draw_colored_polygon(_ell_pts(Vector2.ZERO, sw * sh, sw * 0.2 * sh, 0.0, 24), Color(0, 0, 0, sh_alpha))
	draw_colored_polygon(_ell_pts(Vector2.ZERO, sw * sh * 0.6, sw * 0.12 * sh, 0.0, 20), Color(0, 0, 0, sh_alpha * 0.7))
	# transformação base: respiração ancorada nos pés, preparação, bote, queda
	var stretch := 1.0 + 0.16 * sin(PI * a_lunge)
	var sx := squash.x * big * (1.0 - 0.012 * breath) * (1.0 + 0.06 * a_ant) * stretch * (1.0 + 0.25 * a_fall)
	var sy := squash.y * big * (1.0 + 0.025 * breath) * (1.0 - 0.09 * a_ant) / stretch * (1.0 - 0.75 * a_fall)
	var shake := Vector2(sin(t * 53.0) * 1.8, cos(t * 41.0) * 0.8) * a_ant + Vector2(sin(t * 70.0) * 3.0, 0) * a_hurt * a_kb
	var lean := 0.07 * a_lunge - 0.1 * a_wind - 0.12 * a_hurt * a_kb + 0.04 * a_ant
	if look == "arch":
		lean += 0.04 + 0.03 * pull - 0.05 * a_cel
	lean += sin(t * 9.0) * 0.08 * a_dizzy
	var ang := lean * fwd * face
	_base_xf = Transform2D(ang, Vector2(sx * face, sy), 0.0, Vector2(node_dx, -lift * big + dy * big) + shake)
	_stack.clear()
	for ps in 2:
		_pass = ps
		_cur = _base_xf
		draw_set_transform_matrix(_cur)
		match look:
			"arch": _arch()
			"oren": _oren()
			"alvo": _alvo(false)
			"alvo2": _alvo(true)
			"coelho": _coelho()
			"raposa": _raposa()
			"corvo": _corvo()
			"javali": _javali(false)
			"javali_rei": _javali(true)
			"lobo": _lobo(false)
			"lobo_alfa": _lobo(true)
			"filhote": _filhote()
			_: _arch()
	_pass = 1
	_cur = _base_xf
	draw_set_transform_matrix(_cur)
	if a_dizzy > 0.01:
		_dizzy_stars()
	if look == "arch" or look == "lobo_alfa" or look == "javali_rei":
		_dust()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _dizzy_stars() -> void:
	var hp: Vector2 = HEAD.get(look, Vector2(0, -120))
	var c := hp + Vector2(0, -42)
	for i in 3:
		var a := t * 6.0 + TAU * i / 3.0
		var p := c + Vector2(cos(a) * 30.0, sin(a) * 9.0)
		var s := 7.0 * a_dizzy
		var pts := PackedVector2Array()
		for k in 10:
			var rr := s if k % 2 == 0 else s * 0.45
			var aa := -PI / 2.0 + TAU * k / 10.0 + t * 3.0
			pts.append(p + Vector2(cos(aa), sin(aa)) * rr)
		draw_colored_polygon(pts, Color("ffe26a"))


func _dust() -> void:
	# poeira nos pés quando corre (fuga do chefe, investida)
	var k := clampf(a_run + a_lunge, 0.0, 1.0) * clampf(_speed / 300.0 + a_flee + a_lunge, 0.0, 1.0)
	if k < 0.05:
		return
	for i in 5:
		var ph := fmod(t * 2.5 + i * 0.2, 1.0)
		var p := Vector2(-_fwd() * (20.0 + ph * 90.0), -6.0 - ph * 30.0 + i * 3.0)
		draw_circle(p, (8.0 + ph * 16.0) * k, Color(0.85, 0.78, 0.65, 0.35 * (1.0 - ph) * k))


# ======================================================================
# ARCH — capuz pontudo verde-musgo, arco maior que ele, aljava de bétula
# ======================================================================

func _arch() -> void:
	_ink = Color("16201a")
	var cloak := Color("2f5a3a")
	var cloak_l := Color("3f7a4c")
	var tunic := Color("4f7f45")
	var pants := Color("3b2b1c")
	var boot := Color("5e3d22")
	var skin := Color("e9c39b")
	var hair := Color("6b4423")
	var leather := Color("8a5a30")
	var sw := sin(t * 2.2 - 0.7)
	var c := a_cel
	var p := pull * (1.0 - c)
	if a_ant > 0.0 and p < 0.3 * a_ant:
		p = 0.3 * a_ant
	var gait_k := clampf(_speed / 350.0, 0.0, 1.0)
	# --- capa (atrás) com follow-through
	var tip := Vector2(-40.0 + sw * 4.0 - gait_k * 10.0 - a_lunge * 8.0, -96.0 + sw * 2.0 - a_power * 10.0)
	shape([Vector2(-18, -156), Vector2(8, -152), Vector2(-4, -110), Vector2(-20, -92), tip, Vector2(-34, -124)], cloak)
	# --- aljava de bétula
	_push(_rot_at(Vector2(-26, -132), -0.42))
	for i in 4:
		var ax := -26.0 - 7.5 + i * 5.0
		limb(Vector2(ax, -166), Vector2(ax, -186 - (i % 2) * 5), 2.5, Color("d9cdb4"))
	shape([Vector2(-37, -170), Vector2(-15, -170), Vector2(-17, -96), Vector2(-35, -96)], Color("e8e4d8"))
	for i in 4:
		dpoly([Vector2(-36, -158 + i * 17), Vector2(-28 + (i % 2) * 4, -158 + i * 17), Vector2(-29 + (i % 2) * 4, -155 + i * 17), Vector2(-36, -154 + i * 17)], Color("3a3a3a"))
	dpoly([Vector2(-38, -172), Vector2(-14, -172), Vector2(-14, -166), Vector2(-38, -166)], leather)
	for i in 4:
		var fx := -26.0 - 7.5 + i * 5.0
		var fy := -186.0 - (i % 2) * 5.0
		shape([Vector2(fx - 4, fy + 2), Vector2(fx, fy - 14), Vector2(fx + 4, fy + 2)], Color("e5484d"), false)
	_pop()
	# --- pernas e botas
	var s1 := _leg_swing(0.0)
	var s2 := _leg_swing(PI)
	var f_back := Vector2(-16, 0) + s1
	var f_front := Vector2(22, 0) + s2
	limb(Vector2(-6, -72), Vector2(-12, -38) + s1 * 0.5, 15.0, pants.darkened(0.2), 13.0)
	limb(Vector2(-12, -38) + s1 * 0.5, f_back + Vector2(0, -14), 13.0, pants.darkened(0.2), 12.0)
	shape(_at(f_back, [Vector2(-9, -22), Vector2(7, -22), Vector2(9, -9), Vector2(18, -6), Vector2(18, 0), Vector2(-10, 0)]), boot.darkened(0.15))
	limb(Vector2(10, -72), Vector2(20, -38) + s2 * 0.5, 15.0, pants, 13.0)
	limb(Vector2(20, -38) + s2 * 0.5, f_front + Vector2(0, -14), 13.0, pants, 12.0)
	shape(_at(f_front, [Vector2(-9, -22), Vector2(7, -22), Vector2(9, -9), Vector2(18, -6), Vector2(18, 0), Vector2(-10, 0)]), boot)
	dline(f_front + Vector2(-9, -16), f_front + Vector2(8, -16), boot.lightened(0.25), 2.0)
	# --- tronco (túnica), cinto, alça da aljava
	shape([Vector2(-20, -152), Vector2(16, -154), Vector2(23, -112), Vector2(29, -62), Vector2(-25, -60), Vector2(-25, -112)], tunic)
	dpoly([Vector2(-26, -88), Vector2(26, -90), Vector2(27, -80), Vector2(-27, -78)], Color("6b4423"))
	dpoly([Vector2(4, -91), Vector2(13, -91), Vector2(13, -78), Vector2(4, -78)], Color("c9a54a"))
	dpoly([Vector2(6, -88), Vector2(11, -88), Vector2(11, -81), Vector2(6, -81)], Color("6b4423"))
	dline(Vector2(12, -150), Vector2(-20, -90), leather.darkened(0.2), 6.0)
	dline(Vector2(12, -151), Vector2(-20, -91), leather, 3.0)
	# --- braço do arco e o arco
	var G0 := Vector2(66, -142)
	var Gc := Vector2(44, -226)
	var G := G0.lerp(Gc, c)
	var Sf := Vector2(8, -142)
	var Ef := Sf.lerp(G, 0.5) + Vector2(0, 4).lerp(Vector2(14, 4), c)
	limb(Sf, Ef, 14.0, tunic, 12.0)
	limb(Ef, G, 12.0, tunic, 11.0)
	var fa := Ef.lerp(G, 0.35)
	limb(fa, Ef.lerp(G, 0.85), 13.0, leather, 12.0)
	var bow_rot := lerpf(0.0, -0.55, c) + sin(t * 55.0) * 0.05 * a_twang
	_push(_rot_at(G, bow_rot))
	_bow(G, p)
	_pop()
	dot(G, 7.0, skin)
	if _pass == 0:
		draw_circle(G, 7.0 + OW, _ink)
	# --- capuz caído sobre os ombros (capinha)
	shape([Vector2(-26, -164), Vector2(22, -162), Vector2(32, -136), Vector2(6, -126), Vector2(-14, -130), Vector2(-32, -138)], cloak)
	dline(Vector2(-20, -138), Vector2(26, -140), cloak.darkened(0.35), 2.0)
	# --- cabeça
	var H: Vector2 = HEAD["arch"] + Vector2(0, sin(t * 2.2 - 0.3) * 0.8)
	var tip_sw := sin(t * 2.2 - 1.1) * 4.0 - gait_k * 6.0
	shape(_at(H, [Vector2(-18, -28), Vector2(-56 + tip_sw, -48 - a_power * 6.0), Vector2(-34, -2)]), cloak)
	blob(H + Vector2(-8, -2), 32, 31, cloak)
	blob(H + Vector2(6, 2), 24, 24, skin)
	# bochecha e sardas
	dell(H + Vector2(8, 10), 6, 3.5, Color(0.95, 0.5, 0.45, 0.35))
	dell(H + Vector2(26, 9), 4, 2.5, Color(0.95, 0.5, 0.45, 0.3))
	for f in [Vector2(14, 6), Vector2(19, 9), Vector2(24, 5), Vector2(11, 10)]:
		dot(H + f, 1.3, Color("b97a52"))
	# olhos (3/4)
	eye(H + Vector2(9, -2), 5.0, Color("6a4424"), 0.0, true)
	eye(H + Vector2(25, -2), 4.2, Color("6a4424"), 0.0, true)
	# sobrancelhas: determinação ao mirar, preocupação com mood baixo
	var brow_in := 2.0 * p + 3.0 * a_ant - 3.0 * clampf(-mood, 0.0, 1.0)
	dline(H + Vector2(1, -13), H + Vector2(13, -13 + brow_in * 0.6), hair.darkened(0.2), 3.0)
	dline(H + Vector2(20, -12 + brow_in * 0.6), H + Vector2(30, -12), hair.darkened(0.2), 2.6)
	# nariz e boca
	dell(H + Vector2(30, 4), 3.5, 3.0, skin.darkened(0.15))
	var smile := clampf(mood + c, -1.0, 1.0)
	if a_hurt > 0.35:
		dell(H + Vector2(20, 14), 4, 5, Color("6a2a22"))
	elif smile > 0.3:
		if _pass == 1:
			draw_colored_polygon(PackedVector2Array([H + Vector2(12, 11), H + Vector2(28, 11), H + Vector2(25, 17), H + Vector2(15, 17)]), Color("7a2e26"))
			draw_line(H + Vector2(13, 11.5), H + Vector2(27, 11.5), Color.WHITE, 2.0)
	elif smile < -0.3:
		darc(H + Vector2(20, 20), 6, -PI * 0.85, -PI * 0.15, Color("7a3a2a"), 2.0)
	else:
		dline(H + Vector2(15, 14), H + Vector2(25, 13 - p * 0.5), Color("8a4a36"), 2.2)
	# borda do capuz + franja rebelde
	shape(_at(H, [Vector2(-16, -26), Vector2(8, -32), Vector2(30, -24), Vector2(36, -8), Vector2(26, -18), Vector2(6, -21), Vector2(-14, -14)]), cloak_l)
	var fr := sin(t * 2.2 - 0.9) * 1.5
	for b in [[2.0, 10.0], [11.0, 9.0], [20.0, 8.0]]:
		var bx: float = b[0]
		var bl: float = b[1]
		shape(_at(H, [Vector2(bx - 3, -21), Vector2(bx + 3 + fr, -21 + bl), Vector2(bx + 8, -20)]), hair)
	# --- braço da corda (por cima de tudo)
	var Sb := Vector2(-6, -144)
	var N := _nock(G0, p)
	var Hc := Vector2(-18, -214)
	var rest := Vector2(30, -104) + Vector2(0, sin(t * 2.2 - 0.5) * 1.5)
	var draw_k := clampf(p * 4.0, 0.0, 1.0)
	var hand := rest.lerp(N, draw_k).lerp(Hc, c)
	var E0 := Vector2(4, -114).lerp(Vector2(16, -128), draw_k).lerp(Vector2(-34, -138), p)
	var E := E0.lerp(Vector2(-30, -182), c)
	limb(Sb, E, 14.0, tunic.darkened(0.06), 12.0)
	limb(E, hand, 12.0, tunic.darkened(0.06), 11.0)
	blob(hand, 7.5, 7.0, skin, 0.0, false)
	# brilho do Disparo Certeiro
	if a_power > 0.01 and _pass == 1:
		var tipp := N + Vector2(94, 0)
		var pu := 0.7 + 0.3 * sin(t * 20.0)
		draw_circle(tipp, 26.0 * a_power * pu, Color(1, 0.85, 0.4, 0.25 * a_power))
		draw_circle(tipp, 13.0 * a_power, Color(1, 0.95, 0.7, 0.6 * a_power))
		for i in 4:
			var a := t * 7.0 + TAU * i / 4.0
			_crystal(tipp + Vector2(cos(a), sin(a)) * 22.0 * a_power, 4.0 * a_power, a_power)


func _bow_pt(G: Vector2, p: float, s: float) -> Vector2:
	var L := 118.0 * (1.0 - 0.06 * p)
	var bend := 24.0 + 18.0 * p
	var x := G.x - bend * s * s
	var a := absf(s)
	if a > 0.82:
		x += (a - 0.82) * 50.0
	return Vector2(x, G.y + s * L)


func _nock(G: Vector2, p: float) -> Vector2:
	var tipx := _bow_pt(G, p, 1.0).x
	return Vector2(lerpf(tipx, -14.0, p), G.y)


func _bow(G: Vector2, p: float) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		pts.append(_bow_pt(G, p, -1.0 + i * 0.1))
	var T1 := pts[0]
	var T2 := pts[20]
	var N := _nock(G, p)
	if _pass == 0:
		draw_polyline(pts, _ink, 9.0 + OW * 2.0, true)
		return
	# corda (com vibração depois de soltar)
	var mid := N
	if p < 0.05:
		mid = Vector2(T1.x + sin(t * 70.0) * 8.0 * a_twang, G.y)
	draw_line(T1, mid, Color(0.1, 0.08, 0.06, 0.6), 3.4, true)
	draw_line(mid, T2, Color(0.1, 0.08, 0.06, 0.6), 3.4, true)
	draw_line(T1, mid, Color("f1ead8"), 1.8, true)
	draw_line(mid, T2, Color("f1ead8"), 1.8, true)
	draw_polyline(pts, Color("5a3418"), 9.0, true)
	var hl := PackedVector2Array()
	for v in pts:
		hl.append(v + Vector2(-1.5, 0))
	draw_polyline(hl, Color("b07a3e"), 3.5, true)
	draw_circle(T1, 4.0, Color("3a2210"))
	draw_circle(T2, 4.0, Color("3a2210"))
	draw_rect(Rect2(G.x - 5, G.y - 12, 9, 24), Color("6b4423"))
	draw_line(Vector2(G.x - 5, G.y - 6), Vector2(G.x + 4, G.y - 6), Color("8a5a30"), 2.0)
	draw_line(Vector2(G.x - 5, G.y + 4), Vector2(G.x + 4, G.y + 4), Color("8a5a30"), 2.0)
	# flecha encaixada
	if p > 0.03:
		var tipx := N.x + 96.0
		var shaft := Color("8a5a30").lerp(Color("ffe08a"), a_power)
		draw_line(N, Vector2(tipx - 10, N.y), Color(0.1, 0.07, 0.05), 5.5, true)
		draw_line(N, Vector2(tipx - 10, N.y), shaft, 3.5, true)
		var hp := PackedVector2Array([Vector2(tipx + 6, N.y), Vector2(tipx - 12, N.y - 7), Vector2(tipx - 8, N.y), Vector2(tipx - 12, N.y + 7)])
		draw_colored_polygon(hp, Color("2a2a30"))
		var hp2 := PackedVector2Array([Vector2(tipx + 3, N.y), Vector2(tipx - 9, N.y - 4.5), Vector2(tipx - 6, N.y), Vector2(tipx - 9, N.y + 4.5)])
		draw_colored_polygon(hp2, Color("dfe4ea").lerp(Color("fff2c0"), a_power))
		var fc := Color("e5484d").lerp(Color("ffcf5a"), a_power)
		draw_colored_polygon(PackedVector2Array([N + Vector2(2, 0), N + Vector2(16, -1), N + Vector2(8, -9)]), fc)
		draw_colored_polygon(PackedVector2Array([N + Vector2(2, 0), N + Vector2(16, 1), N + Vector2(8, 9)]), fc.darkened(0.25))


# ======================================================================
# MESTRE OREN — alto, ombros largos, capuz largo, barba em triângulo, arco de teixo
# ======================================================================

func _oren() -> void:
	_ink = Color("1a1c14")
	var cloak := Color("4a5a3a")
	var cloak_l := Color("5f7049")
	var tunic := Color("5a4a36")
	var skin := Color("d9b08c")
	var beard := Color("c9c4b8")
	var pants := Color("3a3024")
	var sw := sin(t * 1.8 - 0.7)
	var c := a_cel
	var p := pull
	# capa longa atrás
	shape([Vector2(-26, -186), Vector2(14, -184), Vector2(4, -120), Vector2(-14, -40), Vector2(-46 + sw * 4.0, -34), Vector2(-50 + sw * 3.0, -80), Vector2(-40, -150)], cloak.darkened(0.12))
	# arco longo de teixo (como cajado ao lado quando parado)
	var G := Vector2(76, -150)
	var standing := 1.0 - clampf(p * 3.0 + a_ant, 0.0, 1.0)
	_push(_rot_at(G, 0.0))
	if standing > 0.5:
		var pts := PackedVector2Array()
		for i in 21:
			var s := -1.0 + i * 0.1
			pts.append(Vector2(G.x - 10.0 * s * s, G.y + s * 140.0 + 0.0))
		if _pass == 0:
			draw_polyline(pts, _ink, 8.0 + OW * 2.0, true)
		else:
			draw_line(pts[0], pts[20], Color("d8d0bc"), 1.6, true)
			draw_polyline(pts, Color("2e1d12"), 8.0, true)
			var hl := PackedVector2Array()
			for v in pts:
				hl.append(v + Vector2(-1.5, 0))
			draw_polyline(hl, Color("5a3a24"), 2.5, true)
	else:
		_bow(G, p)
	_pop()
	# pernas
	limb(Vector2(-10, -84), Vector2(-14, -10), 17.0, pants.darkened(0.2), 14.0)
	limb(Vector2(14, -84), Vector2(18, -10), 17.0, pants, 14.0)
	shape([Vector2(-26, -20), Vector2(-2, -20), Vector2(4, 0), Vector2(-28, 0)], Color("3a2818"))
	shape([Vector2(6, -20), Vector2(30, -20), Vector2(40, 0), Vector2(4, 0)], Color("4a3220"))
	# tronco largo e um pouco curvado
	shape([Vector2(-30, -184), Vector2(26, -186), Vector2(34, -130), Vector2(32, -70), Vector2(-30, -68), Vector2(-34, -130)], tunic)
	dpoly([Vector2(-31, -104), Vector2(33, -106), Vector2(33, -96), Vector2(-31, -94)], Color("3a2818"))
	dpoly([Vector2(-6, -107), Vector2(6, -107), Vector2(6, -93), Vector2(-6, -93)], Color("9a8a5a"))
	# braço com o arco
	var Sf := Vector2(16, -172)
	limb(Sf, Vector2(40, -140), 18.0, cloak_l, 15.0)
	limb(Vector2(40, -140), G + Vector2(-4, 4), 15.0, cloak_l, 14.0)
	blob(G + Vector2(-2, 2), 9.0, 9.0, skin, 0.0, false)
	# capa curta sobre os ombros e capuz largo
	shape([Vector2(-40, -196), Vector2(34, -194), Vector2(44, -150), Vector2(10, -136), Vector2(-20, -140), Vector2(-46, -152)], cloak)
	dline(Vector2(-36, -150), Vector2(40, -152), cloak.darkened(0.3), 2.0)
	var H: Vector2 = HEAD["oren"] + Vector2(0, sin(t * 1.8 - 0.3) * 0.8)
	blob(H + Vector2(-12, -2), 38, 34, cloak)
	shape(_at(H, [Vector2(-44, -8), Vector2(-62 + sw * 3.0, 24), Vector2(-30, 14)]), cloak.darkened(0.05))
	blob(H + Vector2(6, 2), 25, 26, skin)
	# barba em triângulo
	shape(_at(H, [Vector2(-14, 4), Vector2(26, 2), Vector2(32, 16), Vector2(10 + sw * 1.5, 56), Vector2(-8, 22)]), beard)
	for i in 4:
		dline(H + Vector2(-2 + i * 7, 16), H + Vector2(4 + i * 4, 40 - i * 4), beard.darkened(0.22), 1.5)
	# bigode
	shape(_at(H, [Vector2(10, 8), Vector2(34, 6), Vector2(36, 14), Vector2(22, 12), Vector2(12, 16)]), beard.lightened(0.05))
	# nariz grande
	blob(H + Vector2(30, 0), 6.0, 7.0, skin.darkened(0.08))
	# olhos estreitos e sobrancelhas grossas
	if _pass == 1:
		if _closed() and a_hurt <= 0.35:
			draw_line(H + Vector2(6, -6), H + Vector2(16, -6), _ink, 2.5, true)
		else:
			draw_line(H + Vector2(5, -6), H + Vector2(17, -6), _ink, 3.0, true)
			draw_circle(H + Vector2(12 + _look.x * 1.5, -5.5), 2.6, Color("3a3020"))
			draw_circle(H + Vector2(11 + _look.x * 1.5, -6.5), 0.9, Color.WHITE)
		draw_line(H + Vector2(26, -6), H + Vector2(32, -6), _ink, 2.6, true)
	shape(_at(H, [Vector2(0, -16), Vector2(20, -18), Vector2(22, -12), Vector2(2, -10)]), beard.darkened(0.08), false)
	shape(_at(H, [Vector2(24, -16), Vector2(34, -15), Vector2(34, -11), Vector2(25, -11)]), beard.darkened(0.08), false)
	# cicatriz vertical sobre a sobrancelha esquerda
	dline(H + Vector2(12, -26), H + Vector2(10, -8), Color("a86a58"), 2.4)
	# borda do capuz e a pena cinzenta de ponta cortada
	shape(_at(H, [Vector2(-22, -28), Vector2(8, -36), Vector2(30, -28), Vector2(38, -8), Vector2(28, -22), Vector2(6, -26), Vector2(-20, -18)]), cloak_l)
	_push(_rot_at(H + Vector2(-26, -28), -0.6 + sin(t * 2.0 - 1.0) * 0.06))
	shape(_at(H + Vector2(-26, -28), [Vector2(-3, 0), Vector2(-6, -20), Vector2(-1, -34), Vector2(5, -32), Vector2(6, -14), Vector2(3, 0)]), Color("9a9a9e"))
	dline(H + Vector2(-26, -28), H + Vector2(-27, -60), Color("5a5a60"), 1.5)
	_pop()
	# braço livre
	limb(Vector2(-16, -172), Vector2(-24, -126), 17.0, cloak_l.darkened(0.08), 15.0)
	limb(Vector2(-24, -126), Vector2(-14 + c * 20.0, -96 - c * 70.0), 15.0, cloak_l.darkened(0.08), 13.0)
	blob(Vector2(-14 + c * 20.0, -94 - c * 70.0), 8.5, 8.0, skin, 0.0, false)


# ======================================================================
# ALVOS DE TREINO
# ======================================================================

func _alvo(swing: bool) -> void:
	_ink = Color("2a1a0e")
	var wood := Color("7a5030")
	var straw := Color("d8b35a")
	if swing:
		# cavalete em A com trave
		limb(Vector2(-78, 0), Vector2(-66, -236), 12.0, wood.darkened(0.15), 10.0)
		limb(Vector2(78, 0), Vector2(66, -236), 12.0, wood.darkened(0.15), 10.0)
		limb(Vector2(-54, 0), Vector2(-66, -236), 12.0, wood, 10.0)
		limb(Vector2(54, 0), Vector2(66, -236), 12.0, wood, 10.0)
		shape([Vector2(-86, -246), Vector2(86, -246), Vector2(86, -232), Vector2(-86, -232)], wood)
		dline(Vector2(-80, -240), Vector2(80, -240), wood.lightened(0.2), 2.0)
		var sway := sin(t * 2.4) * 0.16 + _wobble * 0.6
		_push(_rot_at(Vector2(0, -232), sway))
		if _pass == 1:
			draw_line(Vector2(-22, -232), Vector2(-30, -168), Color("cbb98a"), 3.0, true)
			draw_line(Vector2(22, -232), Vector2(30, -168), Color("cbb98a"), 3.0, true)
		_target(Vector2(0, -122), 56.0)
		_pop()
		return
	var wob := _wobble * 0.5 + sin(t * 1.3) * 0.01
	# fardo de palha na base
	shape([Vector2(-56, 0), Vector2(56, 0), Vector2(50, -34), Vector2(-50, -34)], straw)
	for i in 9:
		var x := -46.0 + i * 11.5
		dline(Vector2(x, -2), Vector2(x + 4, -30), Color("b8923f"), 2.0)
	dpoly([Vector2(-53, -20), Vector2(53, -20), Vector2(52, -14), Vector2(-54, -14)], Color("8a5a30"))
	for i in 7:
		var x := -50.0 + i * 16.0
		dline(Vector2(x, -34), Vector2(x - 4 + (i % 2) * 8, -42), Color("e8c870"), 2.0)
	_push(_rot_at(Vector2(0, -30), wob))
	limb(Vector2(0, -30), Vector2(0, -150), 16.0, wood, 14.0)
	dline(Vector2(-3, -60), Vector2(-3, -120), wood.darkened(0.25), 1.5)
	_target(Vector2(0, -160), 64.0)
	_pop()


func _target(c: Vector2, r: float) -> void:
	# anel de palha com fiapos
	if _pass == 0:
		draw_circle(c, r + OW + 6.0, _ink)
		return
	for i in 22:
		var a := TAU * i / 22.0 + 0.1
		var d := Vector2(cos(a), sin(a))
		draw_colored_polygon(PackedVector2Array([c + d.rotated(-0.09) * (r + 1), c + d * (r + 9.0 + (i % 3) * 2.0), c + d.rotated(0.09) * (r + 1)]), Color("c9a24a"))
	draw_circle(c, r + 4.0, Color("b8923f"))
	draw_circle(c, r, Color("d8b35a"))
	var rings := [[0.86, Color("e5484d")], [0.68, Color("f5ecd7")], [0.5, Color("e5484d")], [0.32, Color("f5ecd7")], [0.16, Color("f2c037")]]
	for rg in rings:
		var k: float = rg[0]
		var col: Color = rg[1]
		draw_circle(c, r * k, col.darkened(0.12))
		draw_circle(c + Vector2(-r * 0.02, -r * 0.03), r * k * 0.95, col)
	draw_arc(c, r * 0.9, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.35), 4.0, true)
	# flechas que já acertaram ficam espetadas
	for s in _stuck:
		var sp: Vector2 = c + s * (r / 64.0)
		draw_line(sp, sp + Vector2(-34, -6), Color("2a1d12"), 5.0, true)
		draw_line(sp, sp + Vector2(-34, -6), Color("8a5a30"), 3.0, true)
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-34, -6), sp + Vector2(-46, -15), sp + Vector2(-42, -6)]), Color("e5484d"))
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-34, -6), sp + Vector2(-46, 1), sp + Vector2(-42, -6)]), Color("b8383d"))
		draw_circle(sp, 3.0, Color("3a2a1a"))


# ======================================================================
# COELHO ARISCO — círculos, orelhas enormes em V, rabinho branco
# ======================================================================

func _coelho() -> void:
	_ink = Color("2a2016")
	var fur := Color("b9a48c")
	var fur_d := fur.darkened(0.22)
	var belly := Color("ece1cf")
	var pink := Color("e3a0a0")
	var tw := sin(t * 3.1 - 0.6)
	var twitch := maxf(0.0, sin(t * 7.0)) * maxf(0.0, sin(t * 0.9)) * 0.12
	var ant := a_ant
	# orelha de trás
	var ear_back := -0.15 + tw * 0.05 + 0.9 * ant + 0.5 * a_hurt + 0.6 * a_lunge
	_push(_rot_at(Vector2(-30, -118), ear_back))
	blob(Vector2(-26, -160), 11, 38, fur_d, 0.12)
	_pop()
	# rabinho e corpo
	blob(Vector2(58, -56), 15, 14, Color("f6f1e8"))
	var s1 := _leg_swing(0.0)
	blob(Vector2(32, -8) + s1 * 0.6, 28, 9, fur_d)
	blob(Vector2(4, -50), 52, 40, fur)
	blob(Vector2(30, -44), 32, 32, fur)
	dell(Vector2(-14, -36), 22, 18, belly)
	# pata da frente
	var s2 := _leg_swing(PI)
	blob(Vector2(-26, -8) + s2 * 0.5, 11, 9, fur)
	blob(Vector2(-6, -8) + s2 * 0.4, 11, 9, fur_d)
	# cabeça (grande)
	var hp: Vector2 = HEAD["coelho"]
	var nod := sin(t * 2.2 - 0.3) * 0.03 - 0.1 * ant + 0.15 * a_hurt
	_push(_rot_at(hp + Vector2(16, 20), nod))
	blob(hp, 34, 30, fur)
	blob(hp + Vector2(-20, 12), 16, 13, belly)
	# bochecha fofa
	shape(_at(hp, [Vector2(4, 18), Vector2(20, 30), Vector2(10, 30), Vector2(14, 38), Vector2(-4, 30)]), fur)
	# orelha da frente (V)
	var ear_f := -0.32 - tw * 0.06 - twitch + 0.95 * ant + 0.5 * a_hurt + 0.6 * a_lunge
	_push(_rot_at(hp + Vector2(-6, -22), ear_f))
	blob(hp + Vector2(-10, -64), 13, 42, fur, 0.08)
	dell(hp + Vector2(-11, -62), 6, 30, pink, 0.08)
	_frost_marks([hp + Vector2(-12, -96), hp + Vector2(-6, -84)], frost)
	_pop()
	eye(hp + Vector2(-12, -6), 9.5, Color("2a1c14"))
	# nariz que mexe e dentinhos
	var nz := sin(t * 14.0) * 1.2 * (0.4 + ant)
	dell(hp + Vector2(-34, 6 + nz * 0.3), 5, 4, Color("e38a9a"))
	dline(hp + Vector2(-33, 9), hp + Vector2(-30, 15), _ink, 1.6)
	var teeth := clampf(ant + a_jaw, 0.0, 1.0)
	if teeth > 0.05:
		dpoly(_at(hp, [Vector2(-34, 15), Vector2(-26, 15), Vector2(-27, 15 + 9 * teeth), Vector2(-33, 15 + 9 * teeth)]), Color.WHITE)
		dline(hp + Vector2(-30, 15), hp + Vector2(-30, 15 + 9 * teeth), Color(0.6, 0.6, 0.6), 1.0)
	for k in 2:
		dline(hp + Vector2(-34, 8 + k * 4), hp + Vector2(-56, 4 + k * 8), Color(1, 1, 1, 0.55), 1.0)
	_pop()
	_frost_marks([Vector2(10, -86), Vector2(40, -72), Vector2(-10, -80), Vector2(54, -46)], frost)


# ======================================================================
# RAPOSA LADINA — triângulos, focinho fino, cauda volumosa em S
# ======================================================================

func _raposa() -> void:
	_ink = Color("2a160a")
	var o := Color("d9732a")
	var od := o.darkened(0.25)
	var cream := Color("f5ecd7")
	var sock := Color("2a1d12")
	var sw := sin(t * 2.4 - 0.9)
	var ant := a_ant
	# cauda em S (follow-through) — eriça na preparação
	var bush := 1.0 + 0.25 * ant + 0.2 * a_hurt
	var tip := Vector2(150 + sw * 10.0, -150 + sw * 6.0 - 20.0 * ant)
	var tail := _tube(Vector2(52, -74), Vector2(110, -60), Vector2(98, -140 + sw * 4.0), tip, 18.0 * bush, 42.0 * bush, 8.0)
	shape(tail, o)
	var tip_pts := _tube(_bez(Vector2(52, -74), Vector2(110, -60), Vector2(98, -140 + sw * 4.0), tip, 0.78), Vector2(122 + sw * 8.0, -150), Vector2(136 + sw * 9.0, -152), tip, 30.0 * bush, 22.0 * bush, 6.0, 6)
	shape(tip_pts, cream, false)
	# pernas de trás e da frente com "meias" pretas
	var legs := [[Vector2(36, -60), PI * 0.5, od], [Vector2(-28, -56), PI * 1.5, od], [Vector2(52, -58), 0.0, o], [Vector2(-12, -56), PI, o]]
	for lg in legs:
		var hip: Vector2 = lg[0]
		var ph: float = lg[1]
		var col: Color = lg[2]
		var sv := _leg_swing(ph)
		var foot := Vector2(hip.x - 4.0, -4.0) + sv
		limb(hip, hip.lerp(foot, 0.55), 12.0, col, 9.0)
		limb(hip.lerp(foot, 0.55), foot, 9.0, sock, 8.0)
		blob(foot + Vector2(-4, 0), 8.0, 5.0, sock)
	# corpo
	blob(Vector2(14, -70), 56, 28, o, -0.06)
	blob(Vector2(44, -68), 26, 26, o)
	dell(Vector2(-22, -56), 26, 16, cream, 0.2)
	# pescoço / cabeça
	var hp: Vector2 = HEAD["raposa"]
	var nod := sin(t * 2.4 - 0.4) * 0.04 - 0.16 * ant + 0.2 * a_hurt
	_push(_rot_at(Vector2(-30, -80), nod))
	shape([Vector2(-20, -94), Vector2(-46, -118), Vector2(-62, -90), Vector2(-34, -62)], o)
	# orelhas grandes
	var ear := 0.7 * ant + 0.4 * a_hurt
	_push(_rot_at(hp + Vector2(4, -18), ear))
	shape(_at(hp, [Vector2(-2, -18), Vector2(8, -66), Vector2(22, -14)]), od)
	dpoly(_at(hp, [Vector2(5, -22), Vector2(9, -50), Vector2(16, -20)]), Color("3a1a0a"))
	_pop()
	blob(hp, 30, 25, o)
	_push(_rot_at(hp + Vector2(-16, -18), ear))
	shape(_at(hp, [Vector2(-24, -14), Vector2(-20, -68), Vector2(-2, -20)]), o)
	dpoly(_at(hp, [Vector2(-18, -20), Vector2(-17, -56), Vector2(-8, -22)]), Color("3a1a0a"))
	dpoly(_at(hp, [Vector2(-21, -54), Vector2(-20, -68), Vector2(-13, -52)]), sock)
	_pop()
	# focinho fino
	shape(_at(hp, [Vector2(-14, -10), Vector2(-62, 8), Vector2(-60, 14), Vector2(-14, 16)]), o)
	# bochecha creme
	shape(_at(hp, [Vector2(-10, 4), Vector2(-60, 14), Vector2(-36, 20), Vector2(-6, 24), Vector2(4, 14)]), cream, false)
	# mandíbula
	if a_jaw > 0.05 or ant > 0.05:
		var j := clampf(a_jaw + ant * 0.4, 0.0, 1.0)
		dpoly(_at(hp, [Vector2(-56, 14), Vector2(-20, 16), Vector2(-50, 14 + 14 * j)]), Color("5a1a14"))
		for k in 3:
			dpoly(_at(hp, [Vector2(-52 + k * 9, 14), Vector2(-48 + k * 9, 14), Vector2(-50 + k * 9, 19)]), Color.WHITE)
	dell(hp + Vector2(-62, 9), 5.5, 4.5, Color("1a1210"))
	dot(hp + Vector2(-63, 7), 1.5, Color(1, 1, 1, 0.7))
	# olho amendoado e esperto
	eye(hp + Vector2(-16, -6), 7.0, Color("f0b020"), 0.0, false, o)
	_pop()
	_frost_marks([Vector2(10, -96), Vector2(40, -90), Vector2(-14, -88), Vector2(130, -150), Vector2(98, -116)], frost)


# ======================================================================
# CORVO LADRÃO — triângulos/losangos, asas em M, olho amarelo, moeda roubada
# ======================================================================

func _corvo() -> void:
	_ink = Color("0c0d12")
	var b := Color("2a2d38")
	var bl := Color("3c4458")
	var beak := Color("8a8670")
	var flap_speed := 9.0 + 6.0 * a_ant + 8.0 * a_flee
	var flap := sin(t * flap_speed)
	var hover := -128.0 + sin(t * 4.5 - 0.5) * 7.0 - 20.0 * a_ant
	var tilt := -0.08 + 0.25 * a_lunge - 0.1 * a_ant
	_push(_rot_at(Vector2(0, hover), tilt))
	var C := Vector2(0, hover)
	# asa de trás
	_push(_rot_at(C + Vector2(6, -14), -0.3 + flap * 0.55 - 0.3 * a_ant))
	_wing(C + Vector2(6, -14), b.darkened(0.25), -1.0)
	_pop()
	# cauda em leque
	shape(_at(C, [Vector2(30, -6), Vector2(84, -18 + flap * 2.0), Vector2(90, -2), Vector2(84, 14), Vector2(30, 10)]), b)
	for k in 3:
		dline(C + Vector2(40, 2), C + Vector2(84, -12 + k * 12), bl, 1.6)
	# patas penduradas com a moeda
	var leg_sw := sin(t * 4.5 - 1.4) * 3.0
	limb(C + Vector2(-4, 22), C + Vector2(-8 + leg_sw, 46), 3.5, Color("4a4636"))
	limb(C + Vector2(10, 22), C + Vector2(8 + leg_sw, 46), 3.5, Color("4a4636"))
	if a_hurt < 0.3:
		blob(C + Vector2(0 + leg_sw, 52), 10, 10, Color("f2c037"))
		dline(C + Vector2(-3 + leg_sw, 48), C + Vector2(3 + leg_sw, 56), Color("b88a20"), 2.0)
	# corpo (losango arredondado)
	shape(_at(C, [Vector2(-38, -20), Vector2(0, -32), Vector2(40, -8), Vector2(36, 12), Vector2(0, 28), Vector2(-30, 14)]), b)
	dpoly(_at(C, [Vector2(-28, -18), Vector2(4, -28), Vector2(28, -12), Vector2(-4, -14)]), Color(bl, 0.8))
	# cabeça
	var H: Vector2 = HEAD["corvo"] + Vector2(0, hover + 128.0)
	var hb := sin(t * 3.0 - 0.2) * 0.05 + 0.2 * a_hurt
	_push(_rot_at(H + Vector2(16, 14), hb))
	blob(H, 26, 24, b)
	# penas eriçadas na nuca
	var ruff := 4.0 + 10.0 * a_ant + 6.0 * a_hurt
	shape(_at(H, [Vector2(6, -18), Vector2(20, -24 - ruff), Vector2(16, -12), Vector2(28, -16 - ruff * 0.7), Vector2(22, -4)]), b)
	# bico grosso (abre para grasnar)
	var j := clampf(a_jaw + a_ant * 0.7, 0.0, 1.0)
	shape(_at(H, [Vector2(-18, -6), Vector2(-58, 2 - 4 * j), Vector2(-18, 6)]), beak)
	shape(_at(H, [Vector2(-18, 6), Vector2(-50, 8 + 12 * j), Vector2(-16, 14)]), beak.darkened(0.15))
	dline(H + Vector2(-18, -3), H + Vector2(-48, 1 - 3 * j), Color(1, 1, 1, 0.25), 1.5)
	eye(H + Vector2(-6, -6), 6.5, Color("f2c037"))
	_pop()
	# asa da frente (em M)
	_push(_rot_at(C + Vector2(-2, -10), -0.15 + flap * 0.6 - 0.4 * a_ant))
	_wing(C + Vector2(-2, -10), b, 1.0)
	_pop()
	_frost_marks([C + Vector2(10, -24), C + Vector2(70, -6), C + Vector2(-20, -20)], frost)
	_pop()


func _wing(o: Vector2, col: Color, side: float) -> void:
	# asa angulosa com "dedos" de penas primárias
	var pts := [o + Vector2(-12, 6), o + Vector2(-6, -18), o + Vector2(26, -64), o + Vector2(70, -84), o + Vector2(96, -78)]
	pts.append(o + Vector2(90, -66))
	pts.append(o + Vector2(104, -58))
	pts.append(o + Vector2(92, -46))
	pts.append(o + Vector2(100, -36))
	pts.append(o + Vector2(82, -28))
	pts.append(o + Vector2(84, -16))
	pts.append(o + Vector2(54, -12))
	pts.append(o + Vector2(30, 8))
	shape(pts, col)
	dpoly([o + Vector2(-4, -12), o + Vector2(28, -56), o + Vector2(64, -72), o + Vector2(40, -40), o + Vector2(14, -8)], Color(col.lightened(0.18), 0.85))
	for k in 3:
		dline(o + Vector2(54 + k * 10, -38 - k * 6), o + Vector2(88 + k * 4, -36 - k * 14), col.darkened(0.4), 1.5)


# ======================================================================
# JAVALI / RASGA-RAIZ — bloco baixo e largo, crina eriçada, presas curvas
# ======================================================================

func _javali(king: bool) -> void:
	_ink = Color("140b06") if king else Color("1e130b")
	var b := Color("4a3020") if king else Color("6a4630")
	var bd := b.darkened(0.3)
	var snout := Color("b07868") if king else Color("c98a78")
	var tusk := Color("efe6d0")
	var sw := sin(t * 2.0 - 0.8)
	var ant := a_ant
	# patinha raspando o chão na preparação
	var paw := maxf(0.0, sin(t * 12.0)) * 12.0 * ant
	# rabinho
	var tl := _tube(Vector2(78, -84), Vector2(94, -92), Vector2(100, -74 + sw * 4.0), Vector2(92, -66 + sw * 6.0), 6.0, 5.0, 3.0, 6)
	shape(tl, bd)
	blob(Vector2(92, -64 + sw * 6.0), 6, 7, _ink.lightened(0.15), 0.0, false)
	# pernas grossas
	var legs := [[Vector2(52, -40), PI * 0.5, bd], [Vector2(-38, -40), PI * 1.5, bd], [Vector2(68, -40), 0.0, b], [Vector2(-22, -40), PI, b]]
	var i := 0
	for lg in legs:
		var hip: Vector2 = lg[0]
		var ph: float = lg[1]
		var col: Color = lg[2]
		var sv := _leg_swing(ph, 0.8)
		var foot := Vector2(hip.x - 2.0, -6.0) + sv
		if i == 3:
			foot += Vector2(paw * 0.8, -paw * 0.4)
		limb(hip, foot, 20.0, col, 16.0)
		shape(_at(foot, [Vector2(-10, -4), Vector2(9, -4), Vector2(10, 6), Vector2(-11, 6)]), Color("2a1a10"))
		i += 1
	# crina eriçada (serrote) — sobe com raiva
	var mane_h := 1.0 + 0.6 * ant + (0.35 if king else 0.0)
	for k in 9:
		var x := -44.0 + k * 13.0
		var base_y := -110.0 + absf(k - 3.0) * 2.6
		var hgt := (22.0 + 8.0 * sin(k * 1.7)) * mane_h * (1.0 - k * 0.06)
		var lean := 6.0 + sw * 2.0
		shape([Vector2(x - 8, base_y + 8), Vector2(x + lean, base_y - hgt), Vector2(x + 9, base_y + 8)], bd)
	# corpo em bloco
	shape([Vector2(-52, -110), Vector2(10, -122), Vector2(66, -112), Vector2(90, -86), Vector2(86, -46), Vector2(60, -30), Vector2(-40, -30), Vector2(-62, -58)], b)
	dpoly([Vector2(-30, -48), Vector2(60, -46), Vector2(50, -34), Vector2(-26, -34)], Color(b.lightened(0.15), 0.5))
	# pelagem: tracinhos
	for k in 6:
		dline(Vector2(-10 + k * 15, -96 + (k % 2) * 6), Vector2(-4 + k * 15, -86 + (k % 2) * 6), bd, 2.0)
	if king:
		for sc in [[Vector2(10, -90), Vector2(34, -64)], [Vector2(20, -96), Vector2(46, -70)], [Vector2(54, -94), Vector2(66, -70)]]:
			dline(sc[0], sc[1], Color("c26b5a"), 3.0)
	# cabeça em cunha baixa
	var hp: Vector2 = HEAD["javali"]
	var nod := sin(t * 2.0 - 0.3) * 0.03 + 0.1 * ant + 0.15 * a_hurt - 0.06 * a_lunge
	_push(_rot_at(hp + Vector2(28, -4), nod))
	# orelha de trás
	shape(_at(hp, [Vector2(10, -24), Vector2(26, -48), Vector2(28, -18)]), bd)
	shape(_at(hp, [Vector2(30, -28), Vector2(-14, -34), Vector2(-46, 18), Vector2(-28, 32), Vector2(24, 30), Vector2(38, 0)]), b)
	# focinho (disco rosado)
	blob(hp + Vector2(-44, 22), 14, 16, snout, 0.2)
	dell(hp + Vector2(-48, 18), 2.6, 4, Color("3a1a14"))
	dell(hp + Vector2(-40, 24), 2.6, 4, Color("3a1a14"))
	# presas curvas
	var tk := 1.0 if king else 0.0
	shape(_tube(hp + Vector2(-26, 30), hp + Vector2(-44, 38), hp + Vector2(-62 - 8 * tk, 26), hp + Vector2(-64 - 10 * tk, 4 - 18 * tk), 10.0 + 3 * tk, 7.0 + 2 * tk, 2.0, 10), tusk)
	if king:
		dpoly(_at(hp, [Vector2(-70, -10), Vector2(-78, -12), Vector2(-74, -4)]), Color("b8ad94"))
	# vapor do focinho (bufo)
	if ant > 0.05 and _pass == 1:
		for k in 3:
			var ph := fmod(t * 1.6 + k * 0.33, 1.0)
			draw_circle(hp + Vector2(-56 - ph * 40, 26 - ph * 20), (5 + ph * 10) * ant, Color(1, 1, 1, 0.35 * (1.0 - ph) * ant))
	# olho
	if king:
		# olho cego (leitoso) com cicatriz + olho vermelho brilhante
		eye(hp + Vector2(-8, -8), 6.5, Color("ff4b3a"), 1.0, false, b)
		dline(hp + Vector2(-2, -28), hp + Vector2(-16, 8), Color("c26b5a"), 3.0)
	else:
		eye(hp + Vector2(-8, -8), 7.0, Color("2a1810"), 0.0, false, b)
	# orelha da frente
	var ear := sin(t * 2.0 - 1.2) * 0.1 + 0.5 * ant
	_push(_rot_at(hp + Vector2(16, -26), ear))
	shape(_at(hp, [Vector2(4, -26), Vector2(22, -54), Vector2(26, -22)]), b)
	dpoly(_at(hp, [Vector2(10, -28), Vector2(20, -46), Vector2(22, -26)]), Color("8a5a48"))
	_pop()
	_pop()
	var fm := frost if not king else maxf(frost, 0.6)
	_frost_marks([Vector2(-30, -124), Vector2(2, -132), Vector2(30, -128), Vector2(-14, -116), Vector2(50, -112), Vector2(18, -112)], fm)


# ======================================================================
# LOBO JOVEM / LOBO ALFA "Olho-de-Brasa" — triângulos agressivos, dorso arqueado
# ======================================================================

func _lobo(alfa: bool) -> void:
	_ink = Color("0e0f13") if alfa else Color("1a1c22")
	var g := Color("4b4f5a") if alfa else Color("8a8f98")
	var gd := g.darkened(0.3)
	var light := Color("7d838f") if alfa else Color("c9ccd2")
	var eye_c := Color("ff4b3a") if alfa else Color("f2c037")
	var sw := sin(t * 2.3 - 0.9)
	var ant := a_ant
	# cauda baixa e cheia (sobe rígida na preparação)
	var tip := Vector2(122 + sw * 8.0, -40 + sw * 4.0).lerp(Vector2(142, -120), ant * 0.7)
	var tail := _tube(Vector2(62, -100), Vector2(92, -104), Vector2(112, -76).lerp(Vector2(126, -120), ant * 0.6), tip, 14.0, 26.0, 6.0)
	shape(tail, g)
	shape(_tube(_bez(Vector2(62, -100), Vector2(92, -104), Vector2(112, -76).lerp(Vector2(126, -120), ant * 0.6), tip, 0.75), tip.lerp(Vector2(112, -76), 0.2), tip, tip, 20.0, 14.0, 5.0, 5), gd, false)
	# pernas (de trás longe, frente longe, depois as de perto)
	var hind := [[Vector2(46, -86), PI * 0.5, gd], [Vector2(62, -88), 0.0, g]]
	var front := [[Vector2(-36, -80), PI * 1.5, gd], [Vector2(-50, -80), PI, g]]
	_lobo_hind(hind[0], alfa)
	_lobo_front(front[0], alfa)
	# crina em serrote (Alfa) por trás do corpo
	if alfa:
		var mh := 1.0 + 0.5 * ant
		for k in 9:
			var x := -66.0 + k * 13.0
			var by := -128.0 + k * 3.2 + absf(k - 2.0) * 1.0
			var hh := (30.0 - k * 2.0) * mh
			shape([Vector2(x - 9, by + 14), Vector2(x + 8 + sw * 2.0, by - hh), Vector2(x + 10, by + 14)], gd)
	else:
		for k in 4:
			var x := -46.0 + k * 12.0
			shape([Vector2(x - 6, -112 + k * 2), Vector2(x + 6, -124 + k * 2 - 10.0 * ant), Vector2(x + 8, -110 + k * 2)], g)
	# corpo: peito fundo, cintura fina, quadril
	var chest_r := Vector2(46, 40) if alfa else Vector2(40, 34)
	var waist := 22.0 if alfa else 17.0
	blob(Vector2(56, -92), 28, 26, g)
	shape([Vector2(-30, -116), Vector2(56, -114), Vector2(60, -78), Vector2(20, -92 + waist), Vector2(-30, -60)], g)
	blob(Vector2(-34, -88), chest_r.x, chest_r.y, g)
	if not alfa:
		# costelas aparentes (fome)
		for k in 3:
			darc(Vector2(4 + k * 11, -78), 14, -PI * 0.75, -PI * 0.25, gd, 2.0)
	else:
		# queimadura de gelo no flanco (cristal rachado)
		if _pass == 1:
			var fc := Vector2(26, -96)
			var fpts := PackedVector2Array([fc + Vector2(-20, -8), fc + Vector2(-6, -18), fc + Vector2(14, -14), fc + Vector2(24, -2), fc + Vector2(16, 12), fc + Vector2(-2, 14), fc + Vector2(-18, 8)])
			draw_colored_polygon(fpts, Color(FROST_COL, 0.85))
			for cr in [[Vector2(-6, -2), Vector2(-18, -6)], [Vector2(-6, -2), Vector2(10, -12)], [Vector2(-6, -2), Vector2(4, 10)], [Vector2(10, -12), Vector2(20, -2)]]:
				draw_line(fc + cr[0], fc + cr[1], Color("7fb8e0"), 1.6, true)
			draw_circle(fc + Vector2(6, -6), 2.5 + sin(t * 3.0), Color.WHITE)
			_crystal(fc + Vector2(-14, -16), 5.0, 0.9)
			_crystal(fc + Vector2(20, 8), 4.0, 0.8)
	# pescoço com juba e peito claro
	shape([Vector2(-36, -118), Vector2(-10, -124), Vector2(-16, -90), Vector2(-60, -70), Vector2(-76, -96)], g)
	shape([Vector2(-72, -88), Vector2(-62, -50), Vector2(-56, -66), Vector2(-48, -46), Vector2(-42, -64), Vector2(-30, -50), Vector2(-30, -78), Vector2(-56, -98)], light, false)
	# pernas de perto
	_lobo_hind(hind[1], alfa)
	_lobo_front(front[1], alfa)
	# cabeça baixa
	var hp: Vector2 = HEAD["lobo_alfa"] if alfa else HEAD["lobo"]
	var nod := sin(t * 2.3 - 0.3) * 0.03 + 0.12 * ant + 0.2 * a_hurt - 0.1 * a_lunge
	var hs := 1.18
	_push(Transform2D(0.0, Vector2(hs, hs), 0.0, (hp + Vector2(30, 8)) * (1.0 - hs)) * _rot_at(hp + Vector2(30, 8), nod))
	# orelha de trás
	var ear := 0.8 * ant + 0.5 * a_hurt + sin(t * 1.1) * 0.04
	_push(_rot_at(hp + Vector2(18, -18), ear))
	shape(_at(hp, [Vector2(8, -18), Vector2(20, -58), Vector2(30, -14)]), gd)
	_pop()
	blob(hp + Vector2(8, 0), 30, 25, g)
	# focinho (maxila) e mandíbula que abre
	var j := clampf(a_jaw + 0.35 * ant + 0.3 * a_hurt, 0.0, 1.0)
	if j > 0.04:
		dpoly(_at(hp, [Vector2(-10, 10), Vector2(-52, 12), Vector2(-16, 22 + 14 * j)]), Color("4a1414"))
	_push(_rot_at(hp + Vector2(-8, 12), -j * 0.42))
	shape(_at(hp, [Vector2(-6, 8), Vector2(-48, 12), Vector2(-46, 20), Vector2(-10, 24)]), light)
	if j > 0.04:
		for k in 3:
			dpoly(_at(hp, [Vector2(-44 + k * 10, 12), Vector2(-38 + k * 10, 12), Vector2(-41 + k * 10, 6)]), Color.WHITE)
	_pop()
	shape(_at(hp, [Vector2(-4, -16), Vector2(-54, 0), Vector2(-58, 8), Vector2(-50, 14), Vector2(-4, 14)]), g)
	dpoly(_at(hp, [Vector2(-10, 6), Vector2(-50, 12), Vector2(-24, 16), Vector2(0, 16)]), light)
	if j > 0.04:
		dpoly(_at(hp, [Vector2(-50, 12), Vector2(-44, 12), Vector2(-46, 22 * j + 12)]), Color.WHITE)
		dpoly(_at(hp, [Vector2(-24, 14), Vector2(-18, 14), Vector2(-21, 14 + 12 * j)]), Color.WHITE)
	# focinho franzido no rosnado
	if ant > 0.1:
		for k in 2:
			dline(hp + Vector2(-28 + k * 8, -6), hp + Vector2(-22 + k * 8, -2), gd.darkened(0.2), 1.6)
	dell(hp + Vector2(-56, 4), 7, 5.5, Color("121212"))
	dot(hp + Vector2(-58, 2), 1.8, Color(1, 1, 1, 0.6))
	# bochecha clara
	shape(_at(hp, [Vector2(4, 6), Vector2(36, 10), Vector2(30, 22), Vector2(10, 24)]), light, false)
	# olho e sobrancelha angulosa
	var er := 7.0 if alfa else 6.5
	eye(hp + Vector2(-12, -6), er, eye_c, 1.0 if alfa else 0.0, false, g)
	dline(hp + Vector2(-26, -16 + 2.0 * ant), hp + Vector2(0, -12), gd.darkened(0.15), 3.0)
	if alfa:
		dline(hp + Vector2(-16, -26), hp + Vector2(-6, 8), Color("c26b5a"), 3.0)
	# orelha da frente
	_push(_rot_at(hp + Vector2(4, -18), ear))
	var ear_pts := [Vector2(-8, -16), Vector2(-4, -64), Vector2(18, -18)]
	if variant == 1:
		ear_pts = [Vector2(-8, -16), Vector2(-6, -44), Vector2(0, -40), Vector2(-2, -64), Vector2(18, -18)]
	shape(_at(hp, ear_pts), g)
	dpoly(_at(hp, [Vector2(-2, -20), Vector2(-2, -48), Vector2(10, -22)]), Color("6a5a5a") if alfa else Color("b9a0a0"))
	_pop()
	_pop()
	if not alfa:
		_frost_marks([Vector2(-50, -8), Vector2(56, -8), Vector2(-36, -12), Vector2(70, -10), Vector2(10, -116), Vector2(-20, -122)], frost)
	else:
		_frost_marks([Vector2(-60, -122), Vector2(-30, -130), Vector2(-50, -6), Vector2(66, -6)], maxf(frost, 0.5))


func _lobo_hind(d: Array, alfa: bool) -> void:
	var hip: Vector2 = d[0]
	var ph: float = d[1]
	var col: Color = d[2]
	var sv := _leg_swing(ph)
	var crouch := 10.0 * a_ant
	var knee := hip + Vector2(-12, 32 + crouch * 0.5)
	var hock := Vector2(hip.x + 10, -28 + crouch * 0.3) + sv * 0.5
	var paw := Vector2(hip.x + 2, -5) + sv
	var w := 26.0 if alfa else 22.0
	limb(hip + Vector2(0, -6), knee, w, col, 14.0)
	limb(knee, hock, 13.0, col, 10.0)
	limb(hock, paw, 10.0, col, 9.0)
	blob(paw + Vector2(-6, 1), 11, 6, col)


func _lobo_front(d: Array, alfa: bool) -> void:
	var sh: Vector2 = d[0]
	var ph: float = d[1]
	var col: Color = d[2]
	var sv := _leg_swing(ph)
	var crouch := 10.0 * a_ant
	var elbow := sh + Vector2(2, 38 + crouch * 0.3)
	var paw := Vector2(sh.x - 6, -5) + sv
	limb(sh, elbow, 20.0 if alfa else 16.0, col, 13.0)
	limb(elbow, paw, 12.0, col, 10.0)
	blob(paw + Vector2(-6, 1), 11, 6, col)


# ======================================================================
# FILHOTE — pequeno, fofo, orelhas grandes demais, olhos enormes, floco de geada
# ======================================================================

func _filhote() -> void:
	_ink = Color("262a32")
	var g := Color("c9ccd2")
	var gd := g.darkened(0.2)
	var cream := Color("f3ead8")
	var wag := sin(t * 9.0) * (0.35 + 0.3 * a_cel)
	var hop := absf(sin(t * 6.0)) * 6.0 * a_cel
	_push(Transform2D(0.0, Vector2(0, -hop)))
	# cauda abanando
	_push(_rot_at(Vector2(34, -36), wag))
	shape(_tube(Vector2(34, -36), Vector2(52, -40), Vector2(60, -58), Vector2(58, -76), 12.0, 16.0, 5.0, 8), g)
	_pop()
	# corpo sentado
	blob(Vector2(10, -34), 34, 30, g)
	blob(Vector2(28, -14), 20, 14, gd)
	dell(Vector2(-6, -32), 18, 20, cream)
	# patinhas
	blob(Vector2(-14, -6), 9, 7, g)
	blob(Vector2(2, -6), 9, 7, gd)
	# cabeça grande, inclinada de curiosidade
	var hp: Vector2 = HEAD["filhote"]
	var tilt := sin(t * 0.8) * 0.12 - 0.2 * a_hurt
	_push(_rot_at(hp + Vector2(8, 22), tilt))
	_push(_rot_at(hp + Vector2(14, -18), 0.15 + sin(t * 2.2 - 0.8) * 0.06 + 0.5 * a_hurt))
	shape(_at(hp, [Vector2(4, -22), Vector2(26, -74), Vector2(36, -12)]), gd)
	_pop()
	blob(hp, 38, 34, g)
	blob(hp + Vector2(-26, 14), 18, 13, cream)
	dell(hp + Vector2(-42, 8), 6, 5, Color("1e1e22"))
	dot(hp + Vector2(-44, 6), 1.6, Color(1, 1, 1, 0.7))
	darc(hp + Vector2(-34, 18), 5, 0.2, PI - 0.4, _ink, 1.8)
	eye(hp + Vector2(-14, -4), 11.0, Color("1a1612"))
	dell(hp + Vector2(-4, 12), 6, 3.5, Color(0.95, 0.55, 0.6, 0.3))
	_push(_rot_at(hp + Vector2(-10, -22), -0.1 - sin(t * 2.2 - 0.6) * 0.06 + 0.5 * a_hurt))
	shape(_at(hp, [Vector2(-26, -18), Vector2(-24, -80), Vector2(4, -26)]), g)
	dpoly(_at(hp, [Vector2(-20, -24), Vector2(-20, -64), Vector2(-4, -28)]), Color("e0b8b8"))
	# o floco de geada preso na orelha
	if _pass == 1:
		_crystal(hp + Vector2(-20, -62), 6.5, 0.9 + 0.1 * sin(t * 3.0))
	_pop()
	_pop()
	_pop()
