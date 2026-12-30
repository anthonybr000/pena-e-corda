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
	# 0.14: pedidos dos lugares do Ato 2 e das novidades
	{"key": "quad", "goal": 5, "text": "Forme %d quadrados 2x2", "rew": {"coins": 60, "b_cha": 1}},
	{"key": "k_gaivota", "goal": 3, "text": "Espante %d Gaivotas Gulosas", "rew": {"penas": 4, "coins": 40}},
	{"key": "k_lebre", "goal": 3, "text": "Espante %d Lebres-do-Campo", "rew": {"pelagem": 4, "coins": 60}},
	{"key": "pedra", "goal": 8, "text": "Quebre %d pedras", "rew": {"ferro": 4, "coins": 60}},
	{"key": "k_morcego", "goal": 3, "text": "Espante %d Morcegos", "rew": {"couro": 4, "coins": 80}},
	{"key": "mordida", "goal": 5, "text": "Mande o lobo morder %d vezes", "rew": {"presa": 3, "coins": 80}},
	{"key": "k_salamandra", "goal": 2, "text": "Espante %d Salamandras", "rew": {"brasa": 2, "coins": 100}},
	{"key": "reacao", "goal": 4, "text": "Solte as cargas de um elemento %d vezes", "rew": {"coins": 160}},
	{"key": "k_lobo_geada", "goal": 4, "text": "Espante %d Lobos de Geada", "rew": {"presa": 4, "coins": 120}},
	{"key": "k_moreia", "goal": 2, "text": "Espante %d Moreias", "rew": {"concha": 5, "coins": 120}},
	{"key": "k_cabra", "goal": 3, "text": "Espante %d Cabras-Montesas", "rew": {"chifre": 3, "coins": 140}},
	{"key": "k_leopardo", "goal": 2, "text": "Espante %d Leopardos-das-Neves", "rew": {"pelagem": 6, "coins": 160}},
	# 0.15
	{"key": "k_goblin_guerreiro", "goal": 3, "text": "Vença %d Goblins de Escudo", "rew": {"ferro": 6, "coins": 180}},
	{"key": "cav_golpe", "goal": 6, "text": "Use o golpe do Cavaleiro %d vezes", "rew": {"joia": 2, "coins": 200}},
	{"key": "oracao", "goal": 2, "text": "Reze com o Cavaleiro %d vezes", "rew": {"joia": 3, "coins": 200}},
	{"key": "k_batedor_mina", "goal": 4, "text": "Vença %d Ladrões da Mina", "rew": {"joia": 3, "coins": 200}},
	{"key": "esporo", "goal": 20, "text": "Limpe %d esporos", "rew": {"fungo": 6, "coins": 220}},
]

const QUEST_AT := {"k_batedor": 24, "tocha": 37, "k_goblin": 39, "cipo": 42, "quad": 5, "pedra": 57, "mordida": 38, "reacao": 68, "cav_golpe": 135, "oracao": 136}
## Quantas fases antes e depois da atual o pedido pode citar.
const QUEST_PERTO := [10, 5]


## O pedido combina com o ponto da campanha? Bicho, gelo, tocha, cipó, pedra e bolota têm de existir por perto.
static func quest_ok(key: String) -> bool:
	if GameData.unlocked < int(QUEST_AT.get(key, 1)):
		return false
	var campo: String = {"ice": "ice", "bolota": "collect", "tocha": "tochas", "cipo": "cipos", "esporo": "esporos", "pedra": "pedras"}.get(key, "")
	if not key.begins_with("k_") and campo == "":
		if key == "mordida":
			return GameData.pet > 0
		return key != "reacao" or GameData.tree_spent() > 0
	var bicho := key.substr(2)
	for n in range(maxi(1, GameData.unlocked - QUEST_PERTO[0]), mini(GameData.stages.size(), GameData.unlocked + QUEST_PERTO[1]) + 1):
		var st := GameData.stage(n)
		if campo == "cipos" and int(st["esporos"]) > 0:
			continue
		if campo != "" and int(st[campo]) > 0 or campo == "" and (st["enemies"] as Array).has(bicho):
			return true
	return false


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


# ======================= o que falta, Melhorar tudo e loja =======================

## O material bruto já apareceu em alguma fase aberta (a lã vem do Curral)?
static func known_raw(k: String) -> bool:
	if GameData.mat(k) > 0:
		return true
	if k == "la":
		return GameData.bld("curral") > 0
	for n in range(1, GameData.unlocked + 1):
		if GameData.stage_loot(n, 3).has(k):
			return true
	return false


## Tudo o que os próximos passos pedem, com as receitas abertas até o material bruto.
## prof = quantos níveis de cada peça entram na conta.
static func needs_raw(prof := 2) -> Dictionary:
	var bruto := {}
	var pede := {}
	var soma := func(c: Dictionary):
		for k in c:
			if k != "coins":
				pede[k] = int(pede.get(k, 0)) + int(c[k])
	for u in GameData.UPGRADES:
		for i in prof:
			var lv := GameData.upg(u.id) + i
			if lv < int(u.max):
				soma.call(GameData.upgrade_cost(u, lv))
	if Unlocks.has("obras"):
		for b in BUILDINGS:
			var nl := next_level(b)
			if not nl.is_empty() and GameData.unlocked + 3 >= int(nl["req"]):
				soma.call(nl["cost"])
	if GameData.alcor():
		var pn := GameData.pet_next()
		if not pn.is_empty():
			soma.call(pn["cost"])
	if Unlocks.has("forja"):
		for g in GameData.GEAR:
			if not GameData.gear.has(g["id"]) and GameData.unlocked >= int(g.get("req", 0)):
				soma.call(g["cost"])
	if GameData.tree_open():
		for el in GameData.TREE_ORDER:
			if GameData.tree_rank(el) < GameData.TREE_MAX:
				soma.call(GameData.tree_cost(el))
	if Unlocks.has("igreja"):
		for id in ["maca", "espadao", "torre", "armadura", "galope"]:
			if GameData.cav_lv(id) < GameData.cav_max(id):
				soma.call(GameData.cav_cost(id))
	for k in pede:
		_abre_receita(k, int(pede[k]), bruto, {})
	return bruto


static func _abre_receita(k: String, n: int, bruto: Dictionary, usado: Dictionary) -> void:
	if str(GameData.MATERIALS[k]["cat"]) != "craft":
		if str(GameData.MATERIALS[k]["cat"]) == "raw":
			bruto[k] = int(bruto.get(k, 0)) + n
		return
	var tem := mini(n, maxi(0, GameData.mat(k) - int(usado.get(k, 0))))
	usado[k] = int(usado.get(k, 0)) + tem
	n -= tem
	if n <= 0:
		return
	var ins: Dictionary = recipe_for(k)["in"]
	for i in ins:
		if i != "coins":
			_abre_receita(i, int(ins[i]) * n, bruto, usado)


## Garante n unidades de k em "m", fabricando na Oficina o que faltar. Devolve false se não der.
static func _garante(m: Dictionary, k: String, n: int, feitos: Array) -> bool:
	var giro := 0
	while int(m.get(k, 0)) < n:
		giro += 1
		var r := recipe_for(k)
		if giro > 60 or r.is_empty() or not recipe_open(r):
			return false
		for i in r["in"]:
			if not _garante(m, i, int(r["in"][i]), feitos):
				return false
			m[i] = int(m.get(i, 0)) - int(r["in"][i])
		m[k] = int(m.get(k, 0)) + 1
		feitos.append(k)
	return true


## Paga um custo fabricando os itens da Oficina que faltarem. Devolve {"ok", "mats", "coins", "feitos"}.
static func _paga_fabricando(cost: Dictionary) -> Dictionary:
	var m: Dictionary = GameData.mats.duplicate()
	m["coins"] = GameData.coins
	var feitos := []
	# primeiro reserva tudo o que é bruto, depois fabrica: um item não rouba o ingrediente do outro
	for k in cost:
		if not _garante(m, k, int(cost[k]), feitos):
			return {"ok": false}
		m[k] = int(m.get(k, 0)) - int(cost[k])
	var c := int(m["coins"])
	m.erase("coins")
	return {"ok": true, "mats": m, "coins": c, "feitos": feitos}


## Ordem de compra: a peça mais atrasada primeiro; no empate, dano e saúde antes do resto.
const ORDEM_PECAS := ["arco", "vigor", "aljava", "escudo", "pontas", "ervas"]

## Gasta o que dá, na melhor ordem, até o teto. Com so_ver, só calcula. Devolve {"pecas": {id: níveis}, "feitos": n}.
static func melhorar_tudo(teto: int, so_ver := false) -> Dictionary:
	var g0 := [GameData.mats.duplicate(), GameData.coins, GameData.upgrades.duplicate(), GameData.hp]
	var pecas := {}
	var n_feitos := 0
	var giro := 0
	while giro < 120:
		giro += 1
		var fila := []
		for id in ORDEM_PECAS:
			if GameData.upg(id) < teto:
				fila.append([GameData.upg(id) * 10 + ORDEM_PECAS.find(id), id])
		fila.sort_custom(func(a, b): return a[0] < b[0])
		var comprou := false
		for f in fila:
			var id: String = f[1]
			var r := _paga_fabricando(GameData.upgrade_cost(GameData.upgrade_def(id)))
			if not r["ok"]:
				continue
			var antes := GameData.max_hp()
			GameData.mats = r["mats"]
			GameData.coins = r["coins"]
			GameData.upgrades[id] = GameData.upg(id) + 1
			if id == "vigor":
				GameData.hp += GameData.max_hp() - antes
			pecas[id] = int(pecas.get(id, 0)) + 1
			n_feitos += (r["feitos"] as Array).size()
			comprou = true
			break
		if not comprou:
			break
	if so_ver:
		GameData.mats = g0[0]
		GameData.coins = g0[1]
		GameData.upgrades = g0[2]
		GameData.hp = g0[3]
	elif not pecas.is_empty():
		if n_feitos > 0:
			GameData.count("craft", n_feitos)
		GameData.save_game()
		GameData.data_changed.emit()
	return {"pecas": pecas, "feitos": n_feitos}


## Uma melhoria que já dá para pagar (para sugerir depois de perder). "" = nenhuma.
static func sugestao() -> String:
	var p: Dictionary = melhorar_tudo(GameData.upg_cap(), true)["pecas"]
	return str(p.keys()[0]) if not p.is_empty() else ""


# ---------------- loja de materiais ----------------

static func preco(k: String) -> Array:
	return [GameData.LOJA_COMUM, GameData.LOJA_MEDIO, GameData.LOJA_ATO2][GameData.LOJA_CLASSE.get(k, 2)]


static func loja_itens() -> Array:
	return GameData.MATERIAL_ORDER.filter(func(k): return known_raw(k))


## Quanto a loja ainda tem hoje (o estoque volta a cada dia).
static func loja_estoque(k: String) -> int:
	var hoje := Time.get_date_string_from_system()
	if GameData.shop_day != hoje:
		GameData.shop_day = hoje
		GameData.shop_out = {}
	return maxi(0, int(preco(k)[2]) - int(GameData.shop_out.get(k, 0)))


static func loja_compra(k: String, n := 1) -> bool:
	if n <= 0 or loja_estoque(k) < n or GameData.coins < int(preco(k)[1]) * n:
		return false
	GameData.coins -= int(preco(k)[1]) * n
	GameData.add_mat(k, n)
	GameData.shop_out[k] = int(GameData.shop_out.get(k, 0)) + n
	GameData.count("loja")
	GameData.save_game()
	GameData.data_changed.emit()
	return true


static func loja_vende(k: String, n := 1) -> int:
	n = mini(n, GameData.mat(k))
	if n <= 0:
		return 0
	GameData.mats[k] = GameData.mat(k) - n
	var ganho := int(preco(k)[0]) * n
	GameData.coins += ganho
	GameData.count("loja")
	GameData.save_game()
	GameData.data_changed.emit()
	return ganho


## O que sobra depois de reservar os próximos 3 níveis de cada peça e o resto da lista: {material: quantos}.
static func sobras() -> Dictionary:
	var n := needs_raw(3)
	var out := {}
	for k in loja_itens():
		var s := GameData.mat(k) - int(n.get(k, 0))
		if s > 0:
			out[k] = s
	return out


## Até 3 materiais em destaque na região da fase n: os que ela solta e mais fazem falta agora.
static func destaques(n: int) -> Array:
	var r := GameData.region_of(n)
	var ini := 1 if r == 0 else int(GameData.REGION_END[r - 1]) + 1
	var solta := {}
	for i in range(ini, int(GameData.REGION_END[r]) + 1):
		var l := GameData.stage_loot(i, 3)
		for k in l:
			if k != "palha" or r < 2:
				solta[k] = int(solta.get(k, 0)) + int(l[k])
	var pede := needs_raw(3)
	var ks := solta.keys()
	ks.sort_custom(func(a, b):
		var fa := int(pede.get(a, 0)) - GameData.mat(a)
		var fb := int(pede.get(b, 0)) - GameData.mat(b)
		if (fa > 0) != (fb > 0):
			return fa > 0
		return int(solta[a]) > int(solta[b]))
	return ks.slice(0, 3)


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
	# pedido que ficou para trás e ainda não andou dá lugar a outro
	for i in range(GameData.quests.size() - 1, -1, -1):
		var q: Dictionary = GameData.quests[i]
		var k: String = QUESTS[int(q["q"]) % QUESTS.size()]["key"]
		if not quest_ok(k) and int(GameData.counters.get(k, 0)) <= int(q["base"]):
			GameData.quests.remove_at(i)
	while GameData.quests.size() < quest_slots():
		var idx := GameData.quest_next
		GameData.quest_next += 1
		# pedidos de outros lugares ficam para a próxima volta
		var key: String = QUESTS[idx % QUESTS.size()]["key"]
		if not quest_ok(key) or GameData.quests.any(func(o): return QUESTS[int(o["q"]) % QUESTS.size()]["key"] == key):
			continue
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


## Trocar um pedido que não interessa custa moedas (cresce com a campanha).
static func quest_troca_custo() -> int:
	return 15 + 5 * (GameData.unlocked / 10)


static func quest_troca(i: int) -> bool:
	if i < 0 or i >= GameData.quests.size() or quest_info(i)["done"] or GameData.coins < quest_troca_custo():
		return false
	GameData.coins -= quest_troca_custo()
	GameData.quests.remove_at(i)
	fill_quests()
	GameData.save_game()
	GameData.data_changed.emit()
	return true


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


## Moedas e no máximo mais 2 itens. Quanto mais raro o baú, mais daquilo que está faltando para o jogador.
const CHEST_FALTA := [0, 6, 9, 16]          # unidades de um material comum; médio leva 60% e os do Ato 2, 45%

static func chest_tiered(k: int, tier: int) -> Dictionary:
	var base := chest_content(k)
	var out := {"coins": int(ceil(int(base.get("coins", 40)) * CHEST_MULT[tier]))}
	if tier == 0:
		for key in base:
			if key != "coins":
				out[key] = int(base[key])
				break
		return out
	var falta := mais_falta()
	if falta != "":
		out[falta] = maxi(2, int(round(CHEST_FALTA[tier] * [1.0, 0.6, 0.45][GameData.LOJA_CLASSE.get(falta, 2)])))
	if tier == 2:
		out[GameData.BOOSTER_ORDER[k % GameData.BOOSTER_ORDER.size()]] = 2
	elif tier == 3:
		if GameData.tree_open() and k % 2 == 0:
			# a essência do elemento mais atrasado da árvore
			var el: String = GameData.TREE_ORDER[0]
			for e in GameData.TREE_ORDER:
				if GameData.tree_rank(e) < GameData.tree_rank(el):
					el = e
			out[GameData.ESSENCIA[el]] = int(out.get(GameData.ESSENCIA[el], 0)) + 8
		else:
			out["b_perf"] = 4
	return out


## Material bruto já conhecido que mais faz falta para as próximas melhorias ("" = nenhum).
static func mais_falta() -> String:
	var n := needs_raw(3)
	var best := ""
	var pior := 0.0
	for m in GameData.MATERIAL_ORDER:
		if m in ["la", "bolota"] or not known_raw(m):
			continue
		var f: float = float(int(n.get(m, 0)) - GameData.mat(m)) * [0.5, 1.0, 1.0][GameData.LOJA_CLASSE.get(m, 2)]
		if f > pior or best == "":
			pior = maxf(f, 0.0)
			best = m
	return best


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


## Abre todos os baús acumulados. Cada um sorteia a sua raridade; devolve a soma, a maior raridade ("_tier")
## e quantos vieram de cada uma ("_conta").
static func open_all() -> Dictionary:
	var out := {}
	var conta := [0, 0, 0, 0]
	while chests_ready() > 0:
		var c := open_chest()
		if c.is_empty():
			break
		conta[int(c["_tier"])] += 1
		for k in c:
			if k != "_tier":
				out[k] = int(out.get(k, 0)) + int(c[k])
	if out.is_empty():
		return {}
	var t := 3
	while t > 0 and conta[t] == 0:
		t -= 1
	out["_tier"] = t
	out["_conta"] = conta
	return out


## Baú do Dia (7º dia do calendário): chance maior de subir de raridade.
static func open_daily_chest() -> Dictionary:
	var tier := maxi(2, roll_tier(0.12))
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
	var out := {"coins": GameData.ouro_fase(n, false)}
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
	if not pn.is_empty() and GameData.unlocked >= int(pn.get("req", 0)) and GameData.can_afford(pn["cost"]):
		return "lobo"
	if GameData.awake_free() > 0:
		return "despertar"
	if Unlocks.has("forja"):
		for g in GameData.GEAR:
			if not GameData.gear.has(g["id"]) and GameData.unlocked >= int(g.get("req", 0)) and GameData.can_afford(g["cost"]):
				return "forja"
	for u in GameData.UPGRADES:
		if GameData.upg(u.id) >= GameData.vila_teto() and GameData.upg(u.id) < GameData.upg_cap() and GameData.can_afford(GameData.upgrade_cost(u)):
			return "treino"
	return ""


## Alguma peça do Cavaleiro ou do cavalo dá para melhorar?
static func igreja_alert() -> String:
	if not Unlocks.has("igreja"):
		return ""
	for id in ["maca" if GameData.cav_arma == "maca" else "espadao", "torre", "armadura", "galope"]:
		if GameData.cav_lv(id) < GameData.cav_max(id) and GameData.can_afford(GameData.cav_cost(id)):
			return id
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


## Há novidade na guilda: equipe que chegou ou alguém à porta.
static func guilda_alert() -> bool:
	var g = load("res://scripts/guilda.gd")
	if g.todos().is_empty() or g.visita() != "":
		return true
	for m in g.LISTA:
		if not g.viagem(m).is_empty() and g.falta(m) <= 0:
			return true
	return false
