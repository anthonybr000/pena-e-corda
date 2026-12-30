extends Node
## Ganchos de batalha do meta-jogo: habilidades dos inimigos, consumíveis de começo de fase,
## vitórias seguidas, contadores de missões e linhas extras do resultado.
## battle.gd cria este nó (hooks) e chama poucas funções daqui; o resto vem por sinais do tabuleiro.

const Meta = preload("res://scripts/meta.gd")

const DODGE_MULT := 0.6        # Raposa: turno seguinte ao ataque causa 40% menos (Disparo Certeiro ignora)
const HOWL_STEP := 0.15        # Lobo: +15% de ataque por uivo
const HOWL_MAX := 3
const CHARGE_MULT := 2.0       # Javali: investida com dano dobrado a cada 2 ataques
const FURY_ATK := 1.25         # Lobo Alfa abaixo de 50%: +25% de ataque e ataca 1 turno mais cedo
const DUELO := 0.15            # Bram: +15% no próximo tiro a cada jogada sem Penas (até 4)
const FAREJA := 1.4            # Mastim e Abutre: contra Arch com menos da metade da saúde
## Chefes com uma virada na metade da saúde. Cada um tem a sua.
const VIRADAS := {
	"fases": ["ENFURECIDO!", Color("ff5a3a")], "furia": ["ENFURECIDO!", Color("ff5a3a")],
	"cilada": ["O bando chegou!", Color("ffb45a")], "tremor": ["Clava no chão!", Color("ffd08a")],
	"estouro": ["ESTOURO DA MANADA!", Color("ffe0a0")], "hiberna": ["Zzz... dormiu!", Color("bcd8ff")],
	"tentaculos": ["Mais tentáculos!", Color("d0a8ff")], "couraca": ["Couraça de gelo!", Color("cfeaff")],
	"martelo": ["O chão treme!", Color("ffd08a")], "fungico": ["As raízes acordaram!", Color("d8a8ff")],
}
const ECOS := ["rouba", "tinta", "congela", "rede", "mergulho"]

var b: Node                    # a batalha (battle.gd)
var booster := ""
var start_specials := 0
var _dodge_hits := 0
var _salto_hits := 0           # Grilo: os 2 primeiros golpes de Flecha de cada jogada causam metade


func _ready() -> void:
	b = get_parent()
	b.board.group_formed.connect(_on_group)
	b.board.cascade.connect(_on_cascade)
	b.board.ice_cracked.connect(_on_ice)
	b.board.collected.connect(_on_collect)
	b.board.group_formed.connect(func(shape, _k, _c, _n, _combo): if shape != "3": revela())
	b.board.tocha_acesa.connect(func(_p, _f): GameData.count("tocha"))
	b.board.cipo_cortado.connect(func(_p): GameData.count("esporo" if b.board.esporo else "cipo"))
	b.board.pedra_quebrada.connect(func(_p, _f): GameData.count("pedra"))
	_apply_start()


# ---------------- começo da fase ----------------

func _apply_start() -> void:
	booster = Meta.take_booster()
	start_specials = Meta.streak_specials()
	var notes := []
	var meter0 := GameData.start_meter()
	if meter0 > 0.0:
		b.meter = maxf(b.meter, meter0)
	if GameData.wears("capa_cinza"):
		b.block = maxf(b.block, 20.0)
	match booster:
		"b_perf":
			start_specials += 1
			notes.append("Flecha Perfurante pronta!")
		"b_cha":
			var heal := GameData.max_hp() * 0.3
			GameData.hp = minf(GameData.max_hp(), GameData.hp + heal)
			notes.append(tr("Chá de Bolota: +%d de saúde") % int(heal))
		"b_capa":
			b.block += 30.0
			notes.append("Capa de Lã: +30 de escudo")
		"b_isca":
			b.countdown += 2
			notes.append("Isca de Fumaça: o inimigo se distrai")
	if Meta.streak_specials() > 0:
		notes.append(tr("%d vitórias seguidas: +%d Perfurante") % [GameData.streak, Meta.streak_specials()])
	_place_specials(start_specials)
	b._update_ui()
	if notes.size() > 0:
		_announce(notes)
	GameData.save_game()


func _place_specials(k: int) -> void:
	if k <= 0:
		return
	var board = b.board
	var cand := []
	for x in board.W:
		for y in board.H:
			var p = board.grid[x][y]
			if p != null and p.kind < 9 and p.ice == 0 and p.special == 0:
				cand.append(p)
	cand.shuffle()
	for i in mini(k, cand.size()):
		cand[i].set_special(1 if i % 2 == 0 else 2)  # Perfurante horizontal / vertical


## Tempestade (raio + Flecha Solar): peças comuns viram Perfurantes no meio da luta.
func cria_perfurantes(k: int) -> void:
	_place_specials(k)


func _announce(notes: Array) -> void:
	await get_tree().create_timer(1.0).timeout
	if not is_instance_valid(b):
		return
	for i in notes.size():
		b.fx.text(Vector2(450, b.board.position.y + 200 + i * 60), str(notes[i]), Color("bfe9a0"), 30, 2.0, Vector2(0, -12), 0.6)
	Sfx.play("sparkle", 1.2, -4.0)


# ---------------- habilidades dos inimigos ----------------

func ability() -> String:
	return str(b.enemy.get("ability", ""))


func _charge_next() -> bool:
	return ability() == "investida" and int(b.enemy.get("ab_n", 0)) % 2 == 1


## Grumaço: um ataque sim, outro não, o martelo desce com tudo.
func _martelada() -> bool:
	return ability() == "martelo" and int(b.enemy.get("ab_n", 0)) % 2 == 1


## Dano do próximo ataque do inimigo (antes do escudo).
func attack_damage() -> float:
	var e: Dictionary = b.enemy
	var dmg := float(e.get("atk", 0))
	dmg *= 1.0 + HOWL_STEP * int(e.get("fury", 0))
	if _charge_next():
		dmg *= CHARGE_MULT
	if bool(e.get("phase2", false)) and ability() in ["fases", "furia"]:
		dmg *= FURY_ATK
	if _martelada():
		dmg *= 1.6
	match ability():
		"duelo":
			dmg *= 1.0 + DUELO * int(e.get("tensao", 0))
		"fareja":
			if GameData.hp < GameData.max_hp() * 0.5:
				dmg *= FAREJA
		"duelista":
			if b.escudos_move > 0:
				dmg *= 0.5
	if b.postura() == "defensiva" and b.magico():
		dmg *= 0.9
	if b.desp_t > 0:
		dmg *= GameData.DESP_MULT
	return roundf(dmg)


# ---------------- estados que a batalha consulta ----------------

## À espreita: a contagem do ataque fica escondida até ser revelada.
func oculto() -> bool:
	return ability() == "espreita" and not bool(b.enemy.get("visto", false)) and not b.enemy.get("dead", false)


func revela() -> void:
	if oculto():
		b.enemy["visto"] = true
		b.fx.text(b._enemy_hit_pos() + Vector2(0, -190), "Achei você!", Color("ffe7a0"), 32, 1.2)
		b._refresh_intent()
		b._update_ui()


func dormindo() -> bool:
	return int(b.enemy.get("sono", 0)) > 0 and not b.enemy.get("dead", false)


## Peça especial, lobo ou poder acordam quem hiberna.
func acorda() -> void:
	if not dormindo():
		return
	b.enemy["sono"] = 0
	b.countdown = maxi(2, int(b.countdown))
	b.fx.text(b._enemy_hit_pos() + Vector2(0, -190), "Acordou!", Color("ffcf8a"), 36, 1.2)
	Sfx.play("roar", 0.7, 0.0)
	b.add_shake(8.0)
	b._refresh_intent()


## O golpe entra por metade do escudo?
func fura_escudo() -> bool:
	return _truque() in ["perfura", "mergulho", "alturas"]


## O truque do momento (o Eco troca a cada golpe).
func _truque() -> String:
	return str(b.enemy.get("eco", ECOS[0])) if ability() == "eco" else ability()


func racha_couraca(n: int) -> void:
	var e: Dictionary = b.enemy
	var c := int(e.get("couraca", 0))
	if c <= 0 or e.get("dead", false):
		return
	c = maxi(0, c - n)
	e["couraca"] = c
	var p: Vector2 = b._enemy_hit_pos()
	b.fx.shards(p, Color("cfeaff"), 8 if c > 0 else 34, 420 if c > 0 else 760, 12, 0.7)
	Sfx.play("ice", 0.9 if c > 0 else 0.6, -3.0)
	if c == 0:
		b.fx.text(p + Vector2(0, -180), "Couraça quebrada!", Color("cfeaff"), 40, 1.5)
		b.fx.ring(p, Color("dff4ff"), 280, 18, 0.5)
		b.add_shake(14.0)
		Sfx.play("shield_break", 0.8)
	b._update_ui()


## Lobo da Serra: a mordida desfaz guarda, couraça, esquiva, toca e altura.
func quebra_defesas() -> void:
	var e: Dictionary = b.enemy
	racha_couraca(3)
	for k in ["dodge", "toca", "alto"]:
		e[k] = 0
	if float(e.get("guard", 0.0)) > 0.0:
		e["guard"] = 1.0
	revela()


## Desafio de toque do próximo golpe (cada ataque de cada bicho tem o seu, ver qte.gd).
func qte_id() -> String:
	var id := str(b.enemy.get("id", "coelho"))
	if ability() == "investida":
		return "investida" if _charge_next() else ("javali" if id.begins_with("javali") else id)
	id = str({"eco_cardo": "cardo", "eco_grumo": "goblin_rei", "eco_teodor": "teodor", "guarda_geada": "guarda", "guardiao_gelo": "brutamontes", "vigia_espectro": "brutamontes", "urso_branco": "urso_caverna", "urso_espectro": "urso_caverna", "corvo_espectro": "corvo",
		"auroque_brasa": "auroque_branco", "goblin_guerreiro": "guarda", "goblin_xama": "iris", "goblin_cavador": "goblin", "xama_mor": "sombra_final", "goblin_pai": "goblin_rei",
		"batedor_mina": "batedor", "arqueiro_mina": "arqueiro", "armadilheiro_mina": "armadilheiro", "brutamontes_mina": "brutamontes",
		"batedor_fungo": "batedor", "arqueiro_fungo": "arqueiro", "brutamontes_fungo": "brutamontes", "coracao_fungico": "polvo"}.get(id, id))
	if bool(b.enemy.get("phase2", false)):
		var f := "alfa_furia" if id == "lobo_alfa" else id + "_furia"
		if preload("res://scripts/qte.gd").PATTERNS.has(f):
			return f
	return id


## Texto curto + dano previsto, para a telegrafia (ícone de intenção / contador).
func preview() -> Dictionary:
	var e: Dictionary = b.enemy
	if e.is_empty() or e.get("dead", false) or int(e.get("every", 0)) <= 0:
		return {"text": "", "dmg": 0, "ability": "", "warn": false}
	var txt := ""
	var warn := false
	var virou := bool(e.get("phase2", false))
	match _truque():
		"cilada":
			txt = "Prende 3 peças ao atacar" if virou else "Chama o bando com metade da saúde"
			warn = virou
		"tremor":
			txt = "Derruba 2 pedras ao atacar" if virou else "Bate a clava com metade da saúde"
			warn = virou
		"mandinga":
			txt = "Fumaça nas peças e cura 6%"
		"martelo":
			txt = "MARTELADA: +60% e quebra o escudo" if _martelada() else "Prepara a martelada"
			warn = _martelada()
		"contagio":
			txt = "Espalha 2 esporos ao atacar"
		"fungico":
			var esp: bool = b.board.cipo_left() > 0
			txt = "Regenera: limpe os esporos!" if esp else "Sem esporos ele não se cura"
			warn = esp
		"estouro":
			txt = "Pisoteia uma linha ao atacar" if virou else "Estoura com metade da saúde"
			warn = virou
		"hiberna":
			txt = "Dormindo: acorde-o com uma especial!" if dormindo() else "Dorme com metade da saúde"
			warn = dormindo()
		"vigia":
			var g := float(e.get("guard", 0.0)) > 0.0
			txt = "Guarda alta: metade do dano" if g else (tr("Refaz a guarda em %d") % int(e.get("refaz", 4)))
			warn = true
		"duelo":
			var tn := int(e.get("tensao", 0))
			txt = tr("Arco tenso +%d%%: junte Penas") % (tn * int(DUELO * 100)) if tn > 0 else "Junte Penas para atrapalhar a mira"
			warn = true
		"tentaculos":
			txt = "Tinta e 2 peças agarradas" if virou else "Espirra tinta nas peças"
			warn = virou
		"alturas":
			var alto := int(e.get("alto", 0)) > 0
			txt = "Nas alturas: use especiais ou o lobo" if alto else "Sobe depois de atacar"
			warn = alto
		"couraca":
			var cg := int(e.get("couraca", 0))
			txt = "Couraça: quebre gelo ou use fogo" if cg > 0 else ("Couraça quebrada" if virou or e.has("couraca0") else "Cria couraça com metade da saúde")
			warn = cg > 0
		"duelista":
			txt = "Junte Escudos antes do golpe para aparar"
			warn = int(b.countdown) <= 1
		"espreita":
			txt = "À espreita: combo x3 ou especial revela" if oculto() else "Revelado!"
			warn = oculto()
		"rasga":
			txt = "Rasga o escudo que sobrar"
		"lama":
			txt = "Joga lama em 3 peças"
		"congela":
			txt = "Congela 1 peça ao atacar"
		"fareja":
			var fr := GameData.hp < GameData.max_hp() * 0.5
			txt = "Farejou fraqueza: +40%" if fr else "Bate mais forte se você estiver ferido"
			warn = fr
		"galhada":
			txt = "Devolve parte das Flechas comuns"
		"desliza":
			txt = "Derruba 1 pedra ao atacar"
		"investida":
			if _charge_next():
				txt = "INVESTIDA (dano x2)"
				warn = true
			else:
				txt = "Prepara investida"
		"esquiva":
			txt = "Esquivando! -40% de dano" if int(e.get("dodge", 0)) > 0 else "Esquiva após atacar"
			warn = int(e.get("dodge", 0)) > 0
		"rouba":
			var k := _steal_amount()
			txt = (tr("Rouba %d moedas") % k) if k > 0 else "Rouba moedas ao bicar"
		"uivo":
			txt = tr("Uivo +%d%%") % int(round(HOWL_STEP * 100 * int(e.get("fury", 0)))) if int(e.get("fury", 0)) > 0 else "Uiva ao atacar"
		"rede":
			txt = "Prende 2 peças"
		"perfura":
			txt = "Ignora metade do escudo"
		"guarda":
			txt = "Guarda alta: metade do dano" if float(e.get("guard", 0.0)) > 0.0 else "Guarda quebrada"
			warn = float(e.get("guard", 0.0)) > 0.0
		"lingua":
			txt = "Engole carga do arco"
		"mergulho":
			txt = "Mergulho: ignora metade do escudo"
		"voo":
			txt = "Voando: Flechas comuns -25%"
		"cava":
			txt = "Na toca! Flechas pela metade" if int(e.get("toca", 0)) > 0 else "Entra na toca ao atacar"
			warn = int(e.get("toca", 0)) > 0
		"salto":
			txt = "Salta: o 1º golpe da jogada pela metade"
		"veneno":
			txt = "Envenena ao atacar"
		"regenera":
			txt = "Regenera 4% por jogada"
		"tinta":
			txt = "Espirra tinta nas peças"
		"espectral":
			txt = "Espectral: Flechas comuns pela metade" if GameData.unlocked < GameData.SOLAR_AT else "Espectral: use a Flecha Solar!"
			warn = true
		"final":
			txt = "???"
		"fases", "furia":
			txt = "ENFURECIDO" if bool(e.get("phase2", false)) else "Se enfurece com metade da saúde"
			warn = bool(e.get("phase2", false))
	if ability() == "eco":
		txt = tr("Imita: %s") % tr(str(GameData.ABILITY_INFO[_truque()]["name"]))
		warn = true
	return {"text": txt, "dmg": int(attack_damage()), "ability": ability(), "warn": warn}


func _steal_amount() -> int:
	return mini(int(b.coins_gained), 3 + int(b.n) / 5)


## Chamado no fim de cada turno do jogador, antes da contagem regressiva.
func on_turn_end() -> void:
	var e: Dictionary = b.enemy
	_salto_hits = 0
	if int(e.get("dodge", 0)) > 0:
		e["dodge"] = int(e["dodge"]) - 1
		_dodge_hits = 0
	if int(e.get("toca", 0)) > 0:
		e["toca"] = int(e["toca"]) - 1
	if int(e.get("alto", 0)) > 0:
		e["alto"] = int(e["alto"]) - 1
		if int(e["alto"]) == 0:
			_voa_para(0.0)
	if b.combo_move >= 3:
		revela()
	if e.get("dead", false):
		return
	match ability():
		"hiberna":
			if dormindo():
				e["sono"] = int(e["sono"]) - 1
				_cura_inimigo(0.06)
				b.fx.text(b._enemy_hit_pos() + Vector2(40, -190), "Zzz", Color("bcd8ff"), 40, 1.2, Vector2(20, -40))
				if int(e["sono"]) == 0:
					e["sono"] = 1
					acorda()
		"vigia":
			if float(e.get("guard", 0.0)) <= 0.0:
				e["refaz"] = int(e.get("refaz", 4)) - 1
				if int(e["refaz"]) <= 0:
					e["refaz"] = 4
					e["guard"] = roundf(float(e["hp"]) * 0.18)
					var pg: Vector2 = b._enemy_hit_pos()
					b.fx.text(pg + Vector2(0, -180), "Guarda refeita!", Color("cfe2ff"), 34, 1.3)
					b.fx.ring(pg, Color("cfe2ff"), 60, 14, 0.4, 220.0)
					Sfx.play("shield", 0.7)
		"duelo":
			if b.penas_move > 0:
				if int(e.get("tensao", 0)) > 0:
					b.fx.text(b._enemy_hit_pos() + Vector2(0, -180), "Mira atrapalhada!", Color("dcc2ff"), 30, 1.2)
				e["tensao"] = 0
			else:
				e["tensao"] = mini(4, int(e.get("tensao", 0)) + 1)
				b.fx.converge(b._enemy_hit_pos(), Color("ffb08a"), 10, 160, 0.35, 6.0)
				Sfx.play("charge", 1.5, -10.0)
		"galhada":
			var volta := minf(roundf(b.flechas_dano * 0.10), GameData.max_hp() * 0.05) * (GameData.DESP_MULT if b.desp_t > 0 else 1.0)
			if volta >= 1.0:
				var seg := minf(b.block, volta)
				b.block -= seg
				var hpos: Vector2 = b._hero_pos()
				b.fx.streak(b._enemy_hit_pos(), hpos, Color("ffe0b0"), 16.0, 0.3)
				if volta - seg >= 1.0 and not (b.cav and b.cav.bencao > 0):
					b._perde_vida(minf(volta - seg, GameData.hp - 1.0))
					GameData.hp = maxf(1.0, GameData.hp - (volta - seg))
				b.fx.text(hpos + Vector2(50, -200), tr("Galhada -%d") % int(volta), Color("ffb08a"), 28, 1.0)
	if ability() == "fungico" and b.board.cipo_left() > 0 and float(e.get("hp_cur", 0)) < float(e.get("hp", 0)):
		_cura_inimigo(0.02)
	if ability() == "regenera" and not e.get("dead", false) and float(e.get("hp_cur", 0)) < float(e.get("hp", 0)):
		_cura_inimigo(0.04)
	if int(b.countdown) == 2 and _charge_next():
		b.fx.text(b._to_fx(b.ENEMY_POS + Vector2(0, -300) * b.ACTOR_S), "Vai investir!", Color("ff8a5a"), 34, 1.3)
		Sfx.play("roar", 0.7, -6.0)


func _cura_inimigo(parte: float) -> void:
	var e: Dictionary = b.enemy
	var cura := roundf(float(e["hp"]) * parte)
	e["hp_cur"] = minf(float(e["hp"]), float(e["hp_cur"]) + cura)
	b.enemy_bar.set_value(e["hp_cur"])
	var p: Vector2 = b._enemy_hit_pos()
	b.fx.sparkles(p, Color("7dff8f"), 8, 60, 0.7)
	b.fx.text(p + Vector2(0, -150), "+%d" % int(cura), Color("7dff8f"), 28, 1.0)


## A águia sobe (1) ou volta ao chão (0).
func _voa_para(alto: float) -> void:
	var en: Node2D = b.enemy_node
	if en and is_instance_valid(en):
		var tw := en.create_tween()
		tw.tween_property(en, "position", b.ENEMY_POS + Vector2(20, -74.0 * alto) * b.ACTOR_S, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Chamado logo depois de o inimigo atacar.
func after_attack() -> void:
	var e: Dictionary = b.enemy
	e["ab_n"] = int(e.get("ab_n", 0)) + 1
	var top: Vector2 = b._to_fx(b.ENEMY_POS + Vector2(0, -290) * b.ACTOR_S)
	var virou := bool(e.get("phase2", false))
	match _truque():
		"cilada":
			if virou:
				_agarra(3, "O bando prendeu 3 peças!")
		"tremor":
			if virou and b.board.cai_pedras(2) > 0:
				b.add_shake(16.0)
				b.fx.text(b._board_top() + Vector2(0, 70), "Caíram pedras!", Color("e0dbd0"), 32, 1.3)
		"mandinga":
			b.board.espirra_tinta(3, b._enemy_hit_pos(), Color(0.12, 0.30, 0.10))
			b.fx.text(b._board_top() + Vector2(0, 70), "Fumaça verde!", Color("b8f08a"), 32, 1.2)
			_cura_inimigo(0.06)
		"martelo":
			# ab_n já andou: ímpar para par = acabou de bater com tudo
			if int(e["ab_n"]) % 2 == 0:
				b.add_shake(18.0)
				b.fx.onda(b._hero_pos() + Vector2(40, 90), 320.0, 0.45)
				if b.block >= 1.0:
					b.block = 0.0
					b.fx.text(b._hero_pos() + Vector2(110, -150), "Escudo quebrou!", Color("cfe2ff"), 30, 1.2)
					Sfx.play("shield_break")
				if virou and b.board.cai_pedras(2) > 0:
					b.fx.text(b._board_top() + Vector2(0, 70), "Caíram pedras!", Color("e0dbd0"), 32, 1.3)
			else:
				b.fx.text(top, "Ergueu o martelo!", Color("ffd08a"), 32, 1.3)
		"contagio":
			if _semeia(2) > 0:
				b.fx.text(b._board_top() + Vector2(0, 70), "Esporos!", Color("dcbaff"), 32, 1.2)
		"fungico":
			if not (b.cav and b.cav.bencao > 0):
				b.poison = maxi(b.poison, 2)
			if virou:
				var col: int = randi() % int(b.board.W)
				b.board.tentaculo(col)
				b.board.tentaculo((col + 2 + randi() % (int(b.board.W) - 3)) % int(b.board.W))
				b.fx.text(b._board_top() + Vector2(0, 70), "Tentáculos!", Color("d8a8ff"), 34, 1.3)
			else:
				_semeia(3)
				b.fx.text(b._board_top() + Vector2(0, 70), "Esporos venenosos!", Color("dcbaff"), 32, 1.3)
		"desliza":
			if b.board.cai_pedras(1) > 0:
				b.fx.text(b._board_top() + Vector2(0, 70), "Deslizamento!", Color("e0dbd0"), 30, 1.2)
		"estouro":
			if virou:
				b.board.pisoteia()
				b.fx.text(b._board_top() + Vector2(0, 70), "A manada pisoteou uma linha!", Color("ffe0a0"), 30, 1.4)
		"tentaculos":
			b.board.espirra_tinta(6, b._enemy_hit_pos())
			b.fx.text(b._board_top() + Vector2(0, 70), "Tinta!", Color("c8a8ff"), 32, 1.2)
			if virou:
				_agarra(2, "")
		"alturas":
			e["alto"] = 1
			_voa_para(1.0)
			b.fx.text(top, "Subiu!", Color("cfeaff"), 32, 1.1)
			Sfx.play("whoosh", 1.2, -3.0)
		"couraca":
			b.board.congela(2)
			b.fx.text(b._board_top() + Vector2(0, 70), "2 peças congeladas", Color("dff4ff"), 28, 1.2)
		"congela":
			b.board.congela(1)
			b.fx.text(b._board_top() + Vector2(0, 70), "1 peça congelada", Color("dff4ff"), 28, 1.2)
		"lama":
			b.board.espirra_tinta(3, b._enemy_hit_pos(), Color(0.30, 0.17, 0.07))
			b.fx.text(b._board_top() + Vector2(0, 70), "Lama!", Color("e0b080"), 32, 1.2)
		"duelo":
			e["tensao"] = 0
		"espreita":
			e["visto"] = false
			b.fx.text(top, "Sumiu de vista...", Color("cfd8ea"), 28, 1.2)
		"rasga":
			if b.block >= 1.0:
				b.block = 0.0
				b.fx.text(b._hero_pos() + Vector2(110, -150), "Escudo rasgado!", Color("ff9a8a"), 30, 1.2)
				b.fx.shards(b._hero_pos() + Vector2(60, 0), Color("8fc0ff"), 14, 460, 11, 0.6)
				Sfx.play("slash", 0.8)
		"duelista":
			if b.escudos_move > 0:
				b.fx.text(b._hero_pos() + Vector2(110, -190), "Aparou!", Color("b8ecff"), 34, 1.2)
		"esquiva":
			e["dodge"] = 1
			b.fx.text(top, "Esquiva!", Color("ffcf8a"), 32, 1.1)
		"rouba":
			var k := _steal_amount()
			if k > 0:
				b.coins_gained -= k
				b.fx.text(b._ctrl_pos(b.coin_icon) + Vector2(80, 10), tr("-%d moedas!") % k, Color("ff8a7a"), 28, 1.2)
				b.coin_icon.bump()
				Sfx.play("coin", 0.6, -4.0)
		"uivo":
			if int(e.get("fury", 0)) < HOWL_MAX:
				e["fury"] = int(e.get("fury", 0)) + 1
				b.fx.text(top, tr("Auuu! +%d%% ataque") % int(round(HOWL_STEP * 100 * int(e["fury"]))), Color("ffb08a"), 30, 1.2)
				Sfx.play("roar", 1.3, -6.0)
		"rede":
			_agarra(2, "Rede! 2 peças presas")
		"lingua":
			if b.meter > 0.02:
				b.meter = maxf(0.0, b.meter - 0.25)
				b.fx.text(b._ctrl_pos(b.skill_btn) + Vector2(0, -110), "Engoliu a carga!", Color("e0b0ff"), 28, 1.2)
				Sfx.play("whoosh", 0.7)
		"cava":
			e["toca"] = 1
			b.fx.text(top, "Entrou na toca!", Color("d9b48a"), 30, 1.1)
			b.fx.dust(b._enemy_hit_pos() + Vector2(0, 80), 8, 90, 34, 0.8)
		"veneno" when not (b.cav and b.cav.bencao > 0):
			b.poison = 3
			b.fx.text(b._hero_pos() + Vector2(40, -200), "Envenenado!", Color("b8f07a"), 30, 1.2)
			Sfx.play("whoosh", 1.4, -8.0)
		"tinta":
			b.board.espirra_tinta(5, b._enemy_hit_pos())
			b.fx.text(b._board_top() + Vector2(0, 70), "Tinta!", Color("c8a8ff"), 32, 1.2)
	if ability() == "eco":
		var k := ECOS.find(_truque())
		e["eco"] = ECOS[(k + 1 + randi() % (ECOS.size() - 1)) % ECOS.size()]
	if int(b.st.get("nevasca", 0)) > 0 and not e.get("dead", false):
		b.board.congela(3)
		b.fx.text(b._board_top() + Vector2(0, 110), "Nevasca! Peças congeladas", Color("dff4ff"), 30, 1.3)
	b._update_ui()


## Esporos dos contaminados e do Coração: mesmo em fase que começou sem eles, passam a contar.
func _semeia(n: int) -> int:
	b.board.esporo = true
	return b.board.semeia(n, b._enemy_hit_pos())


func _agarra(n: int, aviso: String) -> void:
	var presas: Array = b.board.soltas().slice(0, mini(n, maxi(0, b.board.W * b.board.H / 3 - b.board.presas())))
	for c in presas:
		b.board.prende(c)
	if not presas.is_empty() and aviso != "":
		b.fx.text(b._board_top() + Vector2(0, 70), aviso, Color("c4f0a0"), 30, 1.3)
	if b.board.find_moves().is_empty():
		b.board._shuffle()


## A Flecha de Corda desfaz a investida que estava pronta.
func cancela_investida() -> void:
	if _charge_next():
		b.enemy["ab_n"] = int(b.enemy.get("ab_n", 0)) + 1


## Dano que realmente entra: esquiva, guarda alta e arco contra chefes.
func filter_damage(v: float, big: bool, crit := false) -> float:
	var e: Dictionary = b.enemy
	v *= damage_mult(big, crit)
	if bool(e.get("boss", false)) and GameData.wears("arco_osso"):
		v *= 1.25
	if int(e.get("couraca", 0)) > 0:
		v *= 0.5
	var g := float(e.get("guard", 0.0))
	if g > 0.0:
		if big:
			g = 0.0
		else:
			v *= 0.5
			g = maxf(0.0, g - v)
		e["guard"] = g
		if g <= 0.0:
			var p: Vector2 = b._enemy_hit_pos()
			b.fx.text(p + Vector2(0, -170), "Guarda quebrada!", Color("cfe2ff"), 38, 1.4)
			b.fx.shards(p, Color("c8d6ec"), 22, 620, 13, 0.8)
			b.add_shake(8.0)
			Sfx.play("shield_break")
			b._update_ui()
	return v


## Multiplicador do dano causado ao inimigo (esquiva da Raposa).
func damage_mult(big: bool, crit := false) -> float:
	var e: Dictionary = b.enemy
	var m := 1.0
	if not big:
		match ability():
			"voo":
				if not crit:
					m *= 0.75
			"cava":
				if int(e.get("toca", 0)) > 0:
					m *= 0.5
			"salto":
				_salto_hits += 1
				if _salto_hits <= 2:
					m *= 0.5
					if _salto_hits == 1:
						b.fx.text(b._enemy_hit_pos() + Vector2(0, -140), "Saltou!", Color("ffe08a"), 26, 0.8)
			"alturas":
				if int(e.get("alto", 0)) > 0 and not crit:
					m *= 0.4
			"eco":
				if not crit:
					m *= 0.75
			"espectral":
				m *= 0.75 if GameData.unlocked >= GameData.SOLAR_AT else 0.5
	if big or int(e.get("dodge", 0)) <= 0:
		return m
	_dodge_hits += 1
	if _dodge_hits == 1:
		b.fx.text(b._enemy_hit_pos() + Vector2(0, -140), "Desviou!", Color("ffcf8a"), 26, 0.8)
	return m * DODGE_MULT


## Depois de o inimigo levar dano: a virada de cada chefe na metade da saúde.
func on_enemy_damaged(_v := 0.0, big := false, crit := false) -> void:
	var e: Dictionary = b.enemy
	if dormindo() and (big or crit):
		acorda()
	var ab := ability()
	if not VIRADAS.has(ab) or bool(e.get("phase2", false)) or e.get("dead", false) or e.has("couraca0"):
		return
	if float(e["hp_cur"]) <= float(e["hp"]) * 0.5 and float(e["hp_cur"]) > 0.0:
		e["phase2"] = true
		match ab:
			"fases", "furia":
				e["every"] = maxi(2, int(e["every"]) - 1)
				b.countdown = mini(int(b.countdown), int(e["every"]))
			"hiberna":
				e["sono"] = 3
			"couraca":
				e["couraca"] = 4
				b.fx.converge(b._enemy_hit_pos(), Color("cfeaff"), 30, 300, 0.4, 9.0)
		b.fx.text(b._enemy_hit_pos() + Vector2(0, -170), str(VIRADAS[ab][0]), VIRADAS[ab][1], 44, 1.6, Vector2(0, -30), 1.0)
		if ab != "hiberna":
			b.screen_flash(Color(VIRADAS[ab][1], 1.0), 0.2)
			b.add_shake(12.0)
			Sfx.play("roar", 0.6, 2.0)
		else:
			Sfx.play("whoosh", 0.5, -4.0)
		b._refresh_intent()
		b._update_ui()


## Derrota do inimigo: conta para missões e devolve o drop garantido.
func on_enemy_defeated() -> int:
	var e: Dictionary = b.enemy
	GameData.count("k_" + str(e.get("id", "")))
	return GameData.drop_amount(e, int(b.n))


# ---------------- contadores de missões ----------------

func _on_group(shape: String, _kind: int, _c: Vector2, _count: int, _combo: int) -> void:
	match shape:
		"4": GameData.count("perf")
		"5": GameData.count("expl")
		"L": GameData.count("rajada")
		"Q": GameData.count("quad")


func _on_cascade(c: int) -> void:
	if c == 4:
		GameData.count("combo4")


func _on_ice(_p: Vector2, broken: bool) -> void:
	if broken:
		GameData.count("ice")
		racha_couraca(1)


func _on_collect(_p: Vector2) -> void:
	GameData.count("bolota")


func on_skill() -> void:
	GameData.count("skill")


# ---------------- fim de fase ----------------

func on_victory(stars: int) -> void:
	if stars >= 3:
		GameData.count("wins3")
	Meta.on_win()
	if GameData.autotest:
		print("AUTOTEST meta stage=%d booster=%s streak=%d start_sp=%d build_stars=%d bld=%s" % [b.n, booster if booster != "" else "-", GameData.streak, start_specials, GameData.build_stars(), str(GameData.buildings)])


func on_defeat() -> void:
	Meta.on_loss()
