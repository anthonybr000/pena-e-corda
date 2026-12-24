extends RefCounted
## Vibração do celular nos combos e golpes. Só efeito: nada aqui muda o jogo.
## Cada linha: [milissegundos, força de 0 a 1]. O conjunto simples de 3 não vibra, para não cansar.

const T := {
	"4": [18, 0.35], "5": [26, 0.5], "L": [30, 0.55], "combo": [45, 0.8],
	"line": [18, 0.3], "bomb": [30, 0.6], "cross": [34, 0.65], "cross3": [40, 0.75], "mega": [60, 1.0],
	"kill": [35, 0.65], "boss": [90, 1.0], "skill": [55, 0.9],
	"hurt": [50, 0.8], "block": [22, 0.45],
	"star": [22, 0.5], "chest": [60, 0.9],
}
const GAP := 70                 # descanso mínimo entre duas vibrações, em ms

static var _until := 0
static var _force := 0.0
static var count := 0           # pedidos aceitos (para os testes)


static func ev(name: String, level := 1) -> void:
	var v: Array = T.get(name, [])
	if name == "cascade":
		# só a partir da terceira queda, crescendo com o combo
		if level < 3:
			return
		var c := mini(level, 8)
		v = [14 + 4 * c, 0.2 + 0.09 * c]
	if v.is_empty() or not bool(GameData.settings.vibrate) or GameData.autotest:
		return
	# uma vibração mais fraca não corta a mais forte que ainda está tocando
	var now := Time.get_ticks_msec()
	if now < _until and float(v[1]) <= _force:
		return
	_until = now + int(v[0]) + GAP
	_force = float(v[1])
	count += 1
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(int(v[0]), float(v[1]))
