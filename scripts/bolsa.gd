extends Node
## Bolsa de itens dentro da luta (0.14, ideia dos testadores): tocar na bolsa abre os itens; tocar no item usa na hora.
## Não gasta jogada. Até LIMITE por luta. As regras ficam aqui; os efeitos visuais, em brilhos.gd.

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")
const Widgets = preload("res://scripts/widgets.gd")

const LIMITE := 3
## O que o item faz no meio da luta (no começo da fase o texto é outro: MATERIALS[...]["desc"]).
const USO := {
	"b_perf": "Toque numa peça: ela vira uma Perfurante.",
	"b_cha": "Cura 30% da saúde agora.",
	"b_capa": "Ganhe 30 de escudo agora.",
	"b_isca": "O inimigo ataca 2 turnos mais tarde.",
}

var b: Node                 # a batalha
var btn: Button
var usados := 0
var painel: CanvasLayer
var _aviso: Control


func setup(batalha: Node, botao: Button) -> void:
	b = batalha
	btn = botao
	btn.pressed.connect(abre)
	atualiza()


func total() -> int:
	var n := 0
	for k in GameData.BOOSTER_ORDER:
		n += GameData.mat(k)
	return n


func atualiza() -> void:
	var dot = btn.get_meta("dot")
	dot.set_text(str(mini(total(), 99)) if total() > 0 and usados < LIMITE else "")
	btn.modulate = Color.WHITE if total() > 0 and usados < LIMITE else Color(0.72, 0.7, 0.7)


func pode() -> bool:
	return not b.ended and b.intro_done and not b.board.busy and not b.board.locked and not b.enemy.get("dead", false)


func abre() -> void:
	if painel or not pode():
		Sfx.play("nope", 1.2, -8.0)
		return
	b.board.locked = true
	painel = CanvasLayer.new()
	painel.layer = 21
	b.add_child(painel)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	painel.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.55, fecha)
	var win := UiKit.window("Bolsa", 800, "wood", 32)
	UiKit.center_in(root, win).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 12)
	v.add_child(UiKit.ink(tr("Usar um item não gasta jogada. Nesta luta: %d de %d.") % [usados, LIMITE], 20, UiKit.INK_SOFT))
	for k: String in GameData.BOOSTER_ORDER:
		var q := GameData.mat(k)
		var linha := UiKit.button("", Vector2(720, 104), false, 20)
		linha.name = "Item_" + k
		linha.custom_minimum_size = Vector2(720, 112)
		linha.disabled = q <= 0 or usados >= LIMITE or not _serve(k)
		var ic := Art.rect("it_" + k, Vector2(92, 92))
		ic.position = Vector2(16, 8)
		linha.add_child(ic)
		var nome := UiKit.label(str(GameData.MATERIALS[k]["name"]), 25, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
		nome.position = Vector2(126, 12)
		linha.add_child(nome)
		var uso := UiKit.label(USO[k], 18, Color("f0e2c4"), 5)
		uso.position = Vector2(126, 54)
		linha.add_child(uso)
		var qt := UiKit.label("x%d" % q, 28, UiKit.GOLD if q > 0 else Color(1, 1, 1, 0.5), 7, HORIZONTAL_ALIGNMENT_RIGHT, true)
		qt.position = Vector2(590, 30)
		qt.size = Vector2(108, 44)
		linha.add_child(qt)
		if linha.disabled:
			linha.modulate = Color(0.75, 0.75, 0.75, 0.8)
		linha.pressed.connect(usa.bind(k))
		v.add_child(linha)
	if total() == 0:
		v.add_child(UiKit.wrap(UiKit.ink("Sem itens. Faça mais na Oficina da Vila ou ganhe em baús e missões.", 20, UiKit.INK_SOFT), 700.0))
	var x := UiKit.button("Fechar", Vector2(320, 66), total() == 0, 24)
	x.name = "FecharBolsa"
	x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(fecha)
	v.add_child(x)
	UiKit.keys(painel, {KEY_ESCAPE: x})
	UiKit.pop_in(win)


## Item que não faria nada agora fica apagado (saúde cheia, alvo que não ataca).
func _serve(k: String) -> bool:
	match k:
		"b_cha": return GameData.hp < GameData.max_hp() - 0.5
		"b_isca": return int(b.enemy.get("every", 0)) > 0 and b._golpe < 0
	return true


func fecha() -> void:
	if painel:
		painel.queue_free()
		painel = null
	if not b.ended:
		b.board.locked = false


func usa(k: String) -> void:
	if GameData.mat(k) <= 0 or usados >= LIMITE:
		return
	fecha()
	if k == "b_perf":
		_escolhe_peca()
		return
	_gasta(k)
	var p: Vector2 = b._hero_pos()
	match k:
		"b_cha":
			b._cura(GameData.max_hp() * 0.3)
			Sfx.play("heal")
		"b_capa":
			b.block = minf(b.block + 30.0, maxf(b.block, GameData.max_hp() * 0.75))
			b.shield_icon.bump()
			Sfx.play("shield")
		"b_isca":
			b.countdown += 2
			p = b._enemy_hit_pos()
			b.fx.text(p + Vector2(0, -200), "Distraído! +2 turnos", Color("dcd6ee"), 34, 1.4)
			Sfx.play("whoosh", 0.8)
			b._refresh_intent()
	b.brilhos.item(k, p)
	b._update_ui()


func _gasta(k: String) -> void:
	GameData.mats[k] = GameData.mat(k) - 1
	GameData.count("booster")
	GameData.count("bolsa")
	usados += 1
	GameData.save_game()
	atualiza()


## A Perfurante espera o toque numa peça comum. Tocar fora de uma peça que serve não gasta o item.
func _escolhe_peca() -> void:
	_aviso = PanelContainer.new()
	_aviso.theme = UiKit.get_theme()
	_aviso.theme_type_variation = "Chip"
	var h := UiKit.hbox(14)
	_aviso.add_child(h)
	h.add_child(Art.rect("it_b_perf", Vector2(56, 56)))
	h.add_child(UiKit.label("Toque numa peça do tabuleiro", 25, Color.WHITE, 7, HORIZONTAL_ALIGNMENT_CENTER, true))
	var x := UiKit.button("Cancelar", Vector2(170, 54), false, 18)
	x.pressed.connect(_cancela)
	h.add_child(x)
	b.ui.add_child(_aviso)
	_aviso.position = Vector2(90, b.board.position.y - 96.0)
	UiKit.pop_in(_aviso)
	b.board.escolhe = func(c: Vector2i):
		var p = b.board.grid[c.x][c.y]
		if p == null or p.kind >= 9 or p.ice > 0 or p.special != 0:
			Sfx.play("nope")
			return
		p.set_special(1 if randi() % 2 == 0 else 2)
		_cancela()
		_gasta("b_perf")
		b.brilhos.item("b_perf", b.board.wpos(c))
		Sfx.play("special")
		b._update_ui()


func _cancela() -> void:
	b.board.escolhe = Callable()
	if _aviso:
		_aviso.queue_free()
		_aviso = null
