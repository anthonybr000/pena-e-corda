extends Node2D
## Cenários da batalha e da abertura: quatro camadas em 3D pré-renderizadas (céu, meio, chão, frente),
## nuvens ou névoa andando, e partículas de ambiente (folhas, vaga-lumes, neve). A geada avança com a
## campanha: esfria o chão e o meio e troca folhas por neve.
## API: fit(chão na tela, centro do tabuleiro) antes de setup(região). frost: 0..1 (-1 = pela fase).

const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")
const LARG := 1000.0          # largura das camadas
const LINHA := 900.0          # y da linha do chão nas camadas
const ALT := 1080.0
const FROST := Color("cfeaff")
## cor do alto do céu e da borda de baixo do chão, por região (continuam a imagem para fora)
const TOPO := [Color("3190e6"), Color("4b8dd1"), Color("17123d"), Color("3f7051"), Color("2c86e0"), Color("5c79c8"), Color("4b6d69"), Color("248dde")]
const BASE := [Color("357a33"), Color("6f6429"), Color("1f3d5c"), Color("1d4a2c"), Color("4f8636"), Color("7a5230"), Color("2f4630"), Color("c9a970")]
## névoa ou nuvens andando: cor e altura acima do chão
const NEVOA := [Color(1, 1, 1, 0.5), Color(1, 0.90, 0.76, 0.34), Color(0.62, 0.64, 0.92, 0.26), Color(0.78, 1.0, 0.72, 0.26), Color(1, 1, 1, 0.45), Color(1, 0.86, 0.72, 0.30), Color(0.86, 0.95, 0.82, 0.42), Color(1, 1, 1, 0.40)]
const NEVOA_Y := [560.0, 250.0, 250.0, 210.0, 560.0, 300.0, 190.0, 560.0]
## partículas: cor da folha e quantos vaga-lumes (0..1)
const FOLHA := [Color("9ad86a"), Color("f0a93a"), Color("9ad86a"), Color("7fcf6a"), Color("f0d060"), Color("e8963a"), Color("8fae5a"), Color("fff2d0")]
const VAGA := [0.0, 0.0, 0.35, 0.45, 0.0, 0.0, 0.8, 0.0]

var region := 0
var t := 0.0
var frost := -1.0
var chao_y := 780.0
var amb: Array = []
var arng := RandomNumberGenerator.new()
var fundo: Node2D
var ar: Node2D
var frente: Node2D


func fit(ground: float, _board_center: Vector2) -> void:
	chao_y = ground


func setup(r: int) -> void:
	region = clampi(r, 0, TOPO.size() - 1)
	if frost < 0.0:
		frost = _auto_frost()
	fundo = Node2D.new()
	add_child(fundo)
	fundo.draw.connect(_draw_fundo)
	ar = Node2D.new()
	add_child(ar)
	ar.draw.connect(_draw_ar)
	frente = Node2D.new()
	add_child(frente)
	frente.draw.connect(_draw_frente)
	for i in int(26 * GameData.fx_mult()):
		amb.append(_new_amb(true))


func _auto_frost() -> float:
	var stage_n := 0
	var p := get_parent()
	var b = p.get_parent() if p != null else null
	if b != null and "st" in b and "n" in b:
		stage_n = int(b.get("n"))
	match region:
		0:
			return 0.0 if stage_n < 6 else 0.12
		1:
			return 0.2 + 0.3 * clampf((stage_n - 10) / 5.0, 0.0, 1.0)
		2:
			return 0.55 + 0.45 * clampf((stage_n - 16) / 4.0, 0.0, 1.0)
	# o frio só reaparece onde a história pede: a gruta e o farol
	if stage_n in [39, 49, 50]:
		return 0.35
	return 0.0


## k: 0 = folha, 1 = vaga-lume, 2 = neve
func _new_amb(anywhere: bool) -> Dictionary:
	var k := 0
	if arng.randf() < float(VAGA[region]):
		k = 1
	elif region == 2:
		k = 2
	elif arng.randf() < frost * 0.7:
		k = 2
	var p := Vector2(arng.randf_range(-40, 940), arng.randf_range(0, chao_y + 60) if anywhere else -30.0)
	if k == 1:
		p.y = arng.randf_range(chao_y - 320.0, chao_y + 40.0)
	var v := Vector2(arng.randf_range(12, 44), arng.randf_range(26, 62))
	if k == 1:
		v = Vector2(arng.randf_range(-14, 14), arng.randf_range(-10, 10))
	elif k == 2:
		v = Vector2(arng.randf_range(-34, 8), arng.randf_range(34, 84))
	return {"p": p, "v": v, "s": arng.randf_range(0.6, 1.2), "ph": arng.randf() * TAU, "k": k, "n": arng.randi() % 2}


func _process(delta: float) -> void:
	t += delta
	for i in amb.size():
		var a: Dictionary = amb[i]
		a["ph"] += delta * 2.0
		a["p"] += (a["v"] + Vector2(sin(a["ph"]) * (8.0 if a["k"] == 2 else 24.0), 0)) * delta
		if a["p"].y > chao_y + 90.0 or a["p"].x > 960.0 or a["p"].x < -60.0:
			amb[i] = _new_amb(a["k"] == 1)
	ar.queue_redraw()


func _camada(n: String, d: Node2D, tom: Color) -> void:
	var tx := Art.tex("f%d_%s" % [region, n])
	if tx:
		d.draw_texture_rect(tx, Rect2(450.0 - LARG * 0.5, chao_y - LINHA, LARG, ALT), false, tom)


func _draw_fundo() -> void:
	var d := fundo
	var topo := chao_y - LINHA
	if topo > -60.0:
		d.draw_rect(Rect2(-60, -60, 1020, topo + 62.0), TOPO[region])
	_camada("ceu", d, Color.WHITE)
	_camada("meio", d, Color.WHITE.lerp(Color(0.86, 0.94, 1.0), frost * 0.55))
	_camada("chao", d, Color.WHITE.lerp(Color(0.84, 0.95, 1.08), frost * 0.7))
	var y1 := chao_y + ALT - LINHA
	d.draw_rect(Rect2(-60, y1 - 1.0, 1020, maxf(10.0, Lay.h() + 120.0 - y1)), (BASE[region] as Color).lerp(Color(0.62, 0.76, 0.9), frost * 0.12))


func _draw_frente() -> void:
	_camada("frente", frente, Color.WHITE.lerp(Color(0.84, 0.95, 1.08), frost * 0.7))


## Nuvens/névoa e partículas: um lote só, com o atlas de efeitos.
func _draw_ar() -> void:
	var at := Art.tex("fx_atlas")
	var tom: Color = NEVOA[region]
	for i in 4:
		var w := 300.0 + (i % 3) * 90.0
		var x := fmod(120.0 + i * 350.0 + t * (7.0 + i * 1.7), 1500.0) - 420.0
		var y := chao_y - float(NEVOA_Y[region]) - (i % 2) * 58.0
		ar.draw_texture_rect_region(at, Rect2(x, y, w, w * 0.42), Rect2(384 + 128 * i, 0, 128, 128), tom)
	for a in amb:
		var p: Vector2 = a["p"]
		var s: float = a["s"]
		match int(a["k"]):
			1:
				var g := 0.5 + 0.5 * sin(a["ph"] * 2.0)
				var r := 20.0 * s
				ar.draw_texture_rect_region(at, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(896, 128, 128, 128), Color(0.92, 1.0, 0.45, 0.25 + 0.75 * g))
			2:
				var r := 9.0 * s
				ar.draw_texture_rect_region(at, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(896, 128, 128, 128), Color(1, 1, 1, 0.95))
			_:
				var r := 11.0 * s
				ar.draw_set_transform(p, a["ph"] * 0.7, Vector2(1.0, 0.35 + 0.65 * absf(sin(a["ph"]))))
				ar.draw_texture_rect_region(at, Rect2(-r, -r, r * 2.0, r * 2.0), Rect2(128 * a["n"], 256, 128, 128), FOLHA[region])
				ar.draw_set_transform(Vector2.ZERO)
