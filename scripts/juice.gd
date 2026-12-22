extends RefCounted
## Tabela ÚNICA de intensidade ("juice") por evento. Todo efeito de impacto consulta daqui:
## hitstop (s de congelamento), trauma (somado ao tremor; deslocamento = max_px * trauma²),
## flash (alfa do brilho de borda/tela), zoom (soco de zoom da câmera), parts (multiplicador
## de partículas) e pitch (tom base do som). Só visual/sonoro — nada aqui muda o balanceamento.

const T := {
	# conjuntos
	"3": {"hitstop": 0.0, "trauma": 0.10, "flash": 0.0, "zoom": 0.0, "parts": 1.0, "pitch": 1.0},
	"4": {"hitstop": 0.03, "trauma": 0.26, "flash": 0.0, "zoom": 0.008, "parts": 1.25, "pitch": 1.06},
	"5": {"hitstop": 0.06, "trauma": 0.38, "flash": 0.08, "zoom": 0.014, "parts": 1.5, "pitch": 0.94},
	"L": {"hitstop": 0.08, "trauma": 0.42, "flash": 0.12, "zoom": 0.018, "parts": 1.6, "pitch": 1.12},
	"combo": {"hitstop": 0.11, "trauma": 0.58, "flash": 0.18, "zoom": 0.032, "parts": 2.0, "pitch": 0.85},
	# especiais disparando
	"line": {"hitstop": 0.0, "trauma": 0.24, "flash": 0.0, "zoom": 0.005, "parts": 1.0, "pitch": 1.0},
	"bomb": {"hitstop": 0.05, "trauma": 0.40, "flash": 0.07, "zoom": 0.016, "parts": 1.4, "pitch": 1.0},
	"cross": {"hitstop": 0.07, "trauma": 0.46, "flash": 0.14, "zoom": 0.022, "parts": 1.6, "pitch": 0.9},
	"cross3": {"hitstop": 0.09, "trauma": 0.55, "flash": 0.18, "zoom": 0.028, "parts": 1.8, "pitch": 0.85},
	"mega": {"hitstop": 0.12, "trauma": 0.66, "flash": 0.22, "zoom": 0.04, "parts": 2.2, "pitch": 0.75},
	# cascata (escala com o nível n)
	"cascade": {"hitstop": 0.0, "trauma": 0.05, "flash": 0.03, "zoom": 0.003, "parts": 1.0, "pitch": 1.0},
	# dano no inimigo
	"hit": {"hitstop": 0.0, "trauma": 0.07, "flash": 0.0, "zoom": 0.0, "parts": 1.0, "pitch": 1.0},
	"crit": {"hitstop": 0.035, "trauma": 0.17, "flash": 0.0, "zoom": 0.008, "parts": 1.6, "pitch": 1.15},
	"kill": {"hitstop": 0.09, "trauma": 0.45, "flash": 0.12, "zoom": 0.05, "parts": 1.6, "pitch": 0.9},
	"boss": {"hitstop": 0.15, "trauma": 0.72, "flash": 0.25, "zoom": 0.08, "parts": 2.4, "pitch": 0.7},
	"skill": {"hitstop": 0.16, "trauma": 0.75, "flash": 0.30, "zoom": 0.06, "parts": 2.2, "pitch": 0.8},
	# dano em Arch
	"hurt": {"hitstop": 0.06, "trauma": 0.52, "flash": 0.38, "zoom": 0.02, "parts": 1.2, "pitch": 1.0},
	"block": {"hitstop": 0.03, "trauma": 0.24, "flash": 0.16, "zoom": 0.0, "parts": 1.2, "pitch": 1.1},
	# Chuva de Flechas (fim de fase)
	"rain": {"hitstop": 0.0, "trauma": 0.13, "flash": 0.0, "zoom": 0.004, "parts": 1.2, "pitch": 1.0},
}


## Devolve uma cópia da linha do evento; `level` escala cascatas (n) e mantém teto.
static func ev(name: String, level := 1) -> Dictionary:
	var base: Dictionary = T.get(name, T["3"])
	var j: Dictionary = base.duplicate()
	if name == "cascade":
		var n := clampi(level, 1, 10)
		j["trauma"] = minf(0.5, 0.05 * n)
		j["flash"] = minf(0.22, 0.025 * n)
		j["zoom"] = minf(0.02, 0.002 * n)
		j["hitstop"] = 0.0 if n < 5 else minf(0.06, 0.01 * n)
		j["parts"] = 1.0 + 0.12 * n
		j["pitch"] = 1.0 + 0.04 * n
	return j
