extends CanvasLayer
## Enviar opinião: monta um e-mail com versão, aparelho, fase e a medição da dificuldade.
## Nada sai do aparelho sozinho: o jogador vê o que vai junto e é ele quem envia pelo próprio e-mail.

const UiKit = preload("res://scripts/ui_kit.gd")
const Legal = preload("res://scripts/legal.gd")
const Loc = preload("res://scripts/loc.gd")

signal closed

const KINDS := ["Gostei", "Achei um erro", "Está difícil", "Tenho uma ideia"]

var stage_n := 0
var invite := false
var kind := 0
var root: Control
var kind_btns: Array[Button] = []
var status: Label


## `n` = fase em que o jogador está (0 = fora da batalha). `convite` = aberto pelo jogo, não pelo jogador.
static func open(parent: Node, n := 0, convite := false) -> CanvasLayer:
	var o = load("res://scripts/opiniao.gd").new()
	o.stage_n = n
	o.invite = convite
	parent.add_child(o)
	return o


func _ready() -> void:
	layer = 97
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = UiKit.get_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.7, _close)
	var win := UiKit.window("Está gostando?" if invite else "Enviar opinião", 820, "wood", 32)
	UiKit.center_in(root, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 14)
	v.add_child(UiKit.wrap(UiKit.ink("Sua opinião ajuda a melhorar o jogo. Escolha o assunto e escreva no seu e-mail.", 21, UiKit.INK), 720.0))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 12)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	for i in KINDS.size():
		var b := UiKit.button(KINDS[i], Vector2(350, 72), false, 23)
		b.pressed.connect(_pick.bind(i))
		g.add_child(b)
		kind_btns.append(b)
	v.add_child(UiKit.divider(720))
	v.add_child(UiKit.ink("Vai junto, para ajudar a corrigir:", 19, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	var info := UiKit.wrap(UiKit.ink("\n".join(facts()) + "\n" + tr("Vitórias, derrotas e tempo em cada fase"), 18, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT), 720.0)
	info.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(info)
	v.add_child(UiKit.wrap(UiKit.ink("Nada sai sozinho. Você confere e envia pelo seu e-mail.", 18, UiKit.INK_SOFT), 720.0))
	var send := UiKit.button("Abrir e-mail", Vector2(560, 84), true, 30)
	send.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	send.pressed.connect(_send)
	v.add_child(send)
	status = UiKit.wrap(UiKit.ink("", 18, UiKit.P_BUY, HORIZONTAL_ALIGNMENT_CENTER, true), 720.0)
	status.visible = false
	v.add_child(status)
	var row := UiKit.hbox(14)
	v.add_child(row)
	var cp := UiKit.button("Copiar texto", Vector2(340, 66), false, 22)
	cp.pressed.connect(_copy)
	row.add_child(cp)
	var no := UiKit.button("Agora não" if invite else "Fechar", Vector2(340, 66), false, 22)
	no.pressed.connect(_close)
	row.add_child(no)
	UiKit.keys(win, {KEY_ESCAPE: no})
	_pick(0)
	UiKit.pop_in(win)


func _pick(i: int) -> void:
	kind = i
	for k in kind_btns.size():
		kind_btns[k].theme_type_variation = "Primary" if k == i else "Button"


# ---------------- texto ----------------

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "?"))


## Linhas legíveis que aparecem na janela e no e-mail.
func facts() -> Array:
	var out := [
		tr("Versão %s") % version(),
		"%s · %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		tr("Fase liberada: %d · Nível de Arch: %d") % [GameData.unlocked, GameData.hero_level()],
	]
	if stage_n > 0:
		out.append(tr("Jogando a fase %d") % stage_n)
	return out


## Medição compacta: fase:vitórias-derrotas-desistências-segundos.
static func table() -> String:
	var keys: Array = GameData.tally.keys()
	keys.sort_custom(func(a, b): return int(a) < int(b))
	var parts := []
	for k in keys:
		var r: Array = GameData.tally[k]
		parts.append("%s:%d-%d-%d-%d" % [k, r[0], r[1], r[2], r[3]])
	return " ".join(parts)


func subject() -> String:
	return "Pena & Corda %s: %s" % [version(), tr(KINDS[kind])]


func body() -> String:
	return "%s\n\n\n\n---\n%s\n[%s] lang=%s fx=%d gpu=%s dias=%d%s\n%s" % [
		tr("Escreva aqui:"), "\n".join(facts()), KINDS[kind], Loc.current(), int(GameData.settings.fx_quality),
		RenderingServer.get_video_adapter_name(), GameData.days, " recuperado" if GameData.recovered else "", table()]


func mailto() -> String:
	return "mailto:%s?subject=%s&body=%s" % [Legal.EMAIL, subject().uri_encode(), body().replace("\n", "\r\n").uri_encode()]


# ---------------- botões ----------------

func _send() -> void:
	var err := OK if GameData.args.has("qa") else OS.shell_open(mailto())
	_say("Escreva sua opinião no e-mail e toque em enviar. Obrigado!" if err == OK
		else "Não consegui abrir o e-mail. Toque em Copiar texto.")


func _copy() -> void:
	DisplayServer.clipboard_set("%s\n%s\n\n%s" % [Legal.EMAIL, subject(), body()])
	_say(tr("Copiado! Cole em uma mensagem para %s") % Legal.EMAIL)


func _say(t: String) -> void:
	status.text = t
	status.visible = true
	Sfx.play("star", 1.1, -6.0)


func _close() -> void:
	closed.emit()
	queue_free()
