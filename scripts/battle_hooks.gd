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

var b: Node                    # a batalha (battle.gd)
var booster := ""
var start_specials := 0
var _dodge_hits := 0


func _ready() -> void:
	b = get_parent()
	b.board.group_formed.connect(_on_group)
	b.board.cascade.connect(_on_cascade)
	b.board.ice_cracked.connect(_on_ice)
	b.board.collected.connect(_on_collect)
	_apply_start()


# ---------------- começo da fase ----------------

func _apply_start() -> void:
	booster = Meta.take_booster()
	start_specials = Meta.streak_specials()
	var notes := []
	var meter0 := GameData.start_meter()
	if meter0 > 0.0:
		b.meter = maxf(b.meter, meter0)
	match booster:
		"b_perf":
			start_specials += 1
			notes.append("Flecha Perfurante pronta!")
		"b_cha":
			var heal := GameData.max_hp() * 0.3
			GameData.hp = minf(GameData.max_hp(), GameData.hp + heal)
			notes.append("Chá de Bolota: +%d de vida" % int(heal))
		"b_capa":
			b.block = maxf(b.block, 30.0)
			notes.append("Capa de Lã: +30 de escudo")
		"b_isca":
			b.countdown += 2
			notes.append("Isca de Fumaça: o inimigo se distrai")
	if Meta.streak_specials() > 0:
		notes.append("%d vitórias seguidas: +%d Perfurante" % [GameData.streak, Meta.streak_specials()])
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
			if p != null and p.kind != 9 and p.ice == 0 and p.special == 0:
				cand.append(p)
	cand.shuffle()
	for i in mini(k, cand.size()):
		cand[i].set_special(1 if i % 2 == 0 else 2)  # Perfurante horizontal / vertical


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


## Dano do próximo ataque do inimigo (antes do escudo).
func attack_damage() -> float:
	var e: Dictionary = b.enemy
	var dmg := float(e.get("atk", 0))
	dmg *= 1.0 + HOWL_STEP * int(e.get("fury", 0))
	if _charge_next():
		dmg *= CHARGE_MULT
	if bool(e.get("phase2", false)):
		dmg *= FURY_ATK
	return roundf(dmg)


## Desafio de toque do próximo golpe (cada ataque de cada bicho tem o seu, ver qte.gd).
func qte_id() -> String:
	var id := str(b.enemy.get("id", "coelho"))
	if ability() == "investida":
		return "investida" if _charge_next() else "javali"
	if bool(b.enemy.get("phase2", false)):
		return "alfa_furia"
	return id


## Texto curto + dano previsto, para a telegrafia (ícone de intenção / contador).
func preview() -> Dictionary:
	var e: Dictionary = b.enemy
	if e.is_empty() or e.get("dead", false) or int(e.get("every", 0)) <= 0:
		return {"text": "", "dmg": 0, "ability": "", "warn": false}
	var txt := ""
	var warn := false
	match ability():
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
			txt = ("Rouba %d moedas" % k) if k > 0 else "Rouba moedas ao bicar"
		"uivo":
			txt = "Uivo +%d%%" % int(round(HOWL_STEP * 100 * int(e.get("fury", 0)))) if int(e.get("fury", 0)) > 0 else "Uiva ao atacar"
		"fases":
			txt = "ENFURECIDO" if bool(e.get("phase2", false)) else "Se enfurece com 50% de vida"
			warn = bool(e.get("phase2", false))
	return {"text": txt, "dmg": int(attack_damage()), "ability": ability(), "warn": warn}


func _steal_amount() -> int:
	return mini(int(b.coins_gained), 3 + int(b.n) / 5)


## Chamado no fim de cada turno do jogador, antes da contagem regressiva.
func on_turn_end() -> void:
	var e: Dictionary = b.enemy
	if int(e.get("dodge", 0)) > 0:
		e["dodge"] = int(e["dodge"]) - 1
		_dodge_hits = 0
	if int(b.countdown) == 2 and _charge_next():
		b.fx.text(b._to_fx(b.ENEMY_POS + Vector2(0, -300) * b.ACTOR_S), "Vai investir!", Color("ff8a5a"), 34, 1.3)
		Sfx.play("roar", 0.7, -6.0)


## Chamado logo depois de o inimigo atacar.
func after_attack() -> void:
	var e: Dictionary = b.enemy
	e["ab_n"] = int(e.get("ab_n", 0)) + 1
	var top: Vector2 = b._to_fx(b.ENEMY_POS + Vector2(0, -290) * b.ACTOR_S)
	match ability():
		"esquiva":
			e["dodge"] = 1
			b.fx.text(top, "Esquiva!", Color("ffcf8a"), 32, 1.1)
		"rouba":
			var k := _steal_amount()
			if k > 0:
				b.coins_gained -= k
				b.fx.text(b._ctrl_pos(b.coin_icon) + Vector2(80, 10), "-%d (Corvo!)" % k, Color("ff8a7a"), 28, 1.2)
				b.coin_icon.bump()
				Sfx.play("coin", 0.6, -4.0)
		"uivo":
			if int(e.get("fury", 0)) < HOWL_MAX:
				e["fury"] = int(e.get("fury", 0)) + 1
				b.fx.text(top, "Auuu! +%d%% ataque" % int(round(HOWL_STEP * 100 * int(e["fury"]))), Color("ffb08a"), 30, 1.2)
				Sfx.play("roar", 1.3, -6.0)
	b._update_ui()


## Multiplicador do dano causado ao inimigo (esquiva da Raposa).
func damage_mult(big: bool) -> float:
	if big or int(b.enemy.get("dodge", 0)) <= 0:
		return 1.0
	_dodge_hits += 1
	if _dodge_hits == 1:
		b.fx.text(b._enemy_hit_pos() + Vector2(0, -140), "Desviou!", Color("ffcf8a"), 26, 0.8)
	return DODGE_MULT


## Depois de o inimigo levar dano (fase do Lobo Alfa).
func on_enemy_damaged() -> void:
	var e: Dictionary = b.enemy
	if ability() != "fases" or bool(e.get("phase2", false)) or e.get("dead", false):
		return
	if float(e["hp_cur"]) <= float(e["hp"]) * 0.5 and float(e["hp_cur"]) > 0.0:
		e["phase2"] = true
		e["every"] = maxi(2, int(e["every"]) - 1)
		b.countdown = mini(int(b.countdown), int(e["every"]))
		b.fx.text(b._enemy_hit_pos() + Vector2(0, -170), "ENFURECIDO!", Color("ff5a3a"), 48, 1.6, Vector2(0, -30), 1.0)
		b.screen_flash(Color(1, 0.3, 0.2), 0.2)
		b.add_shake(12.0)
		Sfx.play("roar", 0.6, 2.0)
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


func _on_cascade(c: int) -> void:
	if c == 4:
		GameData.count("combo4")


func _on_ice(_p: Vector2, broken: bool) -> void:
	if broken:
		GameData.count("ice")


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


## Linhas extras da tela de resultado: [texto, cor].
func result_lines(win: bool) -> Array:
	var out := []
	if win:
		var sp := Meta.streak_specials()
		if GameData.streak >= 2:
			var txt := "Vitórias seguidas: %d" % GameData.streak
			if sp > 0:
				txt += " · a próxima fase começa com %d Perfurante" % sp
			else:
				txt += " · com %d, a próxima começa com 1 Perfurante" % Meta.STREAK_STEP
			out.append([txt, Color("ffd27a")])
		if GameData.wool > 0:
			out.append(["Curral: %d de %d Lãs para colher na Vila" % [GameData.wool, Meta.wool_cap()], Color("9be3a0")])
		var q := Meta.quests_ready()
		var c := Meta.chests_ready()
		if c > 0:
			out.append(["Baú de estrelas pronto na Vila!", Color("f2c94c")])
		if q > 0:
			out.append(["%d missão(ões) concluída(s): pegue a recompensa na Vila" % q, Color("9be3a0")])
	else:
		out.append(["A sequência de vitórias zerou.", Color(1, 1, 1, 0.6)])
	return out
