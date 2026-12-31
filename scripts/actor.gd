extends Node2D
## Personagens de peças 3D pré-renderizadas: Arch, Mestre Oren, o Filhote e os inimigos do Ato 1.
##
## As peças vêm de art/pers/<look>/ (rig.json + atlas.png) e são desenhadas por rig.gd num lote só.
## Para acrescentar um personagem: rode o empacotador, ponha a altura em ALTURA, a cabeça em HEAD
## e escreva _osso_<look>() com o que cada osso faz.
##
## Movimento: a cada quadro _process monta a POSE (avanço, altura, inclinação, agachado, para
## onde está virado) a partir da linha do tempo do ataque ou da fuga; por cima dela rodam molas
## (tronco, cabeça, recuo, amassado) e cadeias (capa, capuz, orelhas, caudas) que reagem à
## velocidade real. Nada aqui depende de estar na batalha.
##
## API pública (outros scripts dependem disso):
##   Propriedades: look, t, pull, bob_amp, squash, face, dead, big,
##                 frost (0..1 cristais de geada), mood (-1 triste..1 sorrindo; Arch e os lobos),
##                 cara (força um rosto do rig: "triste", "serio", "feliz", "brava", "dor", "pisca"; "" = automático),
##                 variant (1 = lobo de orelha rasgada), attack_reach (px do bote),
##                 segura (opcional: true = o Disparo Certeiro só solta quando pull voltar a 0)
##   Sinal:   hit_frame — instante do impacto em play_attack() / soltura da flecha em shoot_pose()
##   Métodos: anticipate(on), play_attack() -> float, attack_lead() -> float, hurt(strength),
##            defeat(expel) -> float, celebrate(on := true), look_at_point(p),
##            shoot_pose(strength) -> float, head_point() -> Vector2 (posição global da cabeça)
##   Desenho ancorado no chão em (0,0). Inimigos olham para a esquerda (-x), Arch/Oren para a direita.

signal hit_frame

const Mola = preload("res://scripts/mola.gd")
const Cadeia = preload("res://scripts/cadeia.gd")
const Rig = preload("res://scripts/rig.gd")

## Bichos e gente do Ato 2 usam o esqueleto e os gestos de um parente do Ato 1 (ARQ); as peças vêm da
## própria pasta (art/pers/<peca>) ou, sem pasta, da do parente (ARTE_DE) com um tom por cima (TOM).
const ARQ := {
	"lebre": "coelho", "marmota": "raposa", "texugo": "raposa", "lince": "raposa", "leopardo": "lobo",
	"dente_frio": "lobo_alfa", "lobo_geada": "lobo", "gaviao": "corvo", "aguia": "corvo", "aguia_real": "corvo",
	"abutre": "corvo", "morcego": "corvo", "corvo_geada": "corvo", "auroque": "javali_rei", "auroque_branco": "javali_rei",
	"cervo": "javali", "cabra": "javali", "urso_caverna": "urso", "aranha": "caranguejo", "aranha_albina": "caranguejo",
	"escorpiao": "caranguejo", "centopeia": "caranguejo", "moreia": "caranguejo", "polvo": "caranguejo",
	"polvo_gigante": "caranguejo", "grilo": "sapo", "salamandra": "sapo", "espectro": "sombra", "eco_sombra": "sombra",
	"teodor": "guarda", "bram": "arqueiro",
	# 0.13
	"urso_branco": "urso", "guarda_geada": "guarda", "guardiao_gelo": "goblin_rei",
	"eco_cardo": "cardo", "eco_grumo": "goblin_rei", "eco_teodor": "guarda",
	# 0.14
	"corvo_espectro": "corvo", "urso_espectro": "urso", "vigia_espectro": "guarda",
	# guilda
	"kaia": "batedor", "toras": "guarda", "mirela": "iris", "pim": "goblin", "dorn": "brutamontes", "teo": "batedor",
	"kaia_a": "batedor", "toras_a": "guarda", "mirela_a": "iris", "pim_a": "goblin", "dorn_a": "brutamontes", "teo_a": "batedor",
	"kaia_b": "batedor", "toras_b": "guarda", "mirela_b": "iris", "pim_b": "goblin", "dorn_b": "brutamontes", "teo_b": "batedor", "teo_ano": "batedor", "mirela_ano": "iris",
	# 0.15
	"cavalo": "javali_rei", "cavalo_natal": "javali_rei", "auroque_brasa": "javali_rei", "goblin_pai": "goblin_rei", "goblin_xama": "goblin", "goblin_guerreiro": "goblin",
	"batedor_mina": "batedor", "arqueiro_mina": "arqueiro", "armadilheiro_mina": "armadilheiro", "brutamontes_mina": "brutamontes",
	"batedor_fungo": "batedor", "arqueiro_fungo": "arqueiro", "brutamontes_fungo": "brutamontes",
}
const ARTE_DE := {
	"lobo_geada": "lobo", "corvo_geada": "corvo", "urso_caverna": "urso", "aguia_real": "aguia", "auroque": "auroque_branco",
	"aranha": "aranha_albina", "polvo_gigante": "polvo", "auroque_brasa": "auroque_branco",
}
## Espectros da geleira: art/pers/<look> própria (corpo translúcido que se desfaz em névoa). Flutuam,
## soltam fiapos de névoa por baixo e deixam rastro frio. Cor da névoa de cada um.
const NEVOA := {
	"espectro": Color(0.72, 0.90, 1.0), "corvo_espectro": Color(0.72, 0.90, 1.0), "urso_espectro": Color(0.72, 0.90, 1.0),
	"vigia_espectro": Color(0.72, 0.90, 1.0), "eco_teodor": Color(0.80, 0.90, 1.0), "eco_sombra": Color(0.80, 0.70, 1.0),
	"eco_cardo": Color(0.80, 0.72, 1.0), "eco_grumo": Color(0.66, 0.97, 0.96),
}
const TOM := {
	"lobo_geada": Color(0.86, 0.96, 1.12), "corvo_geada": Color(0.82, 0.95, 1.15), "urso_caverna": Color(0.66, 0.62, 0.68),
	"aguia_real": Color(1.08, 0.9, 0.62), "auroque": Color(0.66, 0.46, 0.34), "aranha": Color(0.5, 0.42, 0.56),
	"polvo_gigante": Color(0.9, 0.62, 0.78),
	"urso_branco": Color(1.0, 0.94, 0.84), "auroque_brasa": Color(0.78, 0.36, 0.26),
}
var peca := "arch"          # pasta das peças em art/pers
var tom := Color.WHITE
var _nevoa := Color(0, 0, 0, 0)     # a > 0 = espectro
var look := "arch":
	set(v):
		peca = v
		_nevoa = NEVOA.get(v, Color(0, 0, 0, 0))
		tom = TOM.get(v, Color.WHITE)
		look = ARQ.get(v, v)
		if not Rig.existe(peca):
			var outra: String = ARTE_DE.get(v, look)
			peca = outra if Rig.existe(outra) else look
var t := 0.0
var pull := 0.0
var bob_amp := 1.0
var squash := Vector2.ONE
var face := 1.0
var dead := false
var big := 1.0
var frost := 0.0
var mood := 0.0
var cara := ""
var variant := 0
var attack_reach := -1.0
var segura := false
# Cavaleiro (0.15): "maca" (maça e escudo de torre) ou "espada" (duas mãos); reza e guarda são tweenáveis.
var arma := "maca":
	set(v):
		arma = v
		if _rig != null and look == "cavaleiro":
			_rig.veste("espada" if v == "espada" else "", ["arma"])
var a_reza := 0.0
var a_guarda := 0.0
var lanterna := false      # cavalo dentro da mina

# Estado tweenável.
var a_ant := 0.0
var a_hurt := 0.0
var a_cel := 0.0
var a_power := 0.0
var a_twang := 0.0
var a_jaw := 0.0
var a_fall := 0.0
var a_dizzy := 0.0

const FROSTY := ["coelho", "raposa", "corvo", "javali", "javali_rei", "lobo", "lobo_alfa"]
const ALVOS := ["alvo", "alvo2"]
const FLASH_SHADER := "shader_type canvas_item;\nuniform vec4 flash_color : source_color = vec4(1.0);\nuniform float amount = 0.0;\nvoid fragment() {\n\tCOLOR.rgb = mix(COLOR.rgb, flash_color.rgb, clamp(amount, 0.0, 1.0));\n}\n"
const HEAD := {
	"arch": Vector2(14, -180), "oren": Vector2(16, -204), "filhote": Vector2(-30, -82),
	"alvo": Vector2(0, -160), "alvo2": Vector2(0, -122), "coelho": Vector2(-40, -98),
	"raposa": Vector2(-62, -106), "corvo": Vector2(-44, -146), "javali": Vector2(-78, -86),
	"javali_rei": Vector2(-78, -86), "lobo": Vector2(-90, -112), "lobo_alfa": Vector2(-92, -116),
	"mastim": Vector2(-88, -108), "lobinho": Vector2(-78, -104), "urso": Vector2(-96, -118), "sapo": Vector2(-50, -74),
	"caranguejo": Vector2(-20, -84), "gaivota": Vector2(-44, -134),
	"cavaleiro": Vector2(-14, -166), "coracao_fungico": Vector2(-10, -168),
}
## Bichos do Ato 2 com corpo próprio: onde fica a cabeça de cada peça (px do desenho).
const HEAD_PECA := {
	"cervo": Vector2(-52, -150), "cabra": Vector2(-52, -104), "auroque_branco": Vector2(-80, -104),
	"morcego": Vector2(-30, -120), "grilo": Vector2(-52, -66), "escorpiao": Vector2(-44, -54),
	"cavalo": Vector2(-70, -170), "cavalo_natal": Vector2(-70, -170),
}
const SOMBRA_PECA := {"cervo": 62.0, "cabra": 66.0, "morcego": 40.0, "grilo": 74.0, "escorpiao": 96.0}
const GENTE := ["batedor", "arqueiro", "armadilheiro", "brutamontes", "nico", "cardo", "guarda", "iris", "goblin", "goblin_rei", "pirata", "sombra", "sombra_alada", "cavaleiro", "coracao_fungico"]
## Quem ataca de longe fica no lugar: a batalha desenha o que voa.
const LONGE := ["arqueiro", "nico", "armadilheiro", "coracao_fungico"]
const SHADOW_W := {
	"arch": 52.0, "oren": 56.0, "filhote": 46.0, "alvo": 58.0, "alvo2": 84.0, "coelho": 60.0,
	"raposa": 78.0, "corvo": 40.0, "javali": 92.0, "javali_rei": 96.0, "lobo": 92.0, "lobo_alfa": 100.0,
	"mastim": 92.0, "lobinho": 80.0, "urso": 118.0, "sapo": 84.0, "caranguejo": 104.0, "gaivota": 40.0,
	"brutamontes": 86.0, "goblin_rei": 78.0, "cardo": 70.0, "nico": 44.0, "goblin": 50.0,
	"cavaleiro": 66.0, "coracao_fungico": 96.0,
}
# preparação, ida, volta, alcance, altura do arco, mergulho, contato (segura no alvo)
const ATTACK := {
	"coelho": [0.17, 0.19, 0.38, 200.0, 88.0, 0.0, 0.04],
	"raposa": [0.3, 0.13, 0.42, 230.0, 12.0, 0.0, 0.03],
	"corvo": [0.24, 0.18, 0.46, 240.0, 46.0, 70.0, 0.0],
	"javali": [0.38, 0.18, 0.4, 250.0, 0.0, 0.0, 0.1],
	"javali_rei": [0.42, 0.18, 0.42, 260.0, 0.0, 0.0, 0.12],
	"lobo": [0.28, 0.15, 0.36, 240.0, 58.0, 0.0, 0.08],
	"lobo_alfa": [0.34, 0.15, 0.4, 260.0, 52.0, 0.0, 0.1],
	"filhote": [0.12, 0.18, 0.22, 60.0, 40.0, 0.0, 0.03],
	"mastim": [0.22, 0.14, 0.34, 240.0, 50.0, 0.0, 0.08],
	"lobinho": [0.18, 0.15, 0.3, 240.0, 54.0, 0.0, 0.06],
	"urso": [0.46, 0.2, 0.46, 260.0, 0.0, 0.0, 0.14],
	"sapo": [0.24, 0.24, 0.42, 210.0, 96.0, 0.0, 0.05],
	"caranguejo": [0.3, 0.26, 0.5, 240.0, 0.0, 0.0, 0.12],
	"gaivota": [0.24, 0.18, 0.46, 240.0, 46.0, 70.0, 0.0],
	"batedor": [0.26, 0.17, 0.38, 220.0, 26.0, 0.0, 0.08],
	"cardo": [0.36, 0.18, 0.44, 230.0, 34.0, 0.0, 0.12],
	"goblin": [0.26, 0.18, 0.4, 220.0, 54.0, 0.0, 0.08],
	"goblin_rei": [0.44, 0.22, 0.48, 230.0, 60.0, 0.0, 0.16],
	"brutamontes": [0.46, 0.24, 0.5, 220.0, 0.0, 0.0, 0.16],
	"guarda": [0.32, 0.17, 0.44, 210.0, 0.0, 0.0, 0.1],
	"iris": [0.24, 0.14, 0.38, 225.0, 22.0, 0.0, 0.08],
	"pirata": [0.3, 0.18, 0.4, 225.0, 24.0, 0.0, 0.1],
	"sombra": [0.36, 0.16, 0.5, 225.0, 14.0, 0.0, 0.12],
	"sombra_alada": [0.7, 0.2, 0.7, 225.0, 120.0, 0.0, 0.2],
	"arqueiro": [0.42, 0.2, 0.4, 0.0, 0.0, 0.0, 0.05],
	"nico": [0.36, 0.2, 0.36, 0.0, 0.0, 0.0, 0.05],
	"armadilheiro": [0.40, 0.52, 0.7, 0.0, 0.0, 0.0, 0.05],
	"cavaleiro": [0.34, 0.2, 0.46, 230.0, 26.0, 0.0, 0.14],
	"coracao_fungico": [0.62, 0.3, 0.6, 0.0, 0.0, 0.0, 0.1],
	"alvo": [0.0, 0.1, 0.3, 0.0, 0.0, 0.0, 0.0],
	"alvo2": [0.0, 0.1, 0.3, 0.0, 0.0, 0.0, 0.0],
}
## Tempo de voo da rede do Armadilheiro: sai da mão na descida do braço e chega no contato.
const REDE_VOO := 0.42
const ATK_PADRAO := [0.2, 0.2, 0.3, 220.0, 40.0, 0.0, 0.05]
const PALHA := Color("e8c870")

var _base_xf := Transform2D.IDENTITY
var _blink_next := 2.0
var _look := Vector2(-1, 0)
var _look_goal := Vector2(-1, 0)
var _look_pt := Vector2.ZERO
var _look_timer := 0.0
var _prev_mod := 1.0
var _hurt_stamp := -10.0
var _mat: ShaderMaterial
var _flash := 0.0
var _tw: Tween
var _tw_ant: Tween
var _tw_dor: Tween

# --- pose do quadro
var _px := 0.0             # avanço para a frente (px do desenho; negativo = recuou)
var _py := 0.0             # altura do salto
var _inc := 0.0            # inclinação do corpo (+ = nariz para a frente e para baixo)
var _ag := 0.0             # agachado / tenso 0..1
var _vira := 1.0           # 1 de frente, -1 de costas (passa por 0 ao girar)
var _vira_alvo := 1.0
var _olha_tras := 0.0      # 1 = cabeça por cima do ombro
var _olha_alvo := 0.0
var _pata := 0.0           # javali raspando o chão
var _asa_fecha := 0.0
var _asa := randf() * TAU   # fase da batida de asa
var _corre_extra := 0.0
var anda := 0.0               # caminha no lugar (cena da estrada: o chão é que passa)
var _atk := -1.0           # tempo dentro do ataque (-1 = parado)
var _fuga := -1.0          # tempo dentro da fuga
var _fuga_chefe := false
var _moeda := true         # corvo ainda segura a moeda
# --- física
var _pr := Vector2.INF     # posição anterior (espaço do nó)
var _vw := Vector2.ZERO
var _aw := Vector2.ZERO
var _corre := 0.0
var _gait := 0.0
var _py_ant := 0.0
var _trem := 9.0           # tempo REAL desde a pancada (continua durante o congelamento)
var _trem_a := 0.0
var _rec = Mola.new(2.6, 0.62)            # empurrão para trás (px)
var _tor = Mola.new(3.3, 0.34)            # tronco (rad, + = para a frente)
var _cab = Mola.new(4.4, 0.30)            # cabeça
var _esc = Mola.new(4.6, 0.36, 0.0, 1.0)  # amassa e estica (altura)
var _peso = Mola.new(0.55, 0.95)          # troca de apoio, bem lenta
var _peso_prox := 1.0
var _crina1 = Mola.new(3.6, 0.25)
var _crina2 = Mola.new(2.3, 0.22)
var _c1                    # cadeias: capa / orelha da frente
var _c2                    # ponta do capuz / orelha de trás
var _c3                    # franja / cauda
var _montado := ""
# --- respiração e gestos
var _rf := randf()
var _rt := 3.0
var _resp := 0.0
var _g := 0                # qual gesto
var _gk := 0.0             # intensidade 0..1
var _gt := -1.0
var _gd := 1.4
var _g_prox := 4.0
var _orelha_prox := 2.0
var _ult := -10.0          # última ação
var _quieto := 1.0
var _abat := 0.0           # abatido (derrota)
# --- arqueira
var _puxa := 0.0           # corda desenhada (pull, menos a trava depois de soltar)
var _puxa_ant := 0.0
var _trava := false
var _trava_ate := 0.0
var _alcanca := 0.0        # mão indo buscar a corda
var _mp = Mola.new(3.4, 0.62)             # quão para trás está a mão
var _mg = Mola.new(3.1, 0.72)             # quanto a mão está na corda (0 = descanso)
var _mg_espera := 0.0
var _mira = Mola.new(4.6, 0.55)           # arco erguido
var _mira_ate := 0.0
var _arco = Mola.new(4.2, 0.24)           # tranco do arco
# --- pulo de vitória
var _pulo := -1.0
var _pulo_h := 30.0
var _pulo_prox := 0.0
# --- alvos
var _stuck: Array = []                    # Vector3(x, y, instante em que cravou)
var _wob = Mola.new(2.3, 0.12)
var _disco = Mola.new(5.2, 0.16)
var _cai := -1.0
var _tomba := 0.0
var _tomba_v := 0.0
var _solto := Vector2.ZERO                # alvo de balanço caindo
var _solto_v := Vector2.ZERO
var _solto_r := 0.0
var _solto_w := 0.0
var _caiu_chao := false
# --- coisinhas soltas (palha, poeira, moeda, pena): [tipo, pos, vel, giro, vgiro, t, vida, tam, cor]
var _solta: Array = []


func _ready() -> void:
	t = randf() * 5.0
	_blink_next = t + randf_range(0.8, 3.5)
	_g_prox = randf_range(2.5, 8.0)
	_rt = randf_range(2.6, 3.6)
	_look = Vector2(_fwd(), 0.05)
	_look_goal = _look
	_monta()
	if frost <= 0.0 and look in FROSTY:
		var p := get_parent()
		var b = p.get_parent() if p != null else null
		if b != null and "st" in b and "n" in b:
			var sn := int(b.get("n"))
			frost = clampf((sn - 5) / 15.0, 0.0, 1.0) if sn <= 20 else 0.0
			# A Matilha: o lobo do meio tem a orelha rasgada.
			if look == "lobo" and sn == 19 and "wave" in b and int(b.get("wave")) == 1:
				variant = 1


## Cadeias de cada personagem (refeitas se alguém trocar `look` depois).
func _monta() -> void:
	if _montado == peca:
		return
	_montado = peca
	_c1 = null
	_c2 = null
	_c3 = null
	_monta_rig()


func _fwd() -> float:
	return 1.0 if look == "arch" or look == "oren" else -1.0


func _voa() -> bool:
	return look == "corvo" or look == "gaivota"


func _bicho() -> bool:
	return not (look in ALVOS or look == "arch" or look == "oren")


## Tensão visível: preparação do turno anterior ou agachado do próprio golpe.
func _tenso() -> float:
	return clampf(maxf(a_ant, _ag), 0.0, 1.0)


# ======================================================================
# Quadro a quadro
# ======================================================================

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_monta()
	t += delta
	if t > _blink_next + 0.14:
		_blink_next = t + randf_range(2.0, 5.0)
		if randf() < 0.2:
			_blink_next = t + 0.25
	# Reação automática ao "flash" que battle.gd aplica via modulate.
	if modulate.r > 1.6 and _prev_mod <= 1.6 and t - _hurt_stamp > 0.2:
		hurt(0.6 if modulate.r < 3.5 else 1.0)
	_prev_mod = modulate.r
	if look == "arch":
		_abat = move_toward(_abat, 1.0 if modulate.r < 0.72 and modulate.r < modulate.a else 0.0, delta * 2.6)
	if look == "arch" or look == "oren":
		_maos(delta)
	if _mat != null:
		_flash = move_toward(_flash, 0.0, delta / 0.09)
		if material == _mat:
			_mat.set_shader_parameter("amount", _flash)
			if _flash <= 0.0:
				material = null
				_mat = null
		else:
			_mat = null
	_respira(delta)
	_gestos(delta)
	# pose
	_px = 0.0
	_py = 0.0
	_inc = 0.0
	_ag = 0.0
	_pata = 0.0
	_corre_extra = 0.0
	_vira_alvo = 1.0
	_olha_alvo = 0.0
	if _fuga >= 0.0:
		_fuga += delta
		_olha_alvo = _pose_fuga(_fuga, delta)
	elif _atk >= 0.0:
		_pose_ataque(_atk)
	elif _gk > 0.01 and _bicho():
		# gesto de corpo inteiro: ergue-se, abaixa ou espia por cima do ombro
		_inc = (-0.05 if _g == 0 else (0.05 if _g == 1 else 0.0)) * _gk
		if _g == 2 and (look == "coelho" or look == "raposa" or look == "lobo") and _gt > _gd * 0.2 and _gt < _gd * 0.75:
			_olha_alvo = 1.0
	if a_cel > 0.02 or _pulo >= 0.0:
		_pose_pulo(delta)
	_vira = move_toward(_vira, _vira_alvo, delta / 0.045)
	_olha_tras = move_toward(_olha_tras, _olha_alvo, delta / 0.07)
	_asa_fecha = move_toward(_asa_fecha, 0.0, delta * 7.0)
	if look in ALVOS:
		_fisica_alvo(delta)
	_fisica(delta)
	_passo_solta(delta)
	_olhar(delta)
	# parado, a respiração é lenta: redesenhar a ~30 por segundo basta e poupa bateria
	_quieto = _quieto + delta if _gk < 0.01 and _solta.is_empty() and _parado() else 1.0
	if _quieto >= 0.03:
		_quieto = 0.0
		queue_redraw()


func _respira(delta: float) -> void:
	# inspira em 40 % do ciclo, segura, solta devagar; cada ciclo dura um tempo diferente
	_rf += delta / _rt * (1.0 + 0.9 * _tenso() + 0.6 * a_hurt)
	if _rf >= 1.0:
		_rf = fmod(_rf, 1.0)
		_rt = randf_range(2.6, 3.7)
	_resp = (smoothstep(0.0, 0.4, _rf) - smoothstep(0.5, 1.0, _rf)) * bob_amp


func _parado() -> bool:
	return _atk < 0.0 and _fuga < 0.0 and _cai < 0.0 and a_hurt < 0.05 and _puxa < 0.02 and a_cel < 0.05 and a_ant < 0.3 and _corre < 0.15 and t - _ult > 1.2


## Um gesto raro a cada 5 a 11 s; troca de apoio e orelhas têm relógio próprio.
func _gestos(delta: float) -> void:
	_peso_prox -= delta
	if _peso_prox <= 0.0:
		_peso_prox = randf_range(2.2, 5.0)
		_peso.alvo = randf_range(-1.0, 1.0)
	_orelha_prox -= delta
	if _orelha_prox <= 0.0:
		_orelha_prox = randf_range(1.1, 4.2)
		if _bicho() and not _voa():
			var c = _c1 if randf() < 0.6 else _c2
			if c != null:
				c.impulso(randf_range(5.0, 9.0) * (1.0 if randf() < 0.5 else -1.0))
			if _c3 != null and randf() < 0.45:
				_c3.impulso(randf_range(2.5, 5.0) * (1.0 if randf() < 0.5 else -1.0))
	var livre := _parado()
	if _gt >= 0.0:
		var antes := _gt
		_gt += delta
		var meio := _gd * 0.55
		if livre and antes < meio and _gt >= meio:
			_auge_gesto()
		if _gt > _gd or not livre:
			_gt = -1.0
			_g_prox = randf_range(5.0, 11.0)
		else:
			_gk = maxf(minf(_gk + delta * 6.0, 1.0), 0.0) if _gt < _gd - 0.3 else move_toward(_gk, 0.0, delta * 4.0)
			return
	_gk = move_toward(_gk, 0.0, delta * 7.0)
	if livre:
		_g_prox -= delta
		if _g_prox <= 0.0:
			_g = randi() % 3
			_gt = 0.0
			_gd = randf_range(1.2, 2.0)


## Meio do gesto: o instante em que alguma coisa "acontece".
func _auge_gesto() -> void:
	match look:
		"arch":
			if _g == 1:
				a_twang = 0.45
				_arco.impulso(1.2)
			elif _g == 0 and _c2 != null:
				_c2.impulso(4.0)
		"coelho", "raposa", "lobo", "lobo_alfa", "filhote", "mastim", "lobinho":
			if _c1 != null and _c3 != null:
				_c1.impulso(7.0)
				_c3.impulso(-5.0)
		"javali", "javali_rei", "urso":
			_cab.impulso(3.0)
			_crina1.impulso(60.0)
		"corvo", "gaivota":
			_tor.impulso(-1.2)


# ---------------- arqueira: corda, mãos e arco ----------------

func _maos(delta: float) -> void:
	# depois de soltar, ignora quem ainda estiver empurrando `pull` até ele voltar a zero
	if _trava and pull < 0.1 and t > _trava_ate:
		_trava = false
	_puxa = 0.0 if _trava else clampf(pull, 0.0, 1.0)
	if _puxa_ant > 0.45 and _puxa < 0.15 and not _trava:
		_soltou(0.6 + a_power * 0.5)
	_puxa_ant = _puxa
	a_twang = move_toward(a_twang, 0.0, delta * 1.9)
	_alcanca = move_toward(_alcanca, 0.0, delta * 3.0) if _puxa > 0.05 else maxf(0.0, _alcanca - delta * 2.0)
	if _puxa > 0.02 or _alcanca > 0.05:
		# a mão está na corda: segue sem atraso
		_mp.y = lerpf(_mp.y, _puxa, 1.0 - exp(-delta * 45.0))
		_mp.v = 0.0
		_mg.y = move_toward(_mg.y, 1.0, delta * 15.0)
		_mg.v = 0.0
		_mg_espera = 0.1
		_mira_ate = t + 0.55
		_ult = t
	else:
		# soltou: a mão passa para trás da orelha e só depois desce
		_mg_espera -= delta
		_mp.passo(delta, 0.0 if _mg_espera < 0.02 else 1.12)
		if _mg_espera <= 0.0:
			_mg.passo(delta, 0.0)
	_mira.passo(delta, 1.0 if t < _mira_ate else 0.0)
	_arco.passo(delta, 0.0)


func _soltou(s: float) -> void:
	_trava = true
	_trava_ate = t + 0.12
	_puxa = 0.0
	_puxa_ant = 0.0
	_alcanca = 0.0
	a_twang = 1.0
	_mp.y = maxf(_mp.y, 0.85)
	_mp.v = 2.6 + 2.0 * s
	_mg_espera = 0.11
	_arco.impulso(5.0 + 3.0 * s)
	_tor.impulso(-(1.1 + 1.7 * s))
	_cab.impulso(1.4 * s)
	_rec.impulso(90.0 + 130.0 * s)
	_esc.impulso(-0.5 * s)
	if _c1 != null:
		_c1.impulso(-(3.0 + 5.0 * s) if look == "arch" else -2.0)
	if _c2 != null:
		_c2.impulso(-(4.0 + 5.0 * s))
	if _c3 != null:
		_c3.impulso(-6.0)


# ---------------- linha do tempo do ataque ----------------

static func _sai(k: float) -> float:
	return 1.0 - (1.0 - k) * (1.0 - k)


static func _macio(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


## Pose do golpe em u segundos. Cada bicho prepara, vai, encosta e VOLTA de um jeito próprio.
func _pose_ataque(u: float) -> void:
	var p: Array = ATTACK.get(look, ATK_PADRAO)
	var w: float = p[0]
	var o: float = p[1]
	var b: float = p[2]
	var h: float = p[6]
	var R: float = attack_reach if attack_reach >= 0.0 and float(p[3]) > 0.0 else float(p[3])
	var arc: float = p[4]
	var fase := 0
	var k := 0.0
	if u < w:
		k = u / maxf(w, 0.001)
	elif u < w + o:
		fase = 1
		k = (u - w) / o
	elif u < w + o + h:
		fase = 2
		k = (u - w - o) / maxf(h, 0.001)
	else:
		fase = 3
		k = clampf((u - w - o - h) / b, 0.0, 1.0)
	match look:
		"coelho", "filhote", "sapo":
			_ataque_coelho(fase, k, R, arc)
		"raposa":
			_ataque_raposa(fase, k, R, arc)
		"corvo", "gaivota":
			_ataque_corvo(fase, k, R, arc, float(p[5]))
		"javali", "javali_rei", "urso", "caranguejo":
			_ataque_javali(fase, k, R)
		"lobo", "lobo_alfa", "mastim", "lobinho":
			_ataque_lobo(fase, k, R, arc)
		_:
			if look in GENTE:
				_ataque_gente(fase, k, R, arc)


## Gente: arma o golpe, avança, desce a arma e volta de costas, sem dar as costas ao herói.
## _golpe: 1 = arma no alto, -1 = golpe no fim do arco.
var _golpe := 0.0


func _ataque_gente(fase: int, k: float, R: float, arc: float) -> void:
	var alada := look == "sombra_alada"
	match fase:
		0:
			_golpe = _sai(minf(1.0, k * 1.3))
			_ag = 0.55 * _macio(minf(1.0, k * 1.5))
			_px = (-24.0 if R > 0.0 else -8.0) * _sai(k)
			_py = (arc * _macio(k)) if alada else 0.0
			_inc = -0.10 * _golpe
			a_jaw = k
		1:
			var e := pow(k, 1.35)
			_px = lerpf(-24.0 if R > 0.0 else -8.0, R, e)
			_py = lerpf(arc, 0.0, e) if alada else 4.0 * arc * k * (1.0 - k)
			_golpe = 1.0 if k < 0.55 else lerpf(1.0, -1.0, _macio((k - 0.55) / 0.45))
			if look == "armadilheiro":
				_golpe = lerpf(1.0, -1.0, _macio(minf(1.0, k / 0.34)))      # solta cedo: a rede ainda vai voar
			_inc = lerpf(-0.10, 0.20, e)
			_corre_extra = 1.0 if R > 0.0 else 0.0
			a_jaw = 1.0
		2:
			_px = R
			_golpe = -1.0
			_inc = 0.20
		3:
			_px = R * (1.0 - _macio(k))
			_golpe = -1.0 * (1.0 - _macio(minf(1.0, k * 1.6)))
			_inc = 0.20 * (1.0 - _macio(minf(1.0, k * 2.0))) - 0.05 * sin(PI * k)
			_py = 4.0 * 14.0 * k * (1.0 - k) if R > 0.0 else 0.0
			a_jaw = 0.0


## Agacha, salta alto e leve, quica no alvo e volta em dois pulinhos.
func _ataque_coelho(fase: int, k: float, R: float, arc: float) -> void:
	var alto := 34.0 if look == "coelho" else 10.0
	match fase:
		0:
			_px = -14.0 * _sai(k)
			_ag = _macio(minf(1.0, k * 1.35)) * (1.0 - 0.6 * smoothstep(0.86, 1.0, k))
			_inc = 0.12 * _ag
		1:
			_px = lerpf(-14.0, R, k)                 # no ar a velocidade horizontal não muda
			_py = 4.0 * arc * k * (1.0 - k) + alto * k
			_inc = lerpf(-0.42, 0.3, k)
			a_jaw = 1.0
		2:
			_px = R
			_py = alto
			_inc = 0.3
		3:
			a_jaw = maxf(0.0, 1.0 - k * 4.0)
			if k < 0.5:
				var q := k / 0.5
				_px = lerpf(R, R * 0.4, q)
				_py = alto * (1.0 - q) + 4.0 * 40.0 * q * (1.0 - q)
				_inc = lerpf(-0.3, 0.08, q)
			elif k < 0.6:
				_px = R * 0.4
				_ag = 0.8 * sin(PI * (k - 0.5) / 0.1)
			else:
				var q2 := (k - 0.6) / 0.4
				_px = lerpf(R * 0.4, 0.0, q2)
				_py = 4.0 * 24.0 * q2 * (1.0 - q2)
				_inc = -0.14 * sin(PI * q2)


## Recua, CONGELA um instante, dispara rente ao chão; volta trotando de costas e se vira no fim.
func _ataque_raposa(fase: int, k: float, R: float, arc: float) -> void:
	match fase:
		0:
			_px = -32.0 * _sai(minf(1.0, k / 0.68))
			_ag = _macio(minf(1.0, k / 0.6))
			_inc = 0.07 * _ag
			a_jaw = 0.35 * _ag
		1:
			var e := pow(k, 1.45)
			_px = lerpf(-32.0, R, e)
			_py = arc * sin(PI * k)
			_inc = lerpf(-0.08, 0.1, k)
			_corre_extra = 1.0
			a_jaw = 1.0
		2:
			_px = R
			_inc = 0.12
			a_jaw = 0.1
		3:
			a_jaw = 0.0
			if k < 0.14:
				_px = R - 16.0 * _sai(k / 0.14)
				_inc = 0.12 * (1.0 - k / 0.14)
				_vira_alvo = -1.0 if k > 0.05 else 1.0
			else:
				var q := (k - 0.14) / 0.86
				_px = (R - 16.0) * (1.0 - _macio(minf(1.0, q / 0.86)))
				_vira_alvo = -1.0 if q < 0.84 else 1.0
				_corre_extra = 0.7 * (1.0 - smoothstep(0.75, 0.95, q))
				_olha_alvo = 1.0 if q > 0.12 and q < 0.55 else 0.0     # espia por cima do ombro


## Sobe, fecha as asas e mergulha em curva; sai POR CIMA, sem frear, e dá a volta.
func _ataque_corvo(fase: int, k: float, R: float, arc: float, mergulho: float) -> void:
	match fase:
		0:
			_px = -20.0 * _sai(k)
			_py = arc * _sai(k)
			_inc = -0.24 * _sai(k)
			_ag = k
		1:
			var e := pow(k, 1.3)
			_px = lerpf(-20.0, R, e)
			_py = lerpf(arc, -mergulho, sin(e * PI * 0.5))
			_inc = 0.62 * sin(PI * minf(1.0, k * 1.15)) + 0.1
			_asa_fecha = 1.0
			a_jaw = k
		2, 3:
			var P1 := Vector2(R + 70.0, 40.0)
			var P2 := Vector2(R * 0.62, 104.0)
			var q := _bez(Vector2(R, -mergulho), P1, P2, Vector2.ZERO, k * (1.7 - 0.7 * k))
			_px = q.x
			_py = q.y
			_vira_alvo = -1.0 if k > 0.16 and k < 0.84 else 1.0
			_inc = -0.45 * (1.0 - smoothstep(0.0, 0.4, k)) + 0.12 * smoothstep(0.6, 0.8, k) * (1.0 - k)
			a_jaw = maxf(0.0, 1.0 - k * 5.0)


## Raspa o chão duas vezes, vai em linha reta, fica preso no choque e volta de ré, bufando.
func _ataque_javali(fase: int, k: float, R: float) -> void:
	match fase:
		0:
			_px = -20.0 * _macio(k)
			_ag = _macio(minf(1.0, k * 1.6))
			_inc = 0.06 * _ag
			_pata = absf(sin(k * PI * 2.0)) * (1.0 - smoothstep(0.9, 1.0, k))
		1:
			_px = lerpf(-20.0, R, pow(k, 1.6))
			_py = absf(sin(k * PI * 2.0)) * 6.0
			_inc = 0.07
			_corre_extra = 1.0
			a_jaw = k
		2:
			_px = R + 5.0 * sin(k * PI * 3.0) * (1.0 - k)
			_inc = 0.12
		3:
			_px = R * (1.0 - _macio(k))
			_py = absf(sin(PI * 3.0 * k)) * 6.0 * (1.0 - k * 0.5)
			_inc = -0.05 * sin(PI * k)
			_corre_extra = 0.35 * (1.0 - k)
			a_jaw = 0.0


## Baixa a cabeça, salta para morder, sacode a presa e recua passo a passo sem tirar o olho.
func _ataque_lobo(fase: int, k: float, R: float, arc: float) -> void:
	match fase:
		0:
			_px = -22.0 * _sai(k)
			_ag = _macio(minf(1.0, k * 1.3))
			_inc = 0.08 * _ag
			a_jaw = 0.45 * k
		1:
			_px = lerpf(-22.0, R, pow(k, 1.2))
			_py = 4.0 * arc * k * (1.0 - k) + 24.0 * k
			_inc = lerpf(-0.32, 0.18, k)
			a_jaw = 1.0
		2:
			_px = R
			_py = 24.0
			_inc = 0.18 + sin(k * TAU * 1.5) * 0.09
			a_jaw = 0.12                             # fechou a boca: mordida
		3:
			a_jaw = 0.4 * (1.0 - k)
			if k < 0.26:
				var q := k / 0.26
				_px = lerpf(R, R * 0.8, q)
				_py = 24.0 * (1.0 - q * q)
				_inc = lerpf(0.1, -0.06, q)
			else:
				var q2 := (k - 0.26) / 0.74
				_px = R * 0.8 * (1.0 - _macio(q2))
				_ag = 0.45 * (1.0 - q2)
				_corre_extra = 0.3 * (1.0 - q2)


# ---------------- fuga: ninguém morre, todos são espantados ----------------

## Devolve quanto a cabeça olha para trás.
func _pose_fuga(u: float, delta: float) -> float:
	var t0 := 0.44 if _fuga_chefe else 0.09
	var td := 0.2 if _fuga_chefe else 0.15
	if u < t0:
		_ag = 0.55
		if _fuga_chefe:
			# chefe cambaleia e sacode a cabeça antes de aceitar
			_px = -26.0 * _sai(u / t0)
			_inc = sin(u * 24.0) * 0.07 * (1.0 - u / t0 * 0.6)
		return 0.0
	var q := (u - t0) / td
	if q < 1.0:
		_py = 4.0 * (22.0 if _fuga_chefe else 38.0) * q * (1.0 - q)
	_vira_alvo = -1.0 if q > 0.2 else 1.0
	_px = -26.0 if _fuga_chefe else 0.0
	var r := u - t0 - td * 0.6
	if r <= 0.0:
		return 0.0
	_corre_extra = 1.0
	var chao := true
	match look:
		"coelho":
			_px -= minf(2300.0 * r * r, 1500.0 * r)
			_py += absf(sin(r * PI / 0.17)) * 40.0
		"filhote":
			_px -= 1900.0 * r * r
		"raposa":
			_px -= minf(3000.0 * r * r, 1500.0 * r)
			_inc = 0.06
		"corvo", "gaivota":
			chao = false
			_px -= 1700.0 * r * r + 120.0 * r
			_py += 820.0 * pow(r, 1.5)
			_inc = -0.2
			_vira_alvo = -1.0
			if _moeda and r > 0.05:
				_moeda = false
				_jogar(2, Vector2(-10, -90), Vector2(-60, -260), 10.0, Color("f2c037"), 1.2)
				for i in 4:
					_jogar(3, Vector2(randf_range(-30, 30), -130), Vector2(randf_range(-160, 160), randf_range(-160, 40)), 13.0, Color("3c4458"), 0.9)
		"javali", "javali_rei", "urso":
			# patina no lugar e só depois arranca
			var e := maxf(0.0, r - 0.09)
			_px -= minf(2700.0 * e * e, 1300.0 * e)
			_inc = 0.09 * (1.0 - smoothstep(0.0, 0.2, e))
		_:
			_px -= minf(2900.0 * r * r, 1500.0 * r)
			_ag = 0.3
	if chao and fmod(r, 0.055) < delta and _solta.size() < 26:
		var px := -_fwd() * face * absf(_px)
		_jogar(1, Vector2(px * big + _fwd() * face * 10.0, -6), Vector2(_fwd() * face * randf_range(30, 120), randf_range(-70, -20)), randf_range(11, 19), Color(_nevoa, 0.6) if _nevoa.a > 0.0 else Color(0.86, 0.79, 0.66, 0.6), 0.45)
	return 1.0 if r > 0.06 and r < 0.42 else 0.0


## Vitória: agacha, salta, pousa amassando; intervalos e alturas nunca iguais.
func _pose_pulo(delta: float) -> void:
	if _pulo < 0.0:
		_pulo_prox -= delta
		if a_cel > 0.4 and _pulo_prox <= 0.0 and not dead:
			_pulo = 0.0
		return
	_pulo += delta
	var dur := 0.3 + _pulo_h * 0.0042
	if _pulo < 0.12:
		_ag = maxf(_ag, _macio(_pulo / 0.12))
	else:
		var k := (_pulo - 0.12) / dur
		if k >= 1.0:
			_pulo = -1.0
			_pulo_h = randf_range(12.0, 34.0)
			_pulo_prox = randf_range(0.1, 1.1)
		else:
			_py += 4.0 * _pulo_h * k * (1.0 - k)


# ---------------- física ----------------

func _fisica(delta: float) -> void:
	_rec.passo(delta, 0.0)
	_px -= _rec.y
	var esc := Vector2(maxf(absf(scale.x), 0.01), maxf(absf(scale.y), 0.01))
	var r := position / esc + Vector2(_fwd() * face * _px * big, -_py * big)
	if _pr == Vector2.INF or r.distance_to(_pr) > 260.0:
		_pr = r                                       # teleporte (criação, troca de tela)
		_vw = Vector2.ZERO
		_aw = Vector2.ZERO
	var v := ((r - _pr) / delta).limit_length(2200.0)
	_pr = r
	var suav := 1.0 - exp(-delta * 42.0)
	var va := _vw
	_vw = _vw.lerp(v, suav)
	_aw = _aw.lerp((_vw - va) / delta, suav)
	# pouso
	if _py_ant > 3.0 and _py <= 1.0 and _fuga < 0.0:
		_pousou(clampf(_vw.y / 700.0, 0.25, 1.0))
	_py_ant = _py
	# corrida: pernas acompanham a velocidade no chão
	var no_chao := 1.0 if _py < 8.0 else 0.0
	var alvo_c := maxf(clampf(absf(_vw.x) / big / 380.0, 0.0, 1.0) * no_chao, maxf(_corre_extra, anda))
	_corre = move_toward(_corre, alvo_c, delta * 9.0)
	_gait += delta * (1.5 + 21.0 * _corre)
	# corpo: freada joga para a frente, arrancada para trás
	var vl := Vector2(_vw.x * face * (1.0 if _vira >= 0.0 else -1.0), _vw.y) / big
	var al := Vector2(_aw.x * face * (1.0 if _vira >= 0.0 else -1.0), _aw.y) / big
	var frente := al.x * _fwd()
	var alvo_t := clampf(-frente * 0.000016, -0.13, 0.13) + _peso.passo(delta) * 0.014 * bob_amp
	var alvo_k := 0.0
	if look == "arch":
		alvo_t += -0.075 * _puxa - 0.09 * a_cel + 0.05 * _ag + 0.17 * _abat - 0.17 * a_hurt
		alvo_k = -_tor.y * 0.5 + _look.y * 0.1 + 0.03 * _puxa - 0.1 * a_cel + 0.26 * _abat + (0.2 * _gk if _g == 2 else 0.0)
	elif _bicho():
		alvo_k += 0.035 * (_resp - 0.4) + 0.02 * _peso.y * bob_amp
	_tor.passo(delta, alvo_t)
	_cab.passo(delta, alvo_k)
	_esc.passo(delta, 1.0)
	_trem += delta / maxf(Engine.time_scale, 0.01)
	# cadeias
	var ven := 0.05 * minf(bob_amp, 1.0)
	var giro: float = _tor.v
	match look if _rig != null else "":
		"arch":
			_c1.desvio = _tor.y * 0.55 + 0.1 * a_cel
			_c1.passo_v(delta, vl, al, ven, giro)
			_c2.desvio = -0.12 * a_power
			_c2.passo_v(delta, vl, al, ven * 0.8, giro + _cab.v)
			_c3.passo_v(delta, vl, al, ven, giro + _cab.v)
		"coelho":
			var baixa := 0.62 * _tenso() + 0.3 * a_hurt
			_c1.desvio = baixa
			_c2.desvio = baixa * 0.9
			_c1.passo_v(delta, vl, al, ven * 0.7, -giro - _cab.v)
			_c2.passo_v(delta, vl, al, ven * 0.7, -giro - _cab.v)
			_c3.passo_v(delta, vl, al, 0.0, -giro)
		"cardo", "iris", "sombra", "sombra_alada", "cavaleiro", "coracao_fungico":
			if _c1 != null:
				_c1.desvio = -0.10 * clampf(_corre, 0.0, 1.0) - 0.12 * a_hurt
				_c1.passo_v(delta, vl, al, ven * 1.4, giro)
		"raposa", "lobo", "lobo_alfa", "javali", "javali_rei", "filhote", "mastim", "lobinho", "urso":
			var o := 0.75 * _tenso() + 0.45 * a_hurt + 0.5 * clampf(-mood, 0.0, 1.0)
			if _fuga >= 0.0:
				o = 0.8
			for q in [[_c1, 1.0], [_c2, 0.92]]:
				if q[0] != null:
					q[0].desvio = minf(o, 0.55) * q[1]
					q[0].passo_v(delta, vl, al, ven * 0.6, -giro - _cab.v)
			if _c3 == null:
				pass
			elif look == "raposa":
				_c3.desvio = -0.12 * _tenso()
			elif look in ["lobo", "lobo_alfa", "mastim"]:
				# cauda sobe rígida quando ameaça; vai para baixo da barriga quando foge
				_c3.desvio = 0.42 if _fuga >= 0.0 else -0.34 * _tenso()
			if _c3 != null:
				_c3.passo_v(delta, vl, al, ven * (3.4 if look == "raposa" else 2.6), -giro)
	if _voa() or look == "sombra_alada":
		var bate := 8.5 + 6.0 * _tenso() + (13.0 if _fuga >= 0.0 else 0.0) + (7.0 if _atk > attack_lead() else 0.0) + clampf(-_vw.y * 0.012, 0.0, 6.0)
		_asa = fmod(_asa + delta * bate, TAU)
	if look.begins_with("javali") and maxf(_pata, _raspa()) > 0.6 and randf() < delta * 16.0:
		_jogar(1, Vector2(_node_x() - 20.0 * face, -5), Vector2(randf_range(50, 150) * face, randf_range(-90, -30)), randf_range(8, 15), Color(0.8, 0.7, 0.54, 0.6), 0.5)
	var jato := clampf(-vl.x * 0.018, -16.0, 16.0)
	_crina1.passo(delta, jato)
	_crina2.passo(delta, jato)


func _node_x() -> float:
	return _fwd() * face * _px * big


func _pousou(f: float) -> void:
	_esc.y = minf(_esc.y, 1.0 - 0.17 * f)
	_esc.v = -1.2 * f
	_cab.impulso((1.6 if look == "arch" else -2.4) * f)
	for c in [_c1, _c2, _c3]:
		if c != null:
			c.impulso(-5.0 * f)
	if not _voa():
		var x := _fwd() * face * _px * big
		for s in [-1.0, 1.0]:
			_jogar(1, Vector2(x + s * 16.0, -4), Vector2(s * randf_range(60, 130), randf_range(-40, -10)), randf_range(8, 14), Color(_nevoa, 0.5) if _nevoa.a > 0.0 else Color(0.86, 0.79, 0.66, 0.5), 0.4)


func _olhar(delta: float) -> void:
	# segue um ponto por um tempo, depois volta para a frente
	if _look_timer > 0.0:
		_look_timer -= delta
		var hp := _head()
		var lp := to_local(_look_pt)
		var d := lp - Vector2(hp.x * face * big, hp.y * big)
		d.x *= face
		if d.length() > 1.0:
			_look_goal = d.normalized()
	else:
		_look_goal = Vector2(_fwd(), 0.05)
		if _gk > 0.05:
			if _g == 2:
				_look_goal = Vector2(_fwd() * 0.5, 0.9)        # olha para o tabuleiro
			elif _g == 0 and look != "arch":
				_look_goal = Vector2(-_fwd() * 0.6, -0.2)
	_look = _look.lerp(_look_goal, clampf(delta * 14.0, 0.0, 1.0))


# ---------------- coisinhas soltas ----------------

func _jogar(tipo: int, p: Vector2, v: Vector2, tam: float, cor: Color, vida: float) -> void:
	if _solta.size() < 40:
		_solta.append([tipo, p, v, randf() * TAU, randf_range(-9.0, 9.0), 0.0, vida * randf_range(0.8, 1.2), tam, cor])


func _palha(c: Vector2, n: int, forca: float) -> void:
	for i in n:
		var a := randf() * TAU
		var d := Vector2.from_angle(a)
		_jogar(0, c + d * randf_range(48.0, 68.0), Vector2(d.x * 130.0 + 70.0, d.y * 110.0 - 190.0) * randf_range(0.4, 1.2) * forca, randf_range(7.0, 14.0), PALHA.darkened(randf_range(0.0, 0.25)), 1.1)


## Rastro do espectro quando avança ou recua depressa: névoa que fica para trás no caminho.
func _rastro_frio() -> void:
	if _nevoa.a > 0.0 and absf(_vw.x) > 420.0 and _solta.size() < 14:
		_jogar(1, Vector2(_node_x() + randf_range(-20, 20), -(_py + randf_range(20, 130)) * big), Vector2(-_vw.x * 0.05, randf_range(-26, 6)), randf_range(16, 26), Color(_nevoa, 0.42), 0.42)


func _passo_solta(delta: float) -> void:
	_rastro_frio()
	for i in range(_solta.size() - 1, -1, -1):
		var s: Array = _solta[i]
		s[5] += delta
		if s[5] >= s[6]:
			_solta.remove_at(i)
			continue
		var v: Vector2 = s[2]
		match int(s[0]):
			0:
				v = v * exp(-1.6 * delta) + Vector2(0, 620.0 * delta)
			1:
				v *= exp(-3.4 * delta)
			2:
				v.y += 1300.0 * delta
			3:
				v = v * exp(-3.0 * delta) + Vector2(cos(s[5] * 7.0 + s[7]) * 240.0 * delta, 260.0 * delta)
		s[1] += v * delta
		s[3] += s[4] * delta
		if s[0] != 1 and s[1].y > -3.0 and v.y > 0.0:
			s[1].y = -3.0
			v = Vector2(v.x * 0.45, -v.y * 0.35 if v.y > 60.0 else 0.0)
			s[4] *= 0.3
		s[2] = v


# ======================================================================
# API de animação
# ======================================================================

func anticipate(on: bool) -> void:
	if _tw_ant and _tw_ant.is_valid():
		_tw_ant.kill()
	if absf(a_ant - (1.0 if on else 0.0)) < 0.01:
		return
	_tw_ant = create_tween()
	_tw_ant.tween_property(self, "a_ant", 1.0 if on else 0.0, 0.28 if on else 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Tempo de play_attack() até o contato.
func attack_lead() -> float:
	var p: Array = ATTACK.get(look, ATK_PADRAO)
	return float(p[0]) + float(p[1])


func play_attack() -> float:
	if look == "arch":
		return shoot_pose(0.6)
	if look == "oren":
		return shoot_pose(0.8)
	var p: Array = ATTACK.get(look, ATK_PADRAO)
	var lead := attack_lead()
	var resto: float = float(p[6]) + float(p[2])
	if _tw and _tw.is_valid():
		_tw.kill()
	_ult = t
	_tw = create_tween()
	if look in ALVOS:
		_tw.tween_callback(_emit_hit)
		_tw.tween_callback(_kick_wobble.bind(0.25))
		_tw.tween_interval(resto)
		return lead + resto
	_atk = 0.0
	_tw.tween_property(self, "_atk", lead, lead)
	_tw.tween_callback(_contato)
	_tw.tween_property(self, "_atk", lead + resto, resto)
	_tw.tween_callback(_fim_ataque)
	return lead + resto


func _contato() -> void:
	# o choque amassa quem bate e joga orelhas, crina e cauda para a frente
	if not _voa():
		_esc.y = 0.86
		_esc.v = 0.0
	_cab.impulso(3.0)
	for c in [_c1, _c2, _c3]:
		if c != null:
			c.impulso(-7.0)
	_crina1.impulso(-120.0)
	_crina2.impulso(-90.0)
	_emit_hit()


func _fim_ataque() -> void:
	_atk = -1.0
	_golpe = 0.0
	a_jaw = 0.0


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
	_wob.impulso(v * (3.4 if look == "alvo" else -2.6))
	_disco.impulso(v * 5.0)


func hurt(strength: float) -> void:
	var s := clampf(strength, 0.0, 1.5)
	_hurt_stamp = t
	_ult = t
	_start_flash()
	if _fuga >= 0.0 or _cai >= 0.0:
		return
	a_hurt = clampf(0.45 + 0.55 * s, 0.0, 1.0)
	if _tw_dor and _tw_dor.is_valid():
		_tw_dor.kill()
	_tw_dor = create_tween()
	_tw_dor.tween_property(self, "a_hurt", 0.0, 0.34 + 0.2 * s).set_delay(0.06 + 0.1 * s)
	_trem = 0.0
	_trem_a = 3.0 + 3.5 * s
	if look in ALVOS:
		_kick_wobble(0.5 + 0.6 * s)
		_palha(HEAD[look], 3 + int(4.0 * s), 0.7 + 0.5 * s)
		if _stuck.size() < 6:
			_stuck.append(Vector3(randf_range(-34, 34), randf_range(-30, 30), t))
		return
	# pose de pancada no MESMO quadro (para longe do golpe); as molas trazem de volta.
	# Golpes seguidos renovam a pose, não acumulam.
	_rec.y = maxf(_rec.y, 10.0 + 16.0 * s)
	_rec.v = 60.0 * s
	_tor.y = minf(_tor.y, -(0.09 + (0.28 if look == "arch" else 0.15) * s))
	_tor.v = 0.0
	_esc.y = minf(_esc.y, 0.93 - 0.07 * s)
	_cab.impulso((4.0 if look == "arch" else 5.0) * s)
	var sinal := 1.0 if look == "arch" else -1.0
	for c in [_c1, _c2, _c3]:
		if c != null:
			c.impulso(sinal * (4.0 + 6.0 * s))
	_crina1.impulso(110.0 * s)
	_crina2.impulso(80.0 * s)


## Tremor só no eixo do golpe, em tempo real: +, -, +, - e acabou.
func _tremor() -> float:
	const SEQ := [1.0, -0.7, 0.45, -0.25]
	var i := int(_trem / 0.034)
	return _trem_a * float(SEQ[i]) if i < SEQ.size() else 0.0


func defeat(expel: bool) -> float:
	for w in [_tw, _tw_ant]:
		if w and w.is_valid():
			w.kill()
	_atk = -1.0
	_golpe = 0.0
	a_ant = 0.0
	a_jaw = 0.0
	_tw = create_tween()
	if look in ALVOS:
		_cai = 0.0
		_tomba = _wob.y * (0.4 if look == "alvo" else 1.0)
		_tomba_v = 1.2
		_palha(HEAD[look], 12, 1.2)
		_tw.tween_interval(0.72)
		_tw.tween_property(self, "modulate:a", 0.0, 0.24)
		return 1.0
	if look == "arch" or look == "oren":
		_tw.tween_property(self, "a_dizzy", 1.0, 0.15)
		_tw.parallel().tween_property(self, "a_hurt", 1.0, 0.1)
		_tw.tween_interval(0.45)
		_tw.tween_property(self, "a_fall", 1.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.12)
		return 1.0
	hurt(1.0)
	# olhos espremidos só no susto; depois arregala e corre
	if _tw_dor and _tw_dor.is_valid():
		_tw_dor.kill()
	_tw_dor = create_tween()
	_tw_dor.tween_property(self, "a_hurt", 0.0, 0.14).set_delay(0.25 if expel else 0.05)
	_fuga = 0.0
	_fuga_chefe = expel
	if expel:
		_tw.tween_property(self, "a_dizzy", 1.0, 0.1)
		_tw.tween_interval(0.26)
		_tw.tween_property(self, "a_dizzy", 0.0, 0.12)
		_tw.tween_interval(0.6)
	else:
		_tw.tween_interval(0.66)
	_tw.tween_property(self, "modulate:a", 0.0, 0.2)
	return 1.3 if expel else 1.0


func celebrate(on := true) -> void:
	if on:
		_pulo_h = 38.0
		_pulo_prox = 0.0
		_ult = t
	var tw := create_tween()
	tw.tween_property(self, "a_cel", 1.0 if on else 0.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if on:
		mood = 1.0


func look_at_point(p: Vector2) -> void:
	_look_pt = p
	_look_timer = 1.4


func _head() -> Vector2:
	return HEAD_PECA.get(peca, HEAD.get(look, Vector2(0, -120)))


func head_point() -> Vector2:
	var hp := _head()
	return to_global(Vector2(hp.x * face * big, hp.y * big))


## Puxa e solta. Ergue o arco e busca a corda (antecipação), puxa, segura um instante, solta.
func shoot_pose(strength := 0.5) -> float:
	var s := clampf(strength, 0.0, 1.5)
	var certeiro := s >= 0.95
	var busca := 0.055
	var draw_t := 0.08 + 0.07 * s
	var hold := 0.045
	if certeiro:
		busca = 0.08
		draw_t = 0.36
		hold = 0.14
	if _tw and _tw.is_valid():
		_tw.kill()
	_ult = t
	_trava = false
	_alcanca = 1.0
	_mira_ate = t + 1.0
	_mira.impulso(3.0)
	_tor.impulso(0.5)                            # vai um pouco à frente antes de puxar
	_tw = create_tween()
	_tw.tween_interval(busca)
	_tw.tween_property(self, "pull", 1.0, draw_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if certeiro:
		_tw.parallel().tween_property(self, "a_power", 1.0, draw_t)
	_tw.tween_interval(hold)
	_tw.tween_callback(_release.bind(s))
	_tw.tween_property(self, "a_power", 0.0, 0.35)
	return busca + draw_t + hold + 0.3


func _release(s: float) -> void:
	if segura and pull > 0.5 and not _trava:
		# quem chamou está mirando: a corda fica puxada até pull voltar a zero
		_tw.kill()
		_tw = create_tween()
		_tw.tween_interval(6.0)
		_tw.tween_callback(func(): pull = 0.0)
		hit_frame.emit()
		return
	pull = 0.0
	if not _trava:
		_soltou(s)
	hit_frame.emit()


# ---------------- alvos de treino ----------------

func _fisica_alvo(delta: float) -> void:
	if look == "alvo":
		_wob.ajusta(2.3, 0.12, 0.0)
	else:
		_wob.ajusta(0.75, 0.09, 0.0)             # pêndulo de verdade: lento e demorado
	_wob.passo(delta, sin(t * 1.1) * (0.008 if look == "alvo" else 0.05))
	_disco.passo(delta, 0.0)
	if _cai < 0.0:
		return
	_cai += delta
	if look == "alvo":
		# o poste tomba acelerando e quica no chão
		if _cai > 0.06:
			_tomba_v += 26.0 * sin(clampf(_tomba + 0.12, 0.05, 1.5)) * delta
			_tomba += _tomba_v * delta
		if _tomba > 1.34:
			_tomba = 1.34
			if not _caiu_chao:
				_caiu_chao = true
				_palha(Vector2(150, -20), 14, 0.9)
				for i in 4:
					_jogar(1, Vector2(70 + i * 40, -6), Vector2(randf_range(-60, 90), -40), 18.0, Color(0.86, 0.79, 0.66, 0.55), 0.5)
			_tomba_v = -_tomba_v * 0.3 if _tomba_v > 0.8 else 0.0
		return
	# balanço: uma corda arrebenta, o alvo pende pela outra e cai rolando
	if _cai < 0.24:
		_tomba_v += -34.0 * sin(_tomba + 0.2) * delta
		_tomba += _tomba_v * delta
		var piv := Vector2(22, -232)
		_solto = piv + (Vector2(0, -122) - piv).rotated(_tomba)
		_solto_v = Vector2(60.0, 40.0)
		_solto_r = _tomba
		_solto_w = _tomba_v
	else:
		_solto_v.y += 1900.0 * delta
		_solto += _solto_v * delta
		_solto_r += _solto_w * delta
		if _solto.y > -56.0 and _solto_v.y > 0.0:
			_solto.y = -56.0
			_solto_v = Vector2(190.0, -_solto_v.y * 0.32 if _solto_v.y > 160.0 else 0.0)
			_solto_w = 3.4
			if not _caiu_chao:
				_caiu_chao = true
				_palha(Vector2(_solto.x, -30), 10, 0.8)


func _bez(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, s: float) -> Vector2:
	var u := 1.0 - s
	return p0 * u * u * u + p1 * 3.0 * u * u * s + p2 * 3.0 * u * s * s + p3 * s * s * s


func _closed() -> bool:
	return dead or a_hurt > 0.35 or a_fall > 0.05 or (t > _blink_next and t < _blink_next + 0.13)


## Cristal de geada já existe acima; daqui para baixo, curvas e transformações da pose.


## Passada: no chão acompanha a velocidade; no ar, traseira estica para trás e dianteira para a frente.
func _leg_swing(phase: float, amp := 1.0) -> Vector2:
	var k := clampf(_corre, 0.0, 1.0) * amp
	var s := Vector2(sin(_gait + phase) * (15.0 + 9.0 * k) * k, -maxf(0.0, cos(_gait + phase)) * (11.0 + 7.0 * k) * k)
	var ar := clampf((_py - 5.0) / 22.0, 0.0, 1.0) * amp if not _voa() else 0.0
	if ar > 0.0:
		var tras := 1.0 if phase < PI * 0.9 else -1.0
		s = s.lerp(Vector2(-_fwd() * tras * 19.0, -11.0), ar)
	return s


# ======================================================================
# Desenho principal
# ======================================================================

func _draw() -> void:
	_monta()
	if _rig == null:
		return
	var fwd := _fwd()
	var alvo := look in ALVOS
	var node_dx := fwd * face * _px * big
	# sombra no chão: encolhe e clareia com a altura
	var sw: float = SOMBRA_PECA.get(peca, SHADOW_W.get(look, 60.0)) * big * absf(squash.x)
	var fly := 0.55 if _voa() else 1.0
	var sh := clampf(1.0 - maxf(0.0, _py) / 180.0, 0.35, 1.0) * fly
	# espectro não pisa: boia devagar, com a sombra fraca embaixo
	var boia := 0.0
	if _nevoa.a > 0.0:
		boia = (7.0 + 4.0 * sin(t * 1.45)) * (1.0 - a_fall)
		sh *= 0.72
	_ar = 1.0 if _voa() else clampf(_py / 26.0, 0.0, 1.0)
	_corpo_ang = _inc * (1.0 - _ar) + _tor.y
	# corpo: respiração, agachado, mola de amassar
	var e: float = clampf(_esc.y, 0.6, 1.4)
	var sy := squash.y * big * e * (1.0 + (0.012 if look == "arch" else 0.026) * _resp) * (1.0 - 0.75 * a_fall)
	var sx := squash.x * big / sqrt(e) * (1.0 - (0.006 if look == "arch" else 0.012) * _resp) * (1.0 + 0.25 * a_fall)
	var lado := 1.0 if _vira >= 0.0 else -1.0
	sx *= lado * maxf(absf(_vira), 0.42) * face      # nunca fica fino como papel ao virar
	# o corpo inclina sobre os pés (nas peças); a raiz só gira no ar
	var ang: float = _inc * _ar + (_tor.y if _voa() else 0.0)
	ang += sin(t * 9.0) * 0.08 * a_dizzy
	ang *= fwd * face * lado
	# arrepio de quem está para atacar: vem em ondas, não o tempo todo
	var arrepio := a_ant * maxf(0.0, sin(t * 1.9) * sin(t * 3.07))
	var treme := Vector2(sin(t * 61.0) * 2.2 * arrepio - fwd * face * _tremor(), 0.0)
	# estica na direção da velocidade e afina no outro eixo
	var est := Transform2D.IDENTITY
	var vel := _vw.length() / big
	var k := clampf((vel - 280.0) / 1500.0, 0.0, 1.0) * 0.17
	if k > 0.004 and not alvo:
		var d := _vw.normalized()
		var n := d.orthogonal()
		var c := k / (1.0 + k)
		est.x = Vector2(1.0 + k * d.x * d.x - c * n.x * n.x, k * d.x * d.y - c * n.x * n.y)
		est.y = Vector2(k * d.x * d.y - c * n.x * n.y, 1.0 + k * d.y * d.y - c * n.y * n.y)
	# no ar gira pelo centro do corpo; no chão, pelos pés
	var piv := Vector2(0, -58.0 * big * clampf(_py / 26.0, 0.0, 1.0))
	_base_xf = Transform2D(0.0, Vector2(node_dx, -(_py + boia) * big) + treme + piv) * est * Transform2D(ang, -piv.rotated(ang)) * Transform2D(0.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
	_draw_rig(_base_xf, Vector2(node_dx, 0), sw * sh)
	if not _solta.is_empty():
		_solta_rig()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ======================================================================
# Bonecos de peças 3D (rig.gd): a mesma física, aplicada em ossos
# ======================================================================

## Altura (px do desenho) do chão ao topo da cabeça em cada personagem.
const ALTURA := {
	"arch": 213.0, "oren": 240.0, "coelho": 128.0, "raposa": 134.0, "corvo": 176.0, "javali": 126.0,
	"javali_rei": 136.0, "lobo": 144.0, "lobo_alfa": 158.0, "filhote": 116.0, "alvo": 235.0, "alvo2": 246.0,
	"lebre": 138.0, "marmota": 108.0, "texugo": 104.0, "lince": 132.0, "leopardo": 138.0, "dente_frio": 176.0,
	"gaviao": 168.0, "aguia": 184.0, "abutre": 180.0, "morcego": 150.0, "auroque_branco": 170.0, "cervo": 140.0,
	"cabra": 132.0, "aranha_albina": 110.0, "escorpiao": 138.0, "centopeia": 96.0, "moreia": 150.0, "polvo": 140.0,
	"grilo": 122.0, "salamandra": 92.0, "cavaleiro": 246.0, "cavalo": 236.0, "cavalo_natal": 236.0, "coracao_fungico": 326.0,
}
const K_PADRAO := 0.395     # px do desenho por px do quadro mestre nos personagens sem altura própria

var _rig: Rig
var _k := 0.4               # px do desenho por px do quadro mestre
var _corpo_ang := 0.0       # inclinação do corpo com os pés no chão
var _ar := 0.0              # 0 no chão, 1 no ar


## Cadeias no compasso das peças: ângulo de repouso = o do desenho neutro.
func _monta_rig() -> void:
	_rig = null
	if not Rig.existe(peca):
		push_warning("sem peças para " + peca + " em art/pers")
		return
	_rig = Rig.new()
	if not _rig.abre(peca):
		_rig = null
		return
	if ALTURA.has(peca):
		_k = float(ALTURA[peca]) / _rig.altura
	elif ALTURA.has(look):
		_k = float(ALTURA[look]) / _rig.altura
	else:
		_k = K_PADRAO
	if look == "arch":
		veste_equipamento()
	match look:
		"arch":
			_c1 = _cadeia_de(["capa1", "capa2", "capa3"], 2.9, 0.27, 0.32)
			_c1.arrasto = 0.00036
			_c1.inercia = 0.00004
			_c2 = _cadeia_de(["ponta1", "ponta2"], 3.4, 0.22, 0.7)
			_c3 = _cadeia_de(["aljava"], 5.5, 0.3, 0.2)
		"coelho":
			_c1 = _cadeia_de(["orelha_f1", "orelha_f2"], 4.6, 0.2, 0.9)
			_c2 = _cadeia_de(["orelha_t1", "orelha_t2"], 3.9, 0.2, 0.9)
			_c3 = _cadeia_de(["rabo"], 5.0, 0.22, 0.5)
		"cavaleiro":
			_c1 = _cadeia_de(["capa1", "capa2"], 2.6, 0.27, 0.42)
			_rig.veste("espada" if arma == "espada" else "", ["arma"])
		"cardo", "iris", "sombra", "sombra_alada", "guarda", "arqueiro":
			if _rig.tem("capa1") and _rig.tem("capa2"):
				_c1 = _cadeia_de(["capa1", "capa2"], 2.6, 0.27, 0.34)
		"raposa", "lobo", "lobo_alfa", "mastim", "lobinho":
			_c1 = _cadeia_de(["orelha_f"], 5.6, 0.24, 0.7)
			_c2 = _cadeia_de(["orelha_t"], 4.9, 0.24, 0.7)
			_c3 = _cadeia_de(["cauda1", "cauda2", "cauda3"], 2.5, 0.24, 0.55)
			_c3.arrasto = 0.0003
		"javali", "javali_rei", "urso":
			_c1 = _cadeia_de(["orelha_f"], 5.0, 0.25, 0.6)
			_c2 = _cadeia_de(["orelha_t"], 4.3, 0.25, 0.6)
			_c3 = _cadeia_de(["rabo"], 3.6, 0.18, 0.7)
		"filhote":
			_c1 = _cadeia_de(["orelha_f"], 4.2, 0.2, 0.7)
			_c2 = _cadeia_de(["orelha_t"], 3.7, 0.2, 0.7)
			_c3 = _cadeia_de(["rabo"], 3.2, 0.2, 0.6)


## Cadeia cujos elos apontam para onde as peças apontam no desenho.
func _cadeia_de(ps: Array, freq: float, amort: float, limite: float):
	var dir: Array = []
	for i in ps.size():
		if not _rig.tem(ps[i]):
			ps = ps.slice(0, i)
			break
	for i in ps.size():
		var a: int = _rig.idx[ps[i]]
		var fim: Vector2 = _rig.piv[_rig.idx[ps[i + 1]]] if i + 1 < ps.size() else _longe(a)
		dir.append((fim - _rig.piv[a]).angle())
	if dir.is_empty():
		return null
	var desc: Array = [0.0]
	for i in range(1, dir.size()):
		desc.append(angle_difference(dir[i - 1], dir[i]))
	var c = Cadeia.new(desc, 30.0, freq, amort, dir[0])
	c.lim = limite
	return c


## Canto da peça mais longe da junta: diz para onde ela aponta.
func _longe(i: int) -> Vector2:
	var r: Rect2 = _rig._dst[i]
	return r.get_center() + (r.get_center() - _rig.piv[i])


func _gira_cadeia(ps: Array, c, amp := 1.0) -> void:
	if c == null:
		return
	for i in mini(ps.size(), c.ang.size()):
		_rig.gira(ps[i], c.ang[i] * amp)


func _draw_rig(base: Transform2D, sombra: Vector2, alt: float) -> void:
	var r := _rig
	r.neutro()
	r.calcula()
	call("_osso_" + _familia())
	r.calcula()
	# sombra, geada e bicho no mesmo lote
	r.apoio(self, "sombra", Transform2D(0.0, sombra), Vector2(alt, alt * 0.24) * 2.3, Color(0.05, 0.08, 0.04, 0.4 * (1.0 - a_fall)))
	var fr := maxf(frost, 0.5) if look == "lobo_alfa" else frost
	# pelo quente (laranja, castanho) precisa de azul acima de 1 para esfriar; o cinza só clareia
	var frio := Color(0.70, 1.05, 1.95) if look in ["raposa", "coelho", "javali", "javali_rei"] else Color(0.86, 1.02, 1.12)
	var cor := Color.WHITE.lerp(frio, 0.45 * fr) * tom
	var m := base * Transform2D(0.0, Vector2(_k, _k), 0.0, Vector2.ZERO)
	if _nevoa.a > 0.0:
		_nevoa_atras(sombra)
	r.desenha(self, m, cor, _antes(m))
	if _nevoa.a > 0.0:
		_nevoa_frente(sombra)
	if fr > 0.05:
		for i in mini(r.gelo.size(), 1 + int(3.0 * fr)):
			var q: Array = r.gelo[i]
			var br := 0.75 + 0.25 * sin(t * 2.3 + i * 1.9)
			r.apoio(self, "cristal", m * Transform2D(0.2 * i, r.ponto(q[0], Vector2(q[1], q[2]))), Vector2(1, 1) * (44.0 + 12.0 * (i % 2)) * br, Color(1, 1, 1, 0.9 * br))
	_brilhos(m)
	if a_dizzy > 0.01:
		var topo := _topo_cabeca()
		for i in 3:
			var a := t * 6.0 + TAU * i / 3.0
			r.apoio(self, "estrela", m * Transform2D(t * 3.0, topo + Vector2(cos(a) * 76.0, sin(a) * 22.0 - 26.0)), Vector2(1, 1) * 40.0 * a_dizzy * (0.8 + 0.2 * sin(a)))


## Névoa do espectro: três bolsas largas atrás, que respiram, e fiapos que sobem na frente e somem.
func _nevoa_atras(p: Vector2) -> void:
	var l: float = SOMBRA_PECA.get(peca, SHADOW_W.get(look, 60.0)) * big
	for i in 3:
		var f := t * (0.55 + 0.13 * i) + i * 2.1
		var c := p + Vector2(sin(f) * l * 0.42 + (i - 1) * l * 0.5, -10.0 - 7.0 * cos(f * 1.3)) + Vector2(0, -34.0 if _voa() else 0.0)
		_rig.apoio(self, "po", Transform2D(0.0, c), Vector2(l * 1.5, l * 0.62) * (1.0 + 0.10 * sin(f * 1.7)), Color(_nevoa, 0.34))


func _nevoa_frente(p: Vector2) -> void:
	var l: float = SOMBRA_PECA.get(peca, SHADOW_W.get(look, 60.0)) * big
	var topo := -60.0 if _voa() else -8.0
	for i in 5:
		var k := fposmod(t * (0.24 + 0.03 * (i % 3)) + i * 0.37, 1.0)
		var x := (fposmod(i * 0.618, 1.0) - 0.5) * 1.7 * l + sin(t * 1.1 + i * 1.9) * 9.0
		var tam := (30.0 + 9.0 * (i % 3)) * (0.7 + 0.8 * k) * big
		_rig.apoio(self, "po", Transform2D(0.0, p + Vector2(x, topo - 74.0 * k * big)), Vector2(tam, tam * 1.35), Color(_nevoa, 0.40 * sin(PI * k)))


## Arch com o arco e a capa da Forja (peças trocadas no próprio atlas).
func veste_equipamento() -> void:
	if _rig == null or look != "arch":
		return
	_rig.veste(str(GameData.gear_on.get("arco", "")), ["arco_sup", "arco_inf"])
	_rig.veste(str(GameData.gear_on.get("capa", "")), ["capa1", "capa2", "capa3"])


func _familia() -> String:
	match look:
		"arch", "oren", "coelho", "corvo", "filhote":
			return look
		"alvo", "alvo2":
			return "alvo"
		"javali", "javali_rei", "urso":
			return "javali"
		"gaivota":
			return "corvo"
		"sapo":
			return "coelho"
		"caranguejo", "cavaleiro", "coracao_fungico":
			return look
	return "gente" if look in GENTE else "canino"


func _topo_cabeca() -> Vector2:
	if not _rig.tem("cabeca"):
		return Vector2(0, -_rig.altura)
	var d: Rect2 = _rig._dst[_rig.idx["cabeca"]]
	return _rig.ponto("cabeca", Vector2(d.get_center().x, d.position.y))


func _antes(m: Transform2D) -> Dictionary:
	if look == "arch":
		return {"flecha": _corda.bind(m)}
	return {}


## Pés: chão quando apoiado, junto do corpo quando no ar.
func _pe(coxa: String, pe: String, fase: float, corpo: String, giro := 1.0) -> void:
	if not _rig.tem(coxa) or not _rig.tem(pe):
		return
	var s0: Vector2 = _rig.sola[pe]
	var v := _leg_swing(fase) / _k
	var chao := s0 + v
	if _ar > 0.0:
		chao = chao.lerp(_rig.ponto(corpo, s0 + v), _ar)
	# canela acompanha: pé atrás, joelho aponta para o quadril
	var ph := clampf(-v.x * 0.0042, -0.5, 0.5) * giro + _rig.gr[_rig.idx[corpo]] * _ar
	_rig.perna(coxa, pe, chao, ph)


# ---------------- Arch ----------------

var _no_corda := Vector2.ZERO
var _tips := [Vector2.ZERO, Vector2.ZERO]
var _com_flecha := false


func _osso_arch() -> void:
	var r := _rig
	var c := clampf(a_cel, 0.0, 1.12)
	var c1 := minf(c, 1.0)
	var p := _puxa * (1.0 - c1)
	var bh := clampf(a_hurt * 1.4, 0.0, 1.0)
	# --- tronco: o quadril recua ao puxar, desce ao agachar, troca de apoio
	r.move("tronco", Vector2(-13.0 * p + _peso.y * 7.0 * bob_amp + 5.0 * _abat - 8.0 * bh, 8.0 * p + 30.0 * _ag + 12.0 * _abat + 20.0 * bh - 3.0 * _resp))
	r.gira("tronco", _corpo_ang)
	r.estica("tronco", Vector2(1.0 + 0.016 * _resp + 0.02 * p, 1.0 + 0.014 * _resp))
	r.calcula("tronco")
	_pe("perna_t_coxa", "perna_t_pe", 0.0, "tronco")
	_pe("perna_f_coxa", "perna_f_pe", PI, "tronco")
	# --- cabeça, capuz, capa, aljava
	r.gira("cabeca", _cab.y)
	r.calcula("cabeca")
	_gira_cadeia(["ponta1", "ponta2"], _c2)
	_gira_cadeia(["capa1", "capa2", "capa3"], _c1)
	_gira_cadeia(["aljava"], _c3)
	# --- braço do arco: baixo no descanso, esticado para mirar, para o alto na vitória
	var mira := clampf(_mira.y, -0.15, 1.2)
	var baixo := (1.0 - mira) * (1.0 - c1)
	var dobra := _alcanca * (1.0 - smoothstep(0.0, 0.4, p))       # traz o arco para perto ao pegar a corda
	var ombro: float = 0.25 * baixo + 0.42 * dobra - 0.68 * c + 0.2 * bh + 0.15 * _abat + _arco.y * 0.10
	r.gira("braco_a_sup", ombro)
	r.gira("braco_a_ant", 0.1 * baixo - 0.62 * dobra - 0.22 * c - 0.1 * bh - _arco.y * 0.12)
	r.calcula("braco_a_sup")
	r.calcula("braco_a_ant")
	# o arco fica em pé: desfaz parte do giro do braço; as lâminas vergam para trás com a corda
	var ga: float = r.gr[r.idx["braco_a_ant"]]
	var pe_arco: float = -ga * lerpf(0.72, 1.0, clampf(mira, 0.0, 1.0)) + 0.11 * baixo + 0.2 * c + 0.16 * bh + _arco.y * 0.34 + _corpo_ang * p
	var verga := 0.27 * p + 0.06 * a_twang * a_twang * sin(t * 74.0)
	r.gira("arco_sup", pe_arco - verga)
	r.gira("arco_inf", pe_arco + verga)
	r.calcula("arco_sup")
	r.calcula("arco_inf")
	_tips = [r.ponto("arco_sup", r.pontos["ponta_arco_sup"]), r.ponto("arco_inf", r.pontos["ponta_arco_inf"])]
	# a lâmina de baixo nunca entra no chão: o ombro levanta o que faltar, sem deitar o arco
	for _n in 4:
		var fundo: float = _tips[1].y + 4.0
		if fundo <= 0.0:
			break
		r.gira("braco_a_sup", -fundo / 110.0)
		r.gira("arco_sup", fundo / 110.0)
		r.gira("arco_inf", fundo / 110.0)
		for q in ["braco_a_sup", "braco_a_ant", "arco_sup", "arco_inf"]:
			r.calcula(q)
		_tips = [r.ponto("arco_sup", r.pontos["ponta_arco_sup"]), r.ponto("arco_inf", r.pontos["ponta_arco_inf"])]
	var punho := r.ponto("braco_a_ant", r.pontos["mao_a"])
	var meio: Vector2 = (_tips[0] + _tips[1]) * 0.5
	# --- mão da corda: ancora no queixo; ao soltar passa para trás e só depois desce
	var ancora := r.ponto("tronco", Vector2(14, -281))
	var mp: float = clampf(_mp.y, -0.1, 1.5) * (1.0 - c1)
	var mg := clampf(_mg.y, -0.1, 1.0) * (1.0 - c1)
	var na_corda := _puxa > 0.02 or _alcanca > 0.05
	_no_corda = meio.lerp(ancora, p)
	var atras := meio.lerp(ancora, minf(mp, 1.0)) + Vector2(-62.0, 14.0) * maxf(0.0, mp - 1.0)
	var mao0: Vector2 = r.pontos["mao_c"]
	var descanso := r.ponto("tronco", mao0 + Vector2(1.0, -2.0) * _resp * 2.0)
	if _gk > 0.01 and _g == 0:
		descanso = descanso.lerp(r.ponto("cabeca", Vector2(-44, -428)), _gk)      # ajeita o capuz
	elif _gk > 0.01 and _g == 1:
		descanso = descanso.lerp(meio + Vector2(-4, 6), _gk)                      # testa a corda
	descanso = descanso.lerp(r.ponto("tronco", Vector2(-96, -250)), bh * 0.9)     # pancada: braço abre para trás
	descanso = descanso.lerp(r.ponto("tronco", Vector2(-6, -148)), _abat)
	var alto := r.ponto("tronco", Vector2(-122, -338))          # punho para trás, fora do capuz
	var mao := descanso.lerp(_no_corda if na_corda else atras, mg).lerp(alto, c)
	if not na_corda:
		mao += Vector2(-30, 4) * sin(PI * clampf(mg, 0.0, 1.0)) * (1.0 - c1)
	var cot := r.junta("braco_c_sup", "braco_c_ant", mao0, mao, 1.0)
	cot = cot.lerp(r.ponto("tronco", Vector2(-68.0 - 14.0 * maxf(0.0, mp - 1.0), -276)), clampf(mg, 0.0, 1.0) * smoothstep(0.1, 0.8, mp))
	cot = cot.lerp(r.ponto("tronco", Vector2(-78, -262)), c1)
	r.membro("braco_c_sup", "braco_c_ant", mao0, cot, mao)
	# --- flecha na corda
	_com_flecha = p > 0.03 or (_alcanca > 0.3 and mg > 0.75)
	if _com_flecha:
		# no começo a flecha sai em ângulo reto com a corda; puxada, aponta por cima do punho
		var reto: float = (_tips[1] - _tips[0]).angle() - PI * 0.5
		r.fixa("flecha", _no_corda, lerp_angle(reto, (punho + Vector2(0, -8) - _no_corda).angle(), smoothstep(0.0, 0.5, p)))
	else:
		r.some("flecha")
	# --- rosto
	if a_hurt > 0.25 or a_dizzy > 0.3:
		r.rosto = "dor"
	elif a_cel > 0.35:
		r.rosto = "feliz"
	elif p > 0.35 or a_power > 0.2:
		r.rosto = "forca"
	elif cara != "" and r.rostos.has(cara):
		r.rosto = cara
	elif _abat > 0.6:
		r.rosto = "triste"
	elif _closed():
		r.rosto = "pisca"
	elif mood > 0.5:
		r.rosto = "feliz"
	elif mood < -0.25:
		r.rosto = "triste"
	elif a_ant > 0.5:
		r.rosto = "serio"


## Corda entre as pontas das lâminas e a mão; solta, vibra e deixa um borrão.
func _corda(m: Transform2D) -> void:
	var r := _rig
	var a: Vector2 = _tips[0]
	var b: Vector2 = _tips[1]
	var meio := (a + b) * 0.5
	var no := _no_corda if _com_flecha else meio
	var lado := (b - a).normalized().orthogonal()
	if not _com_flecha and a_twang > 0.01:
		var am := 26.0 * a_twang * a_twang
		for s in [-1.0, 1.0]:
			r.fio(self, m, a, meio + lado * am * s, 7.0, Color(1, 0.98, 0.9, 0.35 * a_twang))
			r.fio(self, m, meio + lado * am * s, b, 7.0, Color(1, 0.98, 0.9, 0.35 * a_twang))
		no = meio + lado * am * sin(t * 74.0)
	for q in [[11.0, Color(0.25, 0.16, 0.1, 0.4)], [7.0, Color("fbf3df")]]:
		r.fio(self, m, a, no, q[0], q[1])
		r.fio(self, m, no, b, q[0], q[1])


func _brilhos(m: Transform2D) -> void:
	if look in ALVOS:
		_setas(m)
	if look != "arch" or a_power < 0.01 or not _com_flecha:
		return
	var ponta := _rig.ponto("flecha", Vector2(371, -267))
	var pu := 0.88 + 0.12 * sin(t * 14.0)
	_rig.apoio(self, "po", m * Transform2D(0.0, ponta), Vector2(1, 1) * 170.0 * a_power * pu, Color(1, 0.82, 0.38, 0.55 * a_power))
	_rig.apoio(self, "po", m * Transform2D(0.0, ponta), Vector2(1, 1) * 80.0 * a_power, Color(1, 0.96, 0.8, 0.9 * a_power))
	for i in 4:
		var ga := t * 7.0 + TAU * i / 4.0
		_rig.apoio(self, "cristal", m * Transform2D(ga, ponta + Vector2(cos(ga), sin(ga)) * 62.0 * a_power), Vector2(1, 1) * 34.0 * a_power, Color(1, 0.95, 0.75, a_power))


# ---------------- bichos: o que é comum ----------------

## Corpo com os pés no chão: inclina, agacha, respira. `piv` = ponto que fica no lugar.
func _tronco_bicho(agacha: float, frente := 0.0) -> void:
	var r := _rig
	var ten := _tenso()
	r.gira("corpo", _fwd() * (_corpo_ang + frente))
	r.move("corpo", Vector2(_peso.y * 5.0 * bob_amp, (agacha * ten + 0.03 * a_hurt * (1.0 - _ar)) * r.altura - 2.5 * _resp + _balanco()))
	r.estica("corpo", Vector2(1.0 + 0.014 * _resp + 0.02 * ten, 1.0 + 0.026 * _resp - 0.02 * ten))
	r.calcula("corpo")


## Sobe e desce do trote, no compasso das pernas.
func _balanco() -> float:
	return -absf(sin(_gait)) * 11.0 * clampf(_corre, 0.0, 1.0) * (1.0 - _ar)


## Expressão: dor > raiva > piscada.
func _cara(brava: float) -> void:
	if a_hurt > 0.3 or a_dizzy > 0.3 or dead:
		_rig.rosto = "dor"
	elif _fuga >= 0.0:
		# foge assustado: olhos espremidos no susto, depois arregalados
		_rig.rosto = "dor" if _fuga < 0.42 and look in GENTE else ""
	elif cara != "" and _rig.rostos.has(cara):
		_rig.rosto = cara
	elif (a_cel > 0.3 or mood > 0.5) and _rig.rostos.has("feliz"):
		_rig.rosto = "feliz"
	elif brava > 0.35 or _atk >= 0.0 and _atk < attack_lead() + 0.1:
		_rig.rosto = "brava"
	elif _closed():
		_rig.rosto = "pisca"
	elif mood < -0.25 and _rig.rostos.has("triste"):
		_rig.rosto = "triste"


## Cabeça que espelha no pescoço para olhar por cima do ombro.
func _vira_cabeca() -> void:
	if _olha_tras > 0.01:
		var e := 1.0 - 2.0 * _olha_tras
		if absf(e) < 0.72:
			e = 0.72 if e >= 0.0 else -0.72
		_rig.espelha("cabeca", e)
		# vira em torno do próprio centro: a cabeça continua cobrindo a boca do pescoço
		var i: int = _rig.idx["cabeca"]
		var meio: Vector2 = _rig._dst[i].get_center()
		_rig.desl[i].x += (meio.x - _rig.piv[i].x) * (1.0 - e) * 0.92


# ---------------- coelho ----------------

func _osso_coelho() -> void:
	var r := _rig
	var ten := _tenso()
	var espia := _gk if _g == 0 else 0.0
	_tronco_bicho(0.055)
	if espia > 0.0:
		# senta e ergue o peito: gira em torno das ancas
		var anca := Vector2(58, -46)
		var antes := r.ponto("corpo", anca)
		r.gira("corpo", 0.3 * espia)
		r.calcula("corpo")
		r.move("corpo", antes - r.ponto("corpo", anca))
		r.calcula("corpo")
	var salto := _ar * clampf(1.0 - _inc * 1.4, 0.3, 1.5)
	for q in [["coxa_t", "pe_t", -0.06], ["coxa_f", "pe_f", 0.0]]:
		if not r.tem(q[0]) or not r.tem(q[1]):
			continue
		if _ar < 0.02:
			r.perna(q[0], q[1], r.sola[q[1]] + _leg_swing(0.0) / _k * 0.6, 0.0)
		else:
			# no ar as pernas traseiras esticam para trás
			var grilo := r.tem("antena_f")          # o grilo estica a perna inteira, o coelho recolhe
			r.gira(q[0], (0.32 if grilo else -0.75) * salto + float(q[2]))
			r.gira(q[1], (-1.0 if grilo else -0.55) * salto)
	for q in [["pata_d_t", PI + 0.5], ["pata_d_f", PI]]:
		if not r.tem(q[0]):
			continue
		if _ar < 0.02 and espia < 0.02:
			r.pata(q[0], r.sola[q[0]] + _leg_swing(q[1]) / _k * 0.6)
		else:
			r.gira(q[0], 0.7 * _ar * (1.0 if _inc < 0.1 else -0.4) + 0.75 * espia + 0.06 * sin(t * 9.0) * espia)
	r.gira("cabeca", _cab.y + 0.1 * a_hurt - 0.12 * ten - 0.18 * espia + (0.18 * _gk if _g == 1 else 0.0) - _fwd() * _corpo_ang * 0.5)
	_vira_cabeca()
	r.gira("mandibula", -0.4 * clampf(a_jaw + 0.4 * a_ant + 0.3 * a_hurt, 0.0, 1.0))
	_gira_cadeia(["orelha_f1", "orelha_f2"], _c1)
	_gira_cadeia(["orelha_t1", "orelha_t2"], _c2)
	_gira_cadeia(["rabo"], _c3)
	if r.tem("antena_f"):
		# antenas do grilo: tateiam o ar sem parar e deitam para trás na ameaça e na corrida
		var tato := 0.10 * sin(t * 2.3) + 0.05 * sin(t * 5.1)
		var deita: float = 0.35 * ten + 0.30 * clampf(_corre, 0.0, 1.0) + 0.3 * a_hurt - _crina1.y * 0.012
		r.gira("antena_f", tato + deita)
		r.gira("antena_t", 0.10 * sin(t * 1.9 + 1.4) + 0.05 * sin(t * 4.7) + deita * 0.85)
	_cara(ten)


# ---------------- raposa e lobos ----------------

func _osso_canino() -> void:
	var r := _rig
	var ten := _tenso()
	var lobo := look != "raposa"
	var uiva := _gk if look == "lobo_alfa" and _g == 1 else 0.0
	var fareja := _gk if look != "lobo_alfa" and _g == 1 else 0.0
	_tronco_bicho(0.075 if lobo else 0.06, 0.05 * ten + 0.03 * fareja)
	_pe("perna_tt_sup", "perna_tt_inf", 0.5, "corpo")
	_pe("perna_dt_sup", "perna_dt_inf", PI + 0.5, "corpo")
	_pe("perna_tf_sup", "perna_tf_inf", 0.0, "corpo")
	_pe("perna_df_sup", "perna_df_inf", PI, "corpo")
	# pescoço e cabeça dividem o gesto; a cabeça se mantém quase no nível
	var nod: float = _cab.y + 0.12 * a_hurt - (0.2 if lobo else 0.12) * ten + 0.7 * uiva - 0.5 * fareja + (0.18 * _gk if _g == 0 else 0.0)
	r.gira("pescoco", nod * 0.62 - _fwd() * _corpo_ang * 0.35 - 0.1 * ten)
	r.gira("cabeca", nod * 0.45 - _fwd() * _corpo_ang * 0.45 + 0.1 * ten + 0.12 * _fuga_k())
	_vira_cabeca()
	var j := clampf(a_jaw + 0.3 * a_ant + 0.3 * a_hurt + 0.5 * uiva, 0.0, 1.0)
	r.gira("mandibula", -0.46 * j)
	if variant == 1:
		# o lobo do meio da Matilha tem a orelha dobrada
		r.gira("orelha_f", 0.75)
		r.estica("orelha_f", Vector2(0.9, 0.72))
	_gira_cadeia(["orelha_f"], _c1)
	_gira_cadeia(["orelha_t"], _c2)
	_gira_cadeia(["cauda1", "cauda2", "cauda3"], _c3)
	_cara(ten)


func _fuga_k() -> float:
	return clampf(_fuga * 4.0, 0.0, 1.0) if _fuga >= 0.0 else 0.0


# ---------------- javalis ----------------

func _osso_javali() -> void:
	var r := _rig
	var ten := _tenso()
	_tronco_bicho(0.03, 0.05 * ten)
	var raspa := maxf(_pata, _raspa())
	for q in [["perna_tt", 0.5], ["perna_dt", PI + 0.5], ["perna_tf", 0.0], ["perna_df", PI]]:
		if not r.tem(q[0]):
			continue
		var s0: Vector2 = r.sola[q[0]]
		var v := _leg_swing(q[1], 0.8) / _k
		if q[0] == "perna_df" and raspa > 0.01:
			# casco: vai à frente no ar e puxa para trás raspando
			v += Vector2(lerpf(-34.0, 40.0, raspa), -30.0 * sin(PI * raspa))
		r.pata(q[0], (s0 + v).lerp(r.ponto("corpo", s0 + v), _ar))
	var nega := sin(_gt * 12.0) * _gk if _g == 0 and _gt >= 0.0 else 0.0
	r.gira("cabeca", _cab.y - 0.2 * ten + 0.12 * a_hurt + 0.12 * a_jaw + 0.1 * nega - (0.26 * _gk if _g == 1 else 0.0) - _fwd() * _corpo_ang * 0.4 + 0.3 * _olha_tras)      # sem pescoço para virar: ergue o focinho
	r.gira("mandibula", -0.34 * clampf(a_jaw + 0.35 * a_ant + 0.3 * a_hurt + 0.3 * absf(nega), 0.0, 1.0))
	r.gira("crina", clampf(_crina1.y * 0.012, -0.16, 0.16))
	r.estica("crina", Vector2(1.0, 1.0 + 0.2 * ten + 0.05 * a_hurt))
	_gira_cadeia(["orelha_f"], _c1)
	_gira_cadeia(["orelha_t"], _c2)
	_gira_cadeia(["rabo"], _c3)
	if peca.begins_with("cavalo"):
		r.gira("guizo", 0.05 * sin(t * 2.4 + 1.0) - clampf(_crina1.y * 0.008, -0.2, 0.2))
		r.gira("penacho", 0.05 * sin(t * 2.2) - clampf(_crina2.y * 0.014, -0.35, 0.35))
		r.gira("lanterna", 0.07 * sin(t * 1.9) + clampf(_crina1.y * 0.016, -0.5, 0.5))
		if not lanterna:
			r.some("lanterna")
	_cara(ten)


## Casco raspando o chão enquanto ameaça: duas passadas, pausa, de novo.
func _raspa() -> float:
	if a_ant < 0.3:
		return 0.0
	var f := fmod(t, 1.7)
	return absf(sin(f / 0.8 * TAU * 0.5 * 2.0)) * a_ant if f < 0.8 else 0.0


# ---------------- corvo ----------------

func _osso_corvo() -> void:
	var r := _rig
	var ten := _tenso()
	var bate := 1.0 - _asa_fecha
	var fl := sin(_asa + 0.5 * sin(_asa))
	r.move("corpo", Vector2(_peso.y * 6.0, (cos(_asa) * 10.0 * bate + sin(t * 1.3) * 8.0 - 26.0 * a_ant)))
	r.gira("corpo", 0.08 * ten + 0.1 * _gk)
	r.estica("corpo", Vector2(1.0 + 0.012 * _resp, 1.0 + 0.02 * _resp))
	# asa: o braço bate, as penas longas atrasam; no mergulho tudo recolhe para trás
	for q in [["asa_t", 0.35, 0.86], ["asa_f", 0.0, 1.0]]:
		var f := sin(_asa - float(q[1]) + 0.5 * sin(_asa - float(q[1])))
		var pena := -cos(_asa - float(q[1]) - 0.4) * 0.5
		r.gira(q[0] + "1", lerpf(0.55 + 0.92 * f * float(q[2]), 1.05, _asa_fecha))
		r.gira(q[0] + "2", lerpf(0.12 + pena, 0.42, _asa_fecha))
		r.estica(q[0] + "1", Vector2(1, 1) * (1.0 - 0.07 * (1.0 - absf(f)) * bate))
	r.gira("cauda", clampf(_crina1.y * 0.018, -0.35, 0.35) + 0.07 * fl * bate - 0.12 * _gk)
	r.gira("pes", clampf(_crina2.y * 0.03, -0.6, 0.6) + 0.08 * sin(t * 2.1) + 0.5 * _asa_fecha)
	if not _moeda and r.util.has("moeda"):
		r.some("pes")          # a moeda vai junto nos pés do corvo
	r.gira("cabeca", _cab.y + 0.12 * a_hurt + (0.25 * _gk if _g != 2 else -0.2 * _gk) + 0.25 * _asa_fecha - _inc * 0.35 * _fwd())
	_vira_cabeca()
	var grasna := _gk * absf(sin(_gt * 9.0)) if _g == 0 and _gt >= 0.0 else 0.0
	r.gira("bico", -0.5 * clampf(a_jaw + a_ant * 0.6 + grasna + 0.5 * a_hurt, 0.0, 1.0))
	_cara(ten)


# ---------------- alvos ----------------

func _osso_alvo() -> void:
	var r := _rig
	if look == "alvo":
		r.gira("disco", _wob.y + _disco.y * 0.12 + (maxf(_tomba, 0.0) if _cai >= 0.0 else 0.0))
		return
	if _cai < 0.0:
		r.gira("corda", _wob.y)
		r.gira("disco", (_wob.y if r.pai[r.idx["disco"]] != r.idx.get("corda", -9) else 0.0) - _disco.y * 0.35)
	else:
		var c: Vector2 = r.pontos.get("centro", r._dst[r.idx["disco"]].get_center())
		r.gira("corda", 0.4 * sin(_cai * 11.0) * exp(-_cai * 2.0))
		r.calcula("corda")
		# posição do disco solto vem da física (px do desenho): converte e fixa pelo centro
		var onde := _solto / _k + (c - Vector2(0, -122) / _k)
		onde.y = minf(onde.y, -float(r._dst[r.idx["disco"]].size.x) * 0.5)
		var i: int = r.idx["disco"]
		r.fixa("disco", onde + (r.piv[i] - c).rotated(_solto_r), _solto_r)


## Flechas cravadas: a haste recém-chegada vibra.
func _setas(m: Transform2D) -> void:
	var r := _rig
	if not r.util.has("seta") or not r.tem("disco"):
		return
	var c: Vector2 = r.pontos.get("centro", r._dst[r.idx["disco"]].get_center())
	for s in _stuck:
		var idade: float = t - s.z
		var a := 0.17 + sin(idade * 58.0) * 0.3 * exp(-idade * 8.0)
		var p := r.ponto("disco", c + Vector2(s.x, s.y) * 1.9)
		r.apoio(self, "seta", m * Transform2D(a + r.gr[r.idx["disco"]], p) * Transform2D(0.0, Vector2(-58, 0)), Vector2(124, 24))


# ---------------- gente: ladrões, guardas, goblins, piratas e a Sombra ----------------

func _osso_gente() -> void:
	var r := _rig
	var ten := _tenso()
	var sombra := look.begins_with("sombra") or _nevoa.a > 0.0
	var g := _golpe if _atk >= 0.0 else 0.55 * a_ant
	var flutua := sin(t * 1.6) * 9.0 - 8.0 if sombra else 0.0
	r.move("tronco", Vector2(_peso.y * 6.0 * bob_amp, 26.0 * _ag + 10.0 * a_ant + 14.0 * a_hurt * (1.0 - _ar) - 3.0 * _resp + _balanco() + flutua))
	r.gira("tronco", _fwd() * (_corpo_ang + 0.05 * ten))
	r.estica("tronco", Vector2(1.0 + 0.014 * _resp, 1.0 + 0.016 * _resp))
	r.calcula("tronco")
	_pe("perna_t_coxa", "perna_t_pe", 0.0, "tronco", -1.0)
	_pe("perna_f_coxa", "perna_f_pe", PI, "tronco", -1.0)
	r.gira("cabeca", _cab.y + 0.10 * a_hurt - 0.07 * ten - _fwd() * _corpo_ang * 0.5 + (0.10 * sin(_gt * 7.0) * _gk if _g == 0 and _gt >= 0.0 else 0.0) + (0.14 * _gk if _g == 1 else 0.0))
	_vira_cabeca()
	_gira_cadeia(["capa1", "capa2"], _c1)
	# braço da arma: sobe para trás e desce no golpe; correndo, os dois balançam
	var bal := sin(_gait) * 0.4 * clampf(_corre, 0.0, 1.0)
	var resp := 0.03 * sin(t * 1.3)
	var sobe := maxf(g, 0.0)
	var desce := maxf(-g, 0.0)
	match look:
		"arqueiro", "nico":
			# puxa com a mão de trás; no disparo ela estala para trás
			r.gira("braco_f_sup", 0.10 * sobe + 0.22 * desce + resp + 0.2 * a_hurt)
			r.gira("braco_t_sup", -0.55 * sobe - 0.75 * desce + resp)
			r.gira("braco_t_ant", 0.9 * sobe + 0.4 * desce)
		"armadilheiro":
			r.gira("braco_f_sup", 0.15 * sobe + bal + resp + 0.2 * a_hurt)
			r.gira("braco_t_sup", 1.5 * sobe - 0.5 * desce - bal + resp)
			r.gira("braco_t_ant", 0.25 * sobe - 0.3 * desce)
			# a rede pesa e balança na mão; jogada, some, e ele puxa outra no fim
			var solta := attack_lead() - REDE_VOO
			if _atk >= solta:
				var volta := smoothstep(attack_lead() + 0.42, attack_lead() + 0.7, _atk)
				if volta < 0.05:
					r.some("arma_t")
				r.estica("arma_t", Vector2(0.5 + 0.5 * volta, volta))
			else:
				r.gira("arma_t", -1.0 * sobe + 0.05 * sin(t * 1.7) - _crina1.y * 0.012)
			r.gira("arma", 0.06 * sin(t * 1.5 + 0.8) - _crina2.y * 0.012 - 0.1 * sobe)
		"guarda":
			# estocada: a lança recua e vai reta
			r.gira("braco_f_sup", -0.45 * sobe + 0.55 * desce + resp + 0.15 * a_hurt)
			r.gira("braco_f_ant", 0.55 * sobe - 0.45 * desce)
			r.gira("braco_t_sup", 0.25 * ten + resp)
		"brutamontes":
			r.gira("braco_f_sup", 0.35 * sobe + 0.15 * desce + resp)
			r.gira("braco_t_sup", 1.5 * sobe - 0.45 * desce - bal + resp)
			r.gira("braco_t_ant", 0.5 * sobe - 0.35 * desce)
		_:
			r.gira("braco_f_sup", 1.15 * sobe - 0.45 * desce + bal + resp + 0.35 * a_hurt)
			r.gira("braco_f_ant", 0.30 * sobe - 0.35 * desce - 0.2 * absf(bal))
			r.gira("arma", 0.05 * sobe - 0.55 * desce)
			r.gira("braco_t_sup", -0.35 * sobe + 0.4 * desce - bal + resp + 0.3 * a_hurt)
	if look == "sombra_alada":
		for q in [["asa_t", 0.3], ["asa_f", 0.0]]:
			var f := sin(_asa * 0.42 - float(q[1]))
			r.gira(str(q[0]) + "1", 0.16 * f + 0.18 * sobe - 0.30 * desce)
			r.gira(str(q[0]) + "2", 0.20 * sin(_asa * 0.42 - float(q[1]) - 0.7) + 0.12 * sobe - 0.2 * desce)
	_cara(ten)


# ---------------- Cavaleiro ----------------

## Nunca tira o elmo: quem fala por ele é o corpo. Maça: o escudo de torre fica na frente e sobe para
## proteger; espada: as duas mãos no cabo, golpe largo. Na oração, um joelho no chão e a arma de pé.
func _osso_cavaleiro() -> void:
	var r := _rig
	var ten := _tenso()
	var reza := smoothstep(0.0, 1.0, a_reza)
	var guarda := clampf(a_guarda, 0.0, 1.0) * (1.0 - reza)
	var g := _golpe if _atk >= 0.0 else 0.4 * a_ant
	var sobe := maxf(g, 0.0)
	var desce := maxf(-g, 0.0)
	var festa := clampf(a_cel, 0.0, 1.0) * (1.0 - reza)
	var bal := sin(_gait) * 0.34 * clampf(_corre, 0.0, 1.0)
	var resp := 0.03 * sin(t * 1.25)
	r.move("tronco", Vector2(_peso.y * 5.0 * bob_amp - 10.0 * guarda, 26.0 * _ag + 12.0 * guarda + 14.0 * a_hurt * (1.0 - _ar) + 62.0 * reza - 3.0 * _resp + _balanco()))
	r.gira("tronco", _fwd() * (_corpo_ang + 0.05 * ten + 0.05 * guarda + 0.10 * reza) + 0.10 * sobe - 0.06 * desce)
	r.estica("tronco", Vector2(1.0 + 0.012 * _resp, 1.0 + 0.014 * _resp))
	r.calcula("tronco")
	if reza > 0.02:
		# joelho de trás no chão, pé da frente firme
		var st: Vector2 = r.sola["perna_t_pe"]
		var sf: Vector2 = r.sola["perna_f_pe"]
		r.perna("perna_t_coxa", "perna_t_pe", st + Vector2(64.0 * reza, 0.0), 0.9 * reza)
		r.perna("perna_f_coxa", "perna_f_pe", sf + Vector2(-34.0 * reza, 0.0), 0.0)
	else:
		_pe("perna_t_coxa", "perna_t_pe", 0.0, "tronco", -1.0)
		_pe("perna_f_coxa", "perna_f_pe", PI, "tronco", -1.0)
	r.gira("cabeca", _cab.y + 0.10 * a_hurt - 0.06 * ten - _fwd() * _corpo_ang * 0.5 - 0.30 * reza - 0.05 * guarda + 0.12 * festa + (0.08 * sin(_gt * 6.0) * _gk if _g == 0 and _gt >= 0.0 else 0.0) + (0.12 * _gk if _g == 1 else 0.0))
	r.gira("pluma", 0.05 * sin(t * 2.0) - clampf(_crina2.y * 0.012, -0.3, 0.3) - 0.10 * _cab.y)
	_gira_cadeia(["capa1", "capa2"], _c1)
	if arma == "espada":
		r.some("arma_t")
		# ombro e punho: lâmina ao alto na espera, para trás na preparação, até o chão no golpe
		r.gira("braco_f_sup", -0.10 + 1.25 * sobe - 0.50 * desce + 0.3 * bal + resp + 0.25 * a_hurt + 1.1 * festa - 0.30 * reza + 0.35 * guarda)
		r.gira("braco_f_ant", 0.30 * sobe - 0.25 * desce + 0.4 * festa - 0.35 * reza)
		r.gira("arma", 0.18 + 0.55 * sobe - 1.55 * desce + 0.03 * sin(t * 1.4) - 0.1 * festa + 0.35 * guarda + 0.42 * reza)
		r.calcula()
		# a mão de trás acompanha o cabo
		var cabo: Vector2 = r.ponto("arma", r.pontos["mao"] + Vector2(3.0, 24.0))
		var cot := r.junta("braco_t_sup", "braco_t_ant", r.pontos["mao_t"], cabo, -1.0)
		r.membro("braco_t_sup", "braco_t_ant", r.pontos["mao_t"], cot, cabo)
	else:
		r.gira("braco_f_sup", 1.55 * sobe - 0.55 * desce + bal + resp + 0.3 * a_hurt + 1.5 * festa - 0.25 * reza)
		r.gira("braco_f_ant", 0.40 * sobe - 0.35 * desce + 0.3 * festa - 0.2 * absf(bal) - 0.35 * reza)
		r.gira("arma", 0.25 * sobe - 0.85 * desce - 0.2 * festa + 0.45 * reza)
		# o escudo de torre: avança e sobe na guarda; encosta no chão na oração
		r.gira("braco_t_sup", -0.22 * guarda - 0.35 * desce - 0.5 * bal + 0.6 * resp + 0.2 * a_hurt + 0.12 * sobe)
		r.move("arma_t", Vector2(-26.0 * guarda, -34.0 * guarda + 26.0 * reza))
		r.gira("arma_t", 0.10 * guarda + 0.22 * a_hurt - 0.06 * desce)


## Clarão da guarda e da oração (chamados pela luta).
func ergue_guarda(seg := 0.5) -> void:
	var tw := create_tween()
	tw.tween_property(self, "a_guarda", 1.0, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seg)
	tw.tween_property(self, "a_guarda", 0.0, 0.26)


func reza(seg := 1.1) -> void:
	var tw := create_tween()
	tw.tween_property(self, "a_reza", 1.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seg)
	tw.tween_property(self, "a_reza", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


# ---------------- Coração Fúngico ----------------

## Massa de fungos com braços compridos: balança como planta e pulsa como um coração (tum-tum, pausa).
func _osso_coracao_fungico() -> void:
	var r := _rig
	var ten := _tenso()
	var g := _golpe if _atk >= 0.0 else 0.5 * a_ant
	var sobe := maxf(g, 0.0)
	var desce := maxf(-g, 0.0)
	var f := fmod(t * (1.0 + 0.8 * ten), 1.25)
	var bate := exp(-f * 9.0) + 0.7 * exp(-absf(f - 0.26) * 12.0)
	r.move("tronco", Vector2(4.0 * sin(t * 0.9), 20.0 * _ag + 12.0 * a_hurt - 4.0 * _resp))
	r.gira("tronco", _fwd() * _corpo_ang + 0.022 * sin(t * 0.8) + 0.08 * sobe - 0.12 * desce)
	r.estica("tronco", Vector2(1.0 + 0.022 * bate, 1.0 + 0.016 * bate + 0.012 * _resp))
	r.calcula("tronco")
	_pe("perna_t_coxa", "perna_t_pe", 0.0, "tronco", -1.0)
	_pe("perna_f_coxa", "perna_f_pe", PI, "tronco", -1.0)
	r.gira("cabeca", _cab.y + 0.05 * sin(t * 0.8 - 0.7) + 0.12 * a_hurt + 0.14 * sobe - 0.20 * desce)
	r.estica("cabeca", Vector2(1.0 + 0.012 * bate, 1.0 + 0.02 * sin(t * 1.3)))
	_gira_cadeia(["capa1"], _c1)
	# os braços entram no chão no golpe: é dali que saem os tentáculos
	r.gira("braco_f_sup", 1.35 * sobe - 0.55 * desce + 0.07 * sin(t * 1.1) + 0.3 * a_hurt)
	r.gira("braco_f_ant", 0.5 * sobe - 0.5 * desce + 0.10 * sin(t * 1.1 - 0.9))
	r.gira("braco_t_sup", 1.1 * sobe - 0.45 * desce + 0.07 * sin(t * 1.0 + 1.4) + 0.3 * a_hurt)
	r.gira("braco_t_ant", 0.5 * sobe - 0.4 * desce + 0.10 * sin(t * 1.0 + 0.5))
	_cara(ten)


# ---------------- caranguejo ----------------

func _osso_caranguejo() -> void:
	var r := _rig
	var ten := _tenso()
	_tronco_bicho(0.05)
	var an := sin(_gait * 1.6) * 0.16 * clampf(_corre, 0.0, 1.0)
	for q in [["patas_f", 1.0], ["patas_t", -1.0]]:
		r.gira(q[0], an * float(q[1]))
	var bate := absf(sin(t * 6.5)) * a_ant
	r.gira("garra_f", 0.5 * ten + 0.25 * bate - 0.55 * a_jaw * (1.0 - ten) + 0.05 * sin(t * 1.4) + 0.4 * (_gk if _g == 0 else 0.0))
	r.gira("garra_t", 0.4 * ten - 0.25 * bate - 0.4 * a_jaw * (1.0 - ten) - 0.05 * sin(t * 1.2) + 0.4 * (_gk if _g == 1 else 0.0))
	r.gira("cabeca", _cab.y * 0.6 + 0.06 * sin(t * 2.1))
	if r.tem("ferrao"):
		_cauda_escorpiao(ten)
	_cara(ten)


## Cauda do escorpião: balança em onda; arma para trás na ameaça e chicoteia por cima no golpe.
func _cauda_escorpiao(ten: float) -> void:
	var r := _rig
	var lead := attack_lead()
	var bote := 0.0
	if _atk >= 0.0:
		var ida := smoothstep(lead - 0.16, lead, _atk)
		var fim := smoothstep(lead + 0.12, lead + 0.45, _atk)
		bote = ida * (1.0 - fim)
	var arma_k := ten * (1.0 - bote)
	for i in 4:
		var onda: float = 0.045 * sin(t * 1.7 - i * 0.7)
		r.gira("cauda%d" % (i + 1), onda + 0.10 * arma_k - 0.30 * bote - _crina1.y * 0.006 + 0.10 * a_hurt)
	r.gira("ferrao", 0.10 * sin(t * 1.7 - 3.0) + 0.28 * arma_k - 0.10 * bote)


# ---------------- filhote e Oren ----------------

func _osso_filhote() -> void:
	var r := _rig
	_tronco_bicho(0.05)
	r.gira("cabeca", _cab.y + 0.07 * sin(t * 0.8) + 0.16 * (_gk if _g == 0 else 0.0) - 0.1 * a_hurt)
	_vira_cabeca()
	r.gira("rabo", sin(t * 9.0 + 0.5 * sin(t * 1.3)) * (0.14 + 0.16 * maxf(0.0, sin(t * 0.7)) + 0.35 * a_cel))
	_gira_cadeia(["orelha_f"], _c1)
	_gira_cadeia(["orelha_t"], _c2)
	_gira_cadeia(["rabo"], _c3)
	_cara(_tenso())


func _osso_oren() -> void:
	var r := _rig
	var c := clampf(a_cel, 0.0, 1.0)
	r.gira("corpo", _corpo_ang)
	r.move("corpo", Vector2(_peso.y * 5.0, 0.0))
	r.estica("corpo", Vector2(1.0 + 0.01 * _resp, 1.0 + 0.014 * _resp))
	r.calcula("corpo")
	r.gira("cabeca", _cab.y - _corpo_ang * 0.5 + 0.02 * sin(t * 0.9) + (0.12 * _gk if _g == 2 else 0.0))
	r.gira("braco_sup", 0.03 * sin(t * 1.1) - 0.5 * c - 0.3 * _puxa - (0.35 * _gk if _g == 0 else 0.0))
	r.gira("braco_ant", 0.04 * sin(t * 1.1 - 0.7) - 0.7 * c - 0.4 * _puxa - (0.5 * _gk if _g == 0 else 0.0))
	if _closed():
		r.rosto = "pisca"
	elif c > 0.4 or _gk > 0.4 and _g == 0 and sin(t * 16.0) > 0.0:
		r.rosto = "fala"


## Palha, poeira, moeda e pena com as figuras do atlas.
func _solta_rig() -> void:
	const FIG := ["palha", "po", "moeda", "pluma"]
	for s in _solta:
		var k: float = s[5] / s[6]
		var tam: float = s[7]
		var c: Color = s[8] if int(s[0]) == 1 else Color.WHITE
		c.a *= 1.0 - smoothstep(0.6, 1.0, k)
		var m := Transform2D(s[3], s[1])
		var t2 := Vector2.ONE
		match int(s[0]):
			0:
				t2 = Vector2(tam * 2.4, tam * 0.46)
			1:
				c.a *= 1.0 - k * 0.6
				t2 = Vector2(1, 1) * tam * (2.0 + 2.6 * _sai(k))
			2:
				m = Transform2D(0.0, s[1])
				t2 = Vector2(maxf(0.2, absf(sin(s[5] * 16.0))), 1.0) * 27.0
			3:
				t2 = Vector2(tam * 2.6, tam * 0.9)
		_rig.apoio(self, FIG[int(s[0])], m, t2, c)
