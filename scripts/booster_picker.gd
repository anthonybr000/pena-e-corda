extends VBoxContainer
## Linha "Levar para a fase" com os consumíveis que o jogador tem (no máximo 1 por fase)
## e as habilidades dos inimigos da fase. Usada no popup de fase do mapa.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Meta = preload("res://scripts/meta.gd")

var stage_n := 1
var btns := {}
var info: Label


func setup(n: int) -> void:
	stage_n = n


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var st := GameData.stage(stage_n)
	# habilidades dos inimigos
	var seen := {}
	for id in st["enemies"]:
		var ab := str(GameData.ENEMIES[id].get("ability", ""))
		if ab != "" and not seen.has(ab):
			seen[ab] = true
			var a: Dictionary = GameData.ABILITY_INFO[ab]
			var l := UiKit.label("%s — %s: %s" % [GameData.ENEMIES[id]["name"], a["name"], a["desc"]], 17, Color("ffcfa8"), 0, HORIZONTAL_ALIGNMENT_CENTER)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(520, 0)
			add_child(l)
	if bool(st.get("medium", false)):
		add_child(UiKit.label("Fase média: inimigos um pouco mais resistentes.", 17, Color("ffd27a"), 0, HORIZONTAL_ALIGNMENT_CENTER))
	if Meta.streak_specials() > 0:
		add_child(UiKit.label("Sequência de %d vitórias: começa com %d Perfurante!" % [GameData.streak, Meta.streak_specials()], 18, Color("ffd27a"), 0, HORIZONTAL_ALIGNMENT_CENTER))
	var owned := Meta.owned_boosters()
	if owned.is_empty():
		return
	add_child(UiKit.label("Levar para a fase (1 por fase):", 18, UiKit.CREAM, 0, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for k in owned:
		var b := UiKit.button("%s ×%d" % [GameData.MATERIALS[k]["name"], GameData.mat(k)], Vector2(0, 44), false, 16)
		b.toggle_mode = true
		b.button_pressed = GameData.next_booster == k
		b.pressed.connect(_pick.bind(k))
		row.add_child(b)
		btns[k] = b
	info = UiKit.label("", 16, Color(1, 1, 1, 0.7), 0, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(info)
	_refresh()


func _pick(k: String) -> void:
	Meta.select_booster("" if GameData.next_booster == k else k)
	_refresh()


func _refresh() -> void:
	for k in btns:
		btns[k].set_pressed_no_signal(GameData.next_booster == k)
		btns[k].theme_type_variation = "Primary" if GameData.next_booster == k else ""
	if info:
		var nb := GameData.next_booster
		info.text = str(GameData.MATERIALS[nb]["desc"]) if nb != "" else "Nenhum consumível escolhido."
