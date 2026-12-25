extends RefCounted
## Meta-jogo de Pedravale: construções (estrelas de fase + materiais), receitas da Oficina,
## consumíveis de começo de fase, missões curtas, baús de progresso em ordem fixa e
## vitórias seguidas. Só dados e regras; a tela fica em village.gd.
## Tudo é determinístico (sem sorteio): o jogador sempre sabe o que vai ganhar.

const Unlocks = preload("res://scripts/unlocks.gd")

# ---------------- construções ----------------
# Cada nível: stars = estrelas de fase gastas (não compráveis), cost = materiais/moedas,
# req = fase liberada mínima, perk = o que o nível libera (texto do painel).
const BUILDINGS := [
	{"id": "estalagem", "name": "Estalagem do Tomé", "x": 170.0, "levels": [
		{"stars": 2, "req": 8, "cost": {"palha": 3, "coins": 20}, "perk": "Descanso recupera 55% da saúde (antes 40%)."},
		{"stars": 5, "req": 15, "cost": {"la": 3, "couro": 2, "coins": 60}, "perk": "Descanso custa 1/3 a menos."},
	]},
	{"id": "oficina", "name": "Oficina de Oren", "x": 420.0, "levels": [
		{"stars": 2, "req": 7, "cost": {"palha": 4}, "perk": "Abre a Oficina: Corda Trançada e Couro Curtido."},
		{"stars": 5, "req": 10, "cost": {"corda": 2, "pelagem": 3, "coins": 40}, "perk": "Receitas: Corda Reforçada e Flecha Perfurante."},
		{"stars": 8, "req": 20, "cost": {"corda_ref": 2, "couro_cur": 2, "presa": 2, "coins": 120}, "perk": "Receita: Corda de Arqueiro. Disparo Certeiro +10%."},
	]},
	{"id": "horta", "name": "Horta de Marta", "x": 665.0, "levels": [
		{"stars": 3, "req": 9, "cost": {"palha": 3, "pelagem": 1}, "perk": "Receita: Chá de Bolota (cura no começo da fase)."},
		{"stars": 5, "req": 14, "cost": {"bolota": 3, "couro": 1, "coins": 50}, "perk": "Cada Erva cura +15%."},
	]},
	{"id": "curral", "name": "Curral do Tomé", "x": 905.0, "levels": [
		{"stars": 3, "req": 10, "cost": {"palha": 4, "pelagem": 2}, "perk": "As ovelhas voltam: 1 Lã por vitória, para colher no Curral (cabem 6). Receita: Manta de Lã."},
		{"stars": 6, "req": 17, "cost": {"couro": 3, "la": 4, "coins": 80}, "perk": "+10 de saúde máxima. Cabem 10 Lãs. Receita: Capa de Lã."},
	]},
	{"id": "campo", "name": "Campo de Tiro", "x": 1150.0, "levels": [
		{"stars": 3, "req": 12, "cost": {"palha": 5, "penas": 1}, "perk": "Receita: Isca de Fumaça. +1 missão ativa (3)."},
		{"stars": 5, "req": 18, "cost": {"corda": 2, "penas": 3, "coins": 60}, "perk": "Missões dão +50% de recompensa."},
		{"stars": 7, "req": 24, "cost": {"corda_ref": 2, "couro_cur": 1, "coins": 140}, "perk": "Cada Flecha causa +8% de dano."},
	]},
	{"id": "torre", "name": "Torre dos Vigias", "x": 1415.0, "levels": [
		{"stars": 7, "req": 21, "cost": {"couro_cur": 2, "corda_ref": 1, "presa": 2, "coins": 100}, "perk": "Sentinela: começa cada fase com 30% do Disparo Certeiro."},
		{"stars": 9, "req": 27, "cost": {"corda_arq": 1, "presa": 3, "la": 3, "coins": 160}, "perk": "Vitórias seguidas dão até 2 Perfurantes no começo."},
	]},
]

# ---------------- receitas ----------------
# need = {"construção": nível}; out = item produzido (1 unidade).
const RECIPES := [
	{"out": "corda", "in": {"palha": 3}, "need": {"oficina": 1}},
	{"out": "couro_cur", "in": {"couro": 2, "palha": 1}, "need": {"oficina": 1}},
	{"out": "corda_ref", "in": {"corda": 1, "pelagem": 2}, "need": {"oficina": 2}},
	{"out": "manta", "in": {"la": 3, "pelagem": 1}, "need": {"curral": 1, "oficina": 1}},
	{"out": "corda_arq", "in": {"corda_ref": 1, "penas": 2, "presa": 1}, "need": {"oficina": 3}},
	{"out": "b_perf", "in": {"penas": 2, "corda": 1, "coins": 15}, "need": {"oficina": 2}},
	{"out": "b_cha", "in": {"bolota": 2, "palha": 2}, "need": {"horta": 1}},
	{"out": "b_capa", "in": {"la": 2, "couro": 1}, "need": {"curral": 2}},
	{"out": "b_isca", "in": {"penas": 2, "palha": 2}, "need": {"campo": 1}},
]

# ---------------- missões (lista fixa; depois repete com metas maiores) ----------------
const QUESTS := [
	{"key": "wins", "goal": 2, "text": "Vença %d fases", "rew": {"coins": 30, "palha": 3}},
	{"key": "perf", "goal": 3, "text": "Forme %d Perfurantes (4 em linha)", "rew": {"pelagem": 2, "coins": 20}},
	{"key": "rajada", "goal": 1, "text": "Forme %d Explosiva (L ou T)", "rew": {"penas": 2, "coins": 20}},
	{"key": "skill", "goal": 2, "text": "Use o Disparo Certeiro %d vezes", "rew": {"coins": 40, "palha": 2}},
	{"key": "wins3", "goal": 2, "text": "Vença %d fases com 3 estrelas", "rew": {"bolota": 2, "coins": 30}},
	{"key": "combo4", "goal": 2, "text": "Faça %d combos x4 ou maiores", "rew": {"b_perf": 1}},
	{"key": "ice", "goal": 12, "text": "Quebre %d peças de gelo", "rew": {"palha": 4, "pelagem": 2}},
	{"key": "k_corvo", "goal": 4, "text": "Espante %d Corvos Ladrões", "rew": {"penas": 3}},
	{"key": "expl", "goal": 2, "text": "Forme %d peças de cores (5 em linha)", "rew": {"couro": 2, "coins": 30}},
	{"key": "rajada", "goal": 3, "text": "Forme %d Explosivas", "rew": {"coins": 60, "b_capa": 1}},
	{"key": "k_javali", "goal": 3, "text": "Espante %d Javalis", "rew": {"couro": 3}},
	{"key": "bolota", "goal": 6, "text": "Leve %d Bolotas Douradas ao fundo", "rew": {"b_isca": 1, "coins": 30}},
	{"key": "k_lobo_jovem", "goal": 5, "text": "Espante %d Lobos Jovens", "rew": {"presa": 2, "coins": 40}},
	{"key": "craft", "goal": 3, "text": "Fabrique %d itens na Oficina", "rew": {"la": 2, "coins": 50}},
	{"key": "k_batedor", "goal": 4, "text": "Espante %d Batedores", "rew": {"ferro": 3, "coins": 40}},
	{"key": "tocha", "goal": 8, "text": "Acenda %d tochas", "rew": {"mel": 2, "coins": 50}},
	{"key": "k_goblin", "goal": 3, "text": "Espante %d Goblins", "rew": {"ferro": 4}},
	{"key": "cipo", "goal": 15, "text": "Corte %d cipós", "rew": {"erva_lua": 2, "coins": 50}},
	{"key": "streak3", "goal": 1, "text": "Vença 3 fases seguidas (%d vez)", "rew": {"b_perf": 1, "coins": 40}},
]

const QUEST_AT := {"k_batedor": 24, "tocha": 37, "k_goblin": 39, "cipo": 42}

# ---------------- baús de progresso (ordem fixa, um a cada CHEST_STEP estrelas) ----------------
const CHEST_STEP := 6
const CHESTS := [
	{"coins": 40, "palha": 4, "pelagem": 2},
	{"coins": 50, "b_cha": 1, "penas": 2},
	{"coins": 60, "corda": 2, "couro": 2},
	{"coins": 60, "b_perf": 1, "bolota": 2},
	{"coins": 80, "pelagem": 4, "b_capa": 1},
	{"coins": 80, "corda_ref": 1, "penas": 3},
	{"coins": 100, "b_isca": 1, "couro_cur": 1},
	{"coins": 100, "presa": 3, "b_perf": 1},
	{"coins": 120, "la": 4, "bolota": 3},
	{"coins": 120, "corda_ref": 2, "b_cha": 1},
	{"coins": 140, "couro_cur": 2, "ferro": 2},
	{"coins": 140, "b_perf": 2, "penas": 5},
	{"coins": 160, "manta": 2, "ferro": 3},
	{"coins": 160, "presa": 5, "b_capa": 1},
	{"coins": 180, "mel": 2, "ferro": 4},
	{"coins": 200, "corda_arq": 1, "b_isca": 2},
	{"coins": 200, "erva_lua": 2, "mel": 2},
	{"coins": 240, "ferro": 5, "b_perf": 2},
	{"coins": 240, "concha": 4, "manta": 2},
	{"coins": 300, "erva_lua": 3, "concha": 5},
]

const STREAK_STEP := 3


# ======================= construções =======================

static func building(id: String) -> Dictionary:
	for b in BUILDINGS:
		if b["id"] == id:
			return b
	return {}


static func next_level(b: Dictionary) -> Dictionary:
	var lv := GameData.bld(b["id"])
	var levels: Array = b["levels"]
	return levels[lv] if lv < levels.size() else {}


static func build_state(b: Dictionary) -> String:
	var nl := next_level(b)
	if nl.is_empty():
		return "max"
	if GameData.unlocked < int(nl["req"]) and not GameData.act_done:
		return "locked"
	if GameData.build_stars() < int(nl["stars"]) or not GameData.can_afford(nl["cost"]):
		return "missing"
	return "ok"


static func build(id: String) -> bool:
	var b := building(id)
	if b.is_empty() or build_state(b) != "ok":
		return false
	var nl := next_level(b)
	_pay(nl["cost"])
	GameData.stars_spent += int(nl["stars"])
	GameData.buildings[id] = GameData.bld(id) + 1
	if id == "curral" and GameData.bld(id) == 2:
		GameData.hp += 10.0
	GameData.save_game()
	GameData.data_changed.emit()
	return true


static func _pay(cost: Dictionary) -> void:
	for k in cost:
		if k == "coins":
			GameData.coins -= int(cost[k])
		else:
			GameData.mats[k] = GameData.mat(k) - int(cost[k])


static func _give(rew: Dictionary) -> void:
	for k in rew:
		if k == "coins":
			GameData.coins += int(rew[k])
		else:
			GameData.add_mat(k, int(rew[k]))


# ======================= receitas =======================

static func recipe_for(out: String) -> Dictionary:
	for r in RECIPES:
		if r["out"] == out:
			return r
	return {}


static func recipe_open(r: Dictionary) -> bool:
	var need: Dictionary = r["need"]
	for k in need:
		if GameData.bld(k) < int(need[k]):
			return false
	return true


static func need_text(r: Dictionary) -> String:
	var parts := []
	var need: Dictionary = r["need"]
	for k in need:
		if GameData.bld(k) < int(need[k]):
			parts.append(GameData.tr("%s Nv %d") % [GameData.tr(building(k)["name"]), int(need[k])])
	return GameData.tr("Requer %s") % ", ".join(parts)


static func can_craft(r: Dictionary) -> bool:
	return recipe_open(r) and GameData.can_afford(r["in"])


static func craft(out: String) -> bool:
	var r := recipe_for(out)
	if r.is_empty() or not can_craft(r):
		return false
	_pay(r["in"])
	GameData.add_mat(out, 1)
	GameData.count("craft")
	GameData.save_game()
	GameData.data_changed.emit()
	return true


# ======================= consumíveis =======================

static func owned_boosters() -> Array:
	var out := []
	for k in GameData.BOOSTER_ORDER:
		if GameData.mat(k) > 0:
			out.append(k)
	return out


static func select_booster(id: String) -> void:
	GameData.next_booster = id if (id != "" and GameData.mat(id) > 0) else ""
	GameData.save_game()


## Chamado pela batalha no começo da fase: consome o consumível escolhido (no máximo 1 por fase).
static func take_booster() -> String:
	var id := GameData.next_booster
	GameData.next_booster = ""
	if id == "" or GameData.mat(id) <= 0:
		return ""
	GameData.mats[id] = GameData.mat(id) - 1
	GameData.count("booster")
	return id


# ======================= missões =======================

static func quest_slots() -> int:
	return 3 if GameData.bld("campo") >= 1 else 2


static func _quest_def(idx: int) -> Dictionary:
	var base: Dictionary = QUESTS[idx % QUESTS.size()]
	var cycle := idx / QUESTS.size()
	var mult := 1.0 + 0.5 * cycle
	var rew := {}
	var rb: Dictionary = base["rew"]
	var rew_mult := mult * (1.5 if GameData.bld("campo") >= 2 else 1.0)
	for k in rb:
		var is_booster := str(GameData.MATERIALS.get(k, {}).get("cat", "")) == "booster"
		rew[k] = int(rb[k]) if is_booster else int(ceil(int(rb[k]) * rew_mult))
	var goal := int(ceil(int(base["goal"]) * mult))
	return {"key": base["key"], "goal": goal, "text": GameData.tr(str(base["text"])) % goal, "rew": rew}


## Mantém as vagas de missão cheias (ordem fixa).
static func fill_quests() -> void:
	while GameData.quests.size() < quest_slots():
		var idx := GameData.quest_next
		GameData.quest_next += 1
		# pedidos de lugares que ainda não foram alcançados ficam para a próxima volta
		if GameData.unlocked < int(QUEST_AT.get(QUESTS[idx % QUESTS.size()]["key"], 1)):
			continue
		var key: String = QUESTS[idx % QUESTS.size()]["key"]
		GameData.quests.append({"q": idx, "base": int(GameData.counters.get(key, 0))})


static func quest_info(i: int) -> Dictionary:
	var q: Dictionary = GameData.quests[i]
	var d := _quest_def(int(q["q"]))
	var prog := int(GameData.counters.get(d["key"], 0)) - int(q["base"])
	d["prog"] = clampi(prog, 0, int(d["goal"]))
	d["done"] = prog >= int(d["goal"])
	return d


static func quests_ready() -> int:
	fill_quests()
	var c := 0
	for i in GameData.quests.size():
		if quest_info(i)["done"]:
			c += 1
	return c


static func claim_quest(i: int) -> Dictionary:
	if i < 0 or i >= GameData.quests.size():
		return {}
	var d := quest_info(i)
	if not d["done"]:
		return {}
	_give(d["rew"])
	GameData.quests.remove_at(i)
	fill_quests()
	GameData.save_game()
	GameData.data_changed.emit()
	return d["rew"]


# ======================= baús =======================

static func chest_content(k: int) -> Dictionary:
	var base: Dictionary = CHESTS[k % CHESTS.size()]
	var cycle := k / CHESTS.size()
	var out := {}
	for key in base:
		out[key] = int(base[key]) if cycle == 0 or str(GameData.MATERIALS.get(key, {}).get("cat", "")) == "booster" else int(ceil(int(base[key]) * (1.0 + 0.5 * cycle)))
	return out


static func chest_threshold(k: int) -> int:
	return CHEST_STEP * (k + 1)


static func chests_ready() -> int:
	return maxi(0, GameData.total_stars() / CHEST_STEP - GameData.chests_opened)


## Raridade do baú: ele começa de madeira e, ao abrir, pode subir para ferro, ouro e lendário.
## O 10º baú seguido sem ouro vem de ouro garantido.
const CHEST_TIERS := ["Madeira", "Ferro", "Ouro", "Lendário"]
const CHEST_UP := [0.40, 0.35, 0.25]
const CHEST_MULT := [1.0, 1.6, 2.4, 3.6]
const CHEST_COLORS := [Color("ffcc66"), Color("cfe3ff"), Color("ffd23a"), Color("d38bff")]


static func roll_tier(bonus := 0.0) -> int:
	var t := 0
	while t < 3 and randf() < CHEST_UP[t] + bonus:
		t += 1
	if GameData.chest_pity >= 9:
		t = maxi(t, 2)
	GameData.chest_pity = 0 if t >= 2 else GameData.chest_pity + 1
	return t


## O conteúdo cresce com a raridade; ouro e lendário trazem itens raros (e essências, com a árvore aberta).
static func chest_tiered(k: int, tier: int) -> Dictionary:
	var out := {}
	var base := chest_content(k)
	for key in base:
		var cat := str(GameData.MATERIALS.get(key, {}).get("cat", ""))
		out[key] = int(base[key]) if cat == "booster" and tier < 2 else int(ceil(int(base[key]) * CHEST_MULT[tier]))
	if tier >= 1:
		var b: String = GameData.BOOSTER_ORDER[k % GameData.BOOSTER_ORDER.size()]
		out[b] = int(out.get(b, 0)) + 1
	if tier >= 2:
		var raro := ""
		for m in ["presa", "ferro", "concha", "chifre", "seda", "gelo_eterno", "pena_aguia"]:
			for n in range(1, GameData.unlocked + 1):
				if GameData.stage_loot(n, 1).has(m):
					raro = m
					break
		if raro != "":
			out[raro] = int(out.get(raro, 0)) + 3 + 2 * tier
	if tier >= 3:
		out["b_perf"] = int(out.get("b_perf", 0)) + 2
		if GameData.tree_open():
			for el in GameData.TREE_ORDER:
				var e: String = GameData.ESSENCIA[el]
				out[e] = int(out.get(e, 0)) + 2
	return out


## Abre o próximo baú de estrelas. Devolve o conteúdo e a raridade em "_tier".
static func open_chest() -> Dictionary:
	if chests_ready() <= 0:
		return {}
	var tier := roll_tier()
	var c := chest_tiered(GameData.chests_opened, tier)
	GameData.chests_opened += 1
	_give(c)
	GameData.save_game()
	GameData.data_changed.emit()
	var out := c.duplicate()
	out["_tier"] = tier
	return out


## Baú do Dia (7º dia do calendário): chance maior de subir de raridade.
static func open_daily_chest() -> Dictionary:
	var tier := roll_tier(0.12)
	var c := chest_tiered(GameData.chests_opened + GameData.daily_i, tier)
	_give(c)
	GameData.save_game()
	GameData.data_changed.emit()
	var out := c.duplicate()
	out["_tier"] = tier
	return out


# ======================= vitórias seguidas =======================

static func streak_specials() -> int:
	var cap := 2 if GameData.bld("torre") >= 2 else 1
	return mini(GameData.streak / STREAK_STEP, cap)


## Lã que cabe no Curral (ganha 1 por vitória, colhida na Vila).
static func wool_cap() -> int:
	return [0, 6, 10][clampi(GameData.bld("curral"), 0, 2)]


## Colhe a lã guardada no Curral. Devolve quantas.
static func collect_wool() -> int:
	var n := GameData.wool
	if n <= 0:
		return 0
	GameData.wool = 0
	GameData.add_mat("la", n)
	GameData.save_game()
	GameData.data_changed.emit()
	return n


## Colheita rápida: repete na hora uma fase já vencida e entrega os itens das estrelas que você tem nela.
static func quick_farm(n: int) -> Dictionary:
	var s := GameData.stage_stars(n)
	if s <= 0 or GameData.lives_now() <= 0:
		return {}
	GameData.use_life()
	var out := {"coins": 8 + 2 * n}
	var loot := GameData.stage_loot(n, s)
	for k in loot:
		if int(loot[k]) > 0:
			out[k] = int(loot[k])
	_give(out)
	GameData.count("farm")
	GameData.save_game()
	GameData.data_changed.emit()
	return out


static func on_win() -> void:
	GameData.streak += 1
	if GameData.streak % STREAK_STEP == 0:
		GameData.count("streak3")
	GameData.count("wins")
	GameData.wool = mini(wool_cap(), GameData.wool + 1)


static func on_loss() -> void:
	GameData.streak = 0


# ======================= textos =======================

static func cost_text(cost: Dictionary) -> String:
	var parts := []
	for k in cost:
		if k == "coins":
			parts.append(GameData.tr("%d moedas") % int(cost[k]))
		else:
			parts.append("%d %s" % [int(cost[k]), GameData.tr(GameData.MATERIALS[k]["name"])])
	return ", ".join(parts)


## Algo a fazer na vila? (para o selo do mapa)
static func village_alert() -> String:
	if quests_ready() > 0 and Unlocks.has("missoes"):
		return "missoes"
	if GameData.wool >= wool_cap() and GameData.wool > 0:
		return "la"
	if Unlocks.has("obras"):
		for b in BUILDINGS:
			if build_state(b) == "ok":
				return "obra"
	if Unlocks.has("vila"):
		for u in GameData.UPGRADES:
			if GameData.upg(u.id) < GameData.vila_teto() and GameData.can_afford(GameData.upgrade_cost(u)):
				return "melhoria"
	return ""


## Algo a fazer em Alcor? Lobo para curar ou evoluir, aula ou peça da Forja ao alcance.
static func city_alert() -> String:
	if not GameData.alcor():
		return ""
	var pn := GameData.pet_next()
	if not pn.is_empty() and GameData.can_afford(pn["cost"]):
		return "lobo"
	if Unlocks.has("forja"):
		for g in GameData.GEAR:
			if not GameData.gear.has(g["id"]) and GameData.can_afford(g["cost"]):
				return "forja"
	for u in GameData.UPGRADES:
		if GameData.upg(u.id) >= GameData.vila_teto() and GameData.upg(u.id) < GameData.upg_cap() and GameData.can_afford(GameData.upgrade_cost(u)):
			return "treino"
	return ""


# ======================= jogador automático =======================

## Usa os sistemas da vila de forma simples (teste automático).
static func auto_step(next_stage: int) -> void:
	fill_quests()
	if Unlocks.has("missoes"):
		for i in range(GameData.quests.size() - 1, -1, -1):
			claim_quest(i)
	collect_wool()
	while chests_ready() > 0:
		open_chest()
	var built := Unlocks.has("obras")
	while built:
		built = false
		for b in BUILDINGS:
			if build(b["id"]):
				built = true
	# matéria-prima para os pedidos das construções e melhorias
	for b in BUILDINGS:
		var nl := next_level(b)
		if not nl.is_empty():
			_auto_craft_for(nl["cost"])
	for u in GameData.UPGRADES:
		if GameData.upg(u.id) < GameData.upg_cap():
			_auto_craft_for(GameData.upgrade_cost(u))
	# Alcor: primeiro o lobo, depois um arco e uma capa
	if GameData.alcor():
		GameData.pet_up()
		if GameData.pet > 0:
			for id in ["arco_longo", "capa_cinza", "arco_osso", "capa_mar"]:
				var gd := GameData.gear_def(id)
				if Unlocks.has("forja") and not GameData.gear.has(id) and GameData.coins > int(gd["cost"]["coins"]) * 2:
					_auto_craft_for(gd["cost"])
					GameData.forge_gear(id)
		GameData.gear_on["arco"] = "arco_osso" if GameData.gear.has("arco_osso") and next_stage % 10 == 0 else ("arco_longo" if GameData.gear.has("arco_longo") else "")
	# consumível só para a fase difícil
	if next_stage >= 1 and next_stage <= GameData.stages.size() and bool(GameData.stage(next_stage)["hard"]):
		for k in ["b_perf", "b_capa", "b_cha", "b_isca"]:
			if GameData.mat(k) <= 0:
				var r := recipe_for(k)
				if can_craft(r):
					craft(k)
			if GameData.mat(k) > 0:
				select_booster(k)
				break


static func _auto_craft_for(cost: Dictionary) -> void:
	for k in cost:
		if k == "coins" or str(GameData.MATERIALS[k]["cat"]) != "craft":
			continue
		var guard := 0
		while GameData.mat(k) < int(cost[k]) and guard < 6:
			guard += 1
			var r := recipe_for(k)
			if r.is_empty() or not recipe_open(r):
				break
			var ins: Dictionary = r["in"]
			for sub in ins:
				if sub != "coins" and str(GameData.MATERIALS[sub]["cat"]) == "craft" and GameData.mat(sub) < int(ins[sub]):
					var r2 := recipe_for(sub)
					if can_craft(r2):
						craft(sub)
			if not craft(k):
				break
