extends Node
const Loc = preload("res://scripts/loc.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
## Dados do jogo: fases, inimigos, melhorias, progresso salvo e configurações.

signal data_changed

const KIND_COLORS := [Color("e5484d"), Color("3b8cf2"), Color("43c159"), Color("a56ef0"), Color("f2c037")]
const KIND_NAMES := ["Flecha", "Escudo", "Erva", "Pena", "Moeda"]
const COLLECT := 9

# cat: "raw" (cai de inimigos/fases), "craft" (feito na Oficina), "booster" (consumível de começo de fase)
const MATERIALS := {
	"palha": {"name": "Palha", "color": Color("d8b35a"), "cat": "raw"},
	"pelagem": {"name": "Pelagem", "color": Color("c9a27e"), "cat": "raw"},
	"penas": {"name": "Penas de Corvo", "color": Color("7d83a6"), "cat": "raw"},
	"couro": {"name": "Couro", "color": Color("9a6236"), "cat": "raw"},
	"bolota": {"name": "Bolota Dourada", "color": Color("f2c037"), "cat": "raw"},
	"presa": {"name": "Presa de Lobo", "color": Color("ece4cc"), "cat": "raw"},
	"la": {"name": "Lã", "color": Color("f4f1e6"), "cat": "raw"},
	"corda": {"name": "Corda Trançada", "color": Color("c8a064"), "cat": "craft"},
	"corda_ref": {"name": "Corda Reforçada", "color": Color("a8794a"), "cat": "craft"},
	"couro_cur": {"name": "Couro Curtido", "color": Color("7a4526"), "cat": "craft"},
	"manta": {"name": "Manta de Lã", "color": Color("b7c8e0"), "cat": "craft"},
	"corda_arq": {"name": "Corda de Arqueiro", "color": Color("6fd0a8"), "cat": "craft"},
	"b_perf": {"name": "Flecha Perfurante", "color": Color("ff8a6a"), "cat": "booster", "desc": "Começa com 1 Perfurante no tabuleiro."},
	"b_cha": {"name": "Chá de Bolota", "color": Color("8fe08a"), "cat": "booster", "desc": "Cura 30% da saúde ao começar a fase."},
	"b_capa": {"name": "Capa de Lã", "color": Color("8fc0ff"), "cat": "booster", "desc": "Começa a fase com 30 de escudo."},
	"b_isca": {"name": "Isca de Fumaça", "color": Color("b9b2c8"), "cat": "booster", "desc": "O 1º inimigo ataca 2 turnos mais tarde."},
}
const MATERIAL_ORDER := ["palha", "pelagem", "penas", "couro", "bolota", "presa", "la"]
const CRAFT_ORDER := ["corda", "corda_ref", "couro_cur", "manta", "corda_arq"]
const BOOSTER_ORDER := ["b_perf", "b_cha", "b_capa", "b_isca"]

# drop_n = quantidade GARANTIDA do material ao derrotar (farm justo, sem sorteio). Cada bicho solta
# só UM tipo de item, sempre o mesmo; a região e as estrelas aumentam a quantidade (ver stage_loot).
# ability: "" (nenhuma), "esquiva", "rouba", "investida", "uivo", "fases" — ver scripts/battle_hooks.gd.
const ENEMIES := {
	"alvo": {"name": "Alvo de Palha", "hp": 90, "atk": 0, "every": 0, "drop": "palha", "drop_n": 1, "look": "alvo", "ability": ""},
	"alvo_movel": {"name": "Alvo de Balanço", "hp": 125, "atk": 0, "every": 0, "drop": "palha", "drop_n": 2, "look": "alvo2", "ability": ""},
	"coelho": {"name": "Coelho Arisco", "hp": 144, "atk": 11, "every": 3, "drop": "pelagem", "drop_n": 2, "look": "coelho", "ability": ""},
	"raposa": {"name": "Raposa Ladina", "hp": 180, "atk": 14, "every": 3, "drop": "pelagem", "drop_n": 3, "look": "raposa", "ability": "esquiva"},
	"corvo": {"name": "Corvo Ladrão", "hp": 150, "atk": 10, "every": 2, "drop": "penas", "drop_n": 2, "look": "corvo", "ability": "rouba"},
	"javali": {"name": "Javali", "hp": 262, "atk": 16, "every": 4, "drop": "couro", "drop_n": 2, "look": "javali", "ability": "investida"},
	"javali_furioso": {"name": "Javali Furioso", "hp": 520, "atk": 19, "every": 3, "drop": "couro", "drop_n": 6, "look": "javali_rei", "boss": true, "ability": "investida"},
	"lobo_jovem": {"name": "Lobo Jovem", "hp": 231, "atk": 15, "every": 3, "drop": "presa", "drop_n": 1, "look": "lobo", "ability": "uivo"},
	"lobo_alfa": {"name": "Lobo Alfa", "hp": 870, "atk": 24, "every": 3, "drop": "presa", "drop_n": 6, "look": "lobo_alfa", "boss": true, "ability": "fases"},
}

# Textos curtos das habilidades (painel da fase e vila).
const ABILITY_INFO := {
	"esquiva": {"name": "Esquiva", "desc": "Depois de atacar, desvia: o próximo turno de flechas causa 40% menos."},
	"rouba": {"name": "Ladrão", "desc": "Cada bicada rouba algumas moedas recolhidas na fase."},
	"investida": {"name": "Investida", "desc": "Um ataque sim, outro não, avança com dano dobrado (avisa antes)."},
	"uivo": {"name": "Uivo", "desc": "Cada ataque vem com um uivo: +15% de ataque (até 3 vezes)."},
	"fases": {"name": "Olho-de-Brasa", "desc": "Com menos da metade da saúde, se enfurece: ataca mais rápido e mais forte."},
}

# Curva "serrote": por bloco de 10 fases, 7 fáceis, 2 médias e 1 difícil (a única com jogadas máximas).
const MEDIUM_STAGES := [6, 9, 15, 18, 25, 28]
const MEDIUM_HP := 1.18

# [inimigos, tamanho do tabuleiro, nº de tipos, gelo, bolotas, jogadas máximas (0 = sem limite), nome]
const STAGE_TABLE := [
	[["alvo"], 6, 4, 0, 0, 0, "Campo de Treino"],
	[["alvo", "alvo"], 6, 4, 0, 0, 0, "Corda Tensa"],
	[["alvo_movel"], 6, 4, 0, 0, 0, "Mão Calma"],
	[["coelho"], 7, 5, 0, 0, 0, "Horta do Tomé"],
	[["coelho", "coelho"], 7, 5, 0, 0, 0, "Toca Debaixo da Cerca"],
	[["raposa"], 7, 5, 3, 0, 0, "Geada no Galinheiro"],
	[["coelho", "raposa"], 8, 5, 0, 0, 0, "Cerca Quebrada"],
	[["corvo"], 8, 5, 5, 0, 0, "Espantalho Depenado"],
	[["raposa", "corvo"], 8, 5, 0, 2, 0, "Carvalho Velho"],
	[["javali_furioso"], 8, 5, 4, 0, 24, "Rasga-Raiz"],
	[["corvo", "coelho"], 8, 5, 0, 3, 0, "Entrada do Bosque"],
	[["javali"], 8, 5, 5, 0, 0, "Trilha da Lama"],
	[["raposa", "raposa"], 8, 5, 6, 0, 0, "Riacho Gelado"],
	[["coelho", "javali"], 8, 5, 0, 3, 0, "Clareira Silenciosa"],
	[["corvo", "raposa", "coelho"], 8, 5, 0, 0, 0, "Fuga em Bando"],
	[["lobo_jovem"], 8, 5, 6, 0, 0, "Pegadas na Geada"],
	[["javali", "corvo"], 8, 5, 0, 4, 0, "Pomar Abandonado"],
	[["lobo_jovem", "raposa"], 8, 5, 7, 0, 0, "Toca de Pedra"],
	[["javali", "javali"], 8, 5, 0, 4, 0, "Chiqueiro Selvagem"],
	[["lobo_jovem", "lobo_jovem", "lobo_jovem"], 8, 5, 0, 0, 29, "A Matilha"],
	[["corvo", "lobo_jovem"], 8, 5, 6, 0, 0, "Pé da Colina"],
	[["javali", "raposa", "corvo"], 8, 5, 0, 4, 0, "Moinho de Marta"],
	[["lobo_jovem", "lobo_jovem"], 8, 5, 8, 0, 0, "Vento da Serra"],
	[["javali", "lobo_jovem"], 8, 5, 0, 5, 0, "Ponte de Tronco"],
	[["raposa", "corvo", "javali"], 8, 5, 9, 0, 0, "Neblina Fria"],
	[["lobo_jovem", "javali"], 8, 5, 0, 5, 0, "Ruínas da Torre"],
	[["corvo", "corvo", "lobo_jovem"], 8, 5, 8, 0, 0, "Árvore dos Corvos"],
	[["javali", "javali", "lobo_jovem"], 8, 5, 0, 5, 0, "Cerco ao Rebanho"],
	[["lobo_jovem", "lobo_jovem", "lobo_jovem"], 8, 5, 10, 0, 0, "Lua Cheia"],
	[["lobo_alfa"], 8, 5, 6, 0, 36, "O Lobo Alfa"],
]

# tiers: material pedido a cada faixa de 3 níveis. Os itens feitos na Oficina (cat "craft")
# reaproveitam materiais antigos: palha → corda → corda reforçada → corda de arqueiro.
const UPGRADES := [
	{"id": "arco", "name": "Arco de Teixo", "desc": "Cada Flecha causa +15% de dano.", "icon": 0, "max": 12, "base": 30, "tiers": ["palha", "corda", "corda_ref", "corda_arq"]},
	{"id": "escudo", "name": "Escudo de Couro", "desc": "Cada Escudo bloqueia +20%.", "icon": 1, "max": 10, "base": 28, "tiers": ["palha", "pelagem", "couro_cur", "presa"]},
	{"id": "ervas", "name": "Bolsa de Ervas", "desc": "Cada Erva cura +20%.", "icon": 2, "max": 10, "base": 26, "tiers": ["palha", "pelagem", "bolota", "manta"]},
	{"id": "vigor", "name": "Gibão de Vigia", "desc": "+12 de saúde máxima.", "icon": 5, "max": 12, "base": 45, "tiers": ["pelagem", "couro", "manta", "presa"]},
	{"id": "aljava", "name": "Aljava Encantada", "desc": "Disparo Certeiro: carga +6% e dano +12%.", "icon": 3, "max": 10, "base": 40, "tiers": ["palha", "penas", "couro_cur", "corda_arq"]},
	{"id": "pontas", "name": "Pontas Afiadas", "desc": "Peças de especiais e combos valem +12%.", "icon": 6, "max": 10, "base": 50, "tiers": ["pelagem", "bolota", "penas", "presa"]},
]

# Falantes reconhecidos pelo dialog.gd: "Arch", "Mestre Oren", "Tomé, o pastor", "Vó Ilda",
# "Lobo Alfa", "Filhote" e "Narrador" (itálico, centralizado). Bíblia: shared/biblia_mundo.md.
# Regra: poucas falas por marco, 1-2 frases cada; no máximo uma dica de jogo e uma pista do mistério.
const STORY := {
	"m1": [
		["Narrador", "Pedravale, fim de outono. Aos pés da Serra Branca, a vila dorme tranquila... por enquanto."],
		["Mestre Oren", "Corda tensa, mão calma, Arch. Comece pelos alvos de palha."],
		["Arch", "Meu pai era Vigia. Um dia eu também vou ganhar a minha pena cinzenta!"],
		["Mestre Oren", "Pena se ganha, não se pede. Junte três flechas em linha. Com quatro ou cinco, o disparo fica mais forte."],
	],
	"m4": [
		["Tomé, o pastor", "Arch! Os coelhos estão comendo a horta inteira... e MORDERAM a Dona Lã!"],
		["Arch", "Coelho mordendo ovelha? Isso não é normal."],
		["Mestre Oren", "Bicho com fome revida. Junte Escudos para bloquear e Ervas para curar."],
	],
	"m10": [
		["Tomé, o pastor", "É o Rasga-Raiz! O javali mais velho do bosque está revirando a plantação!"],
		["Mestre Oren", "Ele nunca sai da mata. Alguma coisa o espantou de lá."],
		["Arch", "Seja o que for, ele não passa da cerca. Deixa comigo!"],
		["Mestre Oren", "Contra ele você terá poucas jogadas. Respire. Cada flecha conta."],
	],
	"m16": [
		["Narrador", "No Bosque das Bétulas, os pássaros pararam de cantar."],
		["Arch", "Mestre, pegada de lobo! E tem gelo dentro dela... em pleno outono."],
		["Vó Ilda", "Minha avó dizia: quando a geada pisa antes da neve, o Dente-Frio acordou."],
		["Mestre Oren", "Histórias de velha. Não encoste no gelo, Arch. Siga em frente."],
	],
	"m20": [
		["Narrador", "Naquela noite, os uivos desceram da colina até a porta do curral."],
		["Tomé, o pastor", "Três lobos rondando o rebanho! A Bolinha nem come mais, de tanto medo!"],
		["Arch", "Então vou acabar com essa matilha de uma vez!"],
		["Mestre Oren", "Não. Um Vigia guarda, não caça. Espante-os, e guarde a raiva para a mira."],
	],
	"m26": [
		["Narrador", "No alto da colina, as pedras da velha Torre dos Vigias dormem cobertas de musgo."],
		["Arch", "Tem uma pena cinzenta presa nas pedras... quebrada."],
		["Mestre Oren", "É minha. Seis Vigias subiram a Serra no Inverno Sem Fim. Só eu desci."],
		["Arch", "Meu pai estava entre eles, não estava?"],
		["Mestre Oren", "...Hoje não, Arch. Primeiro, o rebanho."],
	],
	"m30": [
		["Tomé, o pastor", "O Lobo Alfa encurralou a Dona Lã no alto da colina! Ela é velhinha, Arch!"],
		["Lobo Alfa", "(rosnado grave, que faz o chão tremer)"],
		["Mestre Oren", "Olhe o flanco dele. Gelo. Ele não desceu por maldade."],
		["Arch", "Corda tensa, mão calma. Não vou matá-lo... vou fazer ele ir embora."],
	],
	"end": [
		["Narrador", "O Lobo Alfa recua, mancando do flanco gelado, e some rumo à Serra Branca."],
		["Tomé, o pastor", "A Dona Lã está inteirinha! Arch, você vai ganhar queijo pelo resto da vida!"],
		["Filhote", "(ganido baixinho, atrás de uma pedra)"],
		["Arch", "Ei, pequeno... ficou pra trás? Ninguém vai te machucar."],
		["Arch", "Tem geada no pelo dele também. Mestre... o Alfa não estava caçando. Estava fugindo."],
		["Mestre Oren", "Então começou de novo."],
		["Mestre Oren", "Você afastou sem matar. Amarre esta pena na sua corda, Vigia. E traga o pequeno."],
		["Narrador", "Fim do Ato 1. Lá no Dente-Frio, algo antigo acordou... A jornada continua na próxima atualização."],
	],
}

# Bandeira de cada região do Ato 1 (índice = GameData.region_of(n)).
const REGION_INTRO := [
	{"title": "Pedravale", "text": "Vila de pedra e pastores aos pés da Serra Branca. Os bichos do campo andam famintos demais."},
	{"title": "Bosque das Bétulas", "text": "Troncos brancos, riachos frios e um silêncio estranho. Algo fez os bichos fugirem da mata."},
	{"title": "Colina dos Uivos", "text": "Vento da Serra, ruínas dos Vigias e uivos toda noite. O Lobo Alfa espera no alto."},
]

const RESOLUTIONS := [Vector2i(450, 800), Vector2i(540, 960), Vector2i(540, 1170), Vector2i(720, 1280), Vector2i(1080, 1920)]
const FX_MULT := [0.35, 0.7, 1.0, 1.5]
const FX_NAMES := ["Baixa", "Média", "Alta", "Ultra"]

var stages: Array = []
var save_path := "user://pena_corda_save.json"
var settings_path := "user://pena_corda_config.cfg"
var autotest := false
var args := {}
var base_time_scale := 1.0

# progresso
var unlocked := 1
var stars := {}
var coins := 0
var mats := {}
var upgrades := {}
var hp := 100.0
var seen_story := {}
var best_combo := 0
var act_done := false
# meta-jogo da vila (save v2; tudo com padrão para saves antigos)
var stars_spent := 0          # estrelas de fase gastas em construções (não compráveis)
var buildings := {}           # id -> nível
var counters := {}            # contadores vitalícios (missões)
var quests: Array = []        # missões ativas: [{"q": índice, "base": contador inicial}]
var quest_next := 0           # próxima missão da lista fixa
var chests_opened := 0        # baús de progresso já abertos (ordem fixa)
var streak := 0               # vitórias seguidas
var wool := 0                 # lã pronta no Curral, esperando a colheita
var lives := 5                # vidas: cada partida gasta 1, mesmo na vitória
var lives_t := 0              # hora (unix) em que a próxima vida começou a recarregar
var life_ads := 0             # anúncios já vistos para a próxima vida (0 ou 1)
var next_booster := ""        # consumível escolhido para a próxima fase

var settings := {
	"resolution": 1, "window_mode": 0, "vsync": true, "fx_quality": 2, "shake": true,
	"sfx_volume": 0.8, "music_volume": 0.45, "fps_cap": 0, "msaa": 0, "hint": true, "flashes": true, "touch_qte": 0,
	# idioma ("" = o do aparelho), faixa de idade ("", "13", "17", "18"), anúncios personalizados e termos vistos
	"lang": "", "age": "", "ads_personal": false, "terms_seen": false,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv = a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	autotest = args.has("autotest") or args.has("shots")
	if args.has("qa"):
		# teste de fluxo (scripts/qa.gd): arquivos próprios, nunca o save do jogador
		save_path = "user://qa_save.json"
		settings_path = "user://qa_config.cfg"
	if autotest:
		save_path = "user://autotest_save.json"
		settings_path = "user://autotest_config.cfg"
		base_time_scale = float(args.get("speed", "1"))
		Engine.time_scale = base_time_scale
	_build_stages()
	load_settings()
	if autotest or args.has("qa"):
		settings.lang = str(args.get("lang", "pt"))
	Loc.apply()
	UiKit.reload_fonts()
	if autotest:
		reset_progress(false)
		if args.has("fx"):
			settings.fx_quality = int(args.fx)
	else:
		load_game()
	call_deferred("apply_settings")


func _build_stages() -> void:
	stages.clear()
	for i in STAGE_TABLE.size():
		var r = STAGE_TABLE[i]
		var kinds = [0, 2, 3, 4] if int(r[2]) == 4 else [0, 1, 2, 3, 4]
		stages.append({
			"n": i + 1, "enemies": r[0], "size": r[1], "kinds": kinds, "ice": r[3],
			"collect": r[4], "moves": r[5], "hard": int(r[5]) > 0, "title": r[6],
			"medium": MEDIUM_STAGES.has(i + 1),
		})


func stage(n: int) -> Dictionary:
	return stages[clampi(n, 1, stages.size()) - 1]


func region_of(n: int) -> int:
	if n <= 9:
		return 0
	if n <= 19:
		return 1
	return 2


func enemy_stats(id: String, n: int) -> Dictionary:
	var e: Dictionary = ENEMIES[id].duplicate(true)
	e["id"] = id
	var hp_mult := MEDIUM_HP if MEDIUM_STAGES.has(n) else 1.0
	e["hp"] = roundf(float(e.hp) * (1.0 + 0.03 * (n - 1)) * hp_mult)
	e["atk"] = roundf(float(e.atk) * (1.0 + 0.02 * (n - 1)))
	e["hp_cur"] = e.hp
	# estado da habilidade (por inimigo, zera a cada novo inimigo)
	e["ab_n"] = 0
	e["dodge"] = 0
	e["fury"] = 0
	e["phase2"] = false
	return e


func drop_amount(e: Dictionary, n := 1) -> int:
	# na Colina (região 3) os bichos comuns soltam 1 a mais: fases avançadas rendem mais
	var plus := 1 if region_of(n) >= 2 and not bool(e.get("boss", false)) and int(e.get("every", 0)) > 0 else 0
	return int(e.get("drop_n", 1)) + plus


## Itens a mais pelas estrelas: 1 = nada, 2 = metade do bônus, 3 = bônus cheio (+50%, no mínimo 1).
func star_bonus(base: int, s: int) -> int:
	var full := maxi(1, int(ceil(base * 0.5)))
	return full if s >= 3 else (full / 2 if s == 2 else 0)


## O que a fase rende com "s" estrelas: {material: quantidade}. Sem sorteio.
func stage_loot(n: int, s: int) -> Dictionary:
	var st := stage(n)
	var out := {}
	for id in st.enemies:
		var e: Dictionary = ENEMIES[id]
		out[e["drop"]] = int(out.get(e["drop"], 0)) + drop_amount(e, n)
	out["palha"] = int(out.get("palha", 0)) + 1
	for k in out:
		out[k] = int(out[k]) + star_bonus(int(out[k]), s)
	if int(st.collect) > 0:
		out["bolota"] = int(st.collect) if s >= 3 else int(st.collect) / 2
	return out


## Faixa mínima e máxima da fase: {material: [mín, máx]} (1 estrela → 3 estrelas).
func stage_range(n: int) -> Dictionary:
	var a := stage_loot(n, 1)
	var b := stage_loot(n, 3)
	var out := {}
	for k in MATERIAL_ORDER:
		if b.has(k):
			out[k] = [int(a.get(k, 0)) if k != "bolota" else 0, int(b[k])]
	return out


## Fases que dão o material, da que rende mais para a que rende menos.
func sources(mat_id: String) -> Array:
	var out := []
	for n in range(1, stages.size() + 1):
		var r := stage_range(n)
		if r.has(mat_id):
			out.append({"n": n, "min": int(r[mat_id][0]), "max": int(r[mat_id][1])})
	out.sort_custom(func(x, y): return x["max"] > y["max"] if x["max"] != y["max"] else x["n"] < y["n"])
	return out


# ---------- vidas (tentativas) ----------
# Cada partida gasta 1 vida, mesmo na vitória; a colheita rápida também gasta 1.
# Uma volta a cada 20 minutos, até 5. Dois anúncios premiados devolvem 1.

const LIVES_MAX := 5
const LIFE_SECS := 1200
const ADS_PER_LIFE := 2

func _now() -> int:
	return int(Time.get_unix_time_from_system())


func lives_now() -> int:
	var now := _now()
	if lives >= LIVES_MAX or lives_t <= 0 or lives_t > now:
		lives_t = now
	else:
		var gain := (now - lives_t) / LIFE_SECS
		if gain > 0:
			lives = mini(LIVES_MAX, lives + gain)
			lives_t += gain * LIFE_SECS
	return lives


## Segundos até a próxima vida (0 = cheio).
func life_left() -> int:
	if lives_now() >= LIVES_MAX:
		return 0
	return maxi(0, LIFE_SECS - (_now() - lives_t))


func life_clock() -> String:
	var s := life_left()
	return "%d:%02d" % [s / 60, s % 60]


func use_life() -> bool:
	if autotest or args.has("qa") and not args.has("vidas"):
		return true
	if lives_now() <= 0:
		return false
	lives -= 1
	save_game()
	data_changed.emit()
	return true


## Conta um anúncio premiado assistido; a cada dois, +1 vida. Devolve true quando a vida chega.
func life_ad_watched() -> bool:
	life_ads += 1
	var got := life_ads >= ADS_PER_LIFE
	if got:
		life_ads = 0
		lives_now()
		lives = mini(LIVES_MAX, lives + 1)
	save_game()
	data_changed.emit()
	return got


# ---------- melhorias e atributos ----------

func upg(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_def(id: String) -> Dictionary:
	for u in UPGRADES:
		if u.id == id:
			return u
	return {}


func upgrade_cost(u: Dictionary) -> Dictionary:
	var lvl := upg(u.id)
	var c := {"coins": int(round(float(u.base) * pow(1.42, lvl)))}
	var tiers: Array = u.tiers
	var t := mini(floori(lvl / 3.0), tiers.size() - 1)
	c[tiers[t]] = _tier_amount(tiers[t], 1 + floori(lvl / 2.0))
	if t > 0:
		c[tiers[t - 1]] = int(c.get(tiers[t - 1], 0)) + _tier_amount(tiers[t - 1], 1 + floori(lvl / 3.0))
	return c


## Itens feitos na Oficina valem por vários materiais brutos: pede metade.
func _tier_amount(mat: String, n: int) -> int:
	if str(MATERIALS[mat]["cat"]) == "craft":
		return maxi(1, int(ceil(n / 2.0)))
	return n


func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if k == "coins":
			if coins < int(cost[k]):
				return false
		elif int(mats.get(k, 0)) < int(cost[k]):
			return false
	return true


func buy_upgrade(id: String) -> bool:
	var u := upgrade_def(id)
	if u.is_empty() or upg(id) >= int(u.max):
		return false
	var cost := upgrade_cost(u)
	if not can_afford(cost):
		return false
	for k in cost:
		if k == "coins":
			coins -= int(cost[k])
		else:
			mats[k] = int(mats.get(k, 0)) - int(cost[k])
	var old_max := max_hp()
	upgrades[id] = upg(id) + 1
	if id == "vigor":
		hp += max_hp() - old_max
	save_game()
	data_changed.emit()
	return true


func rest_cost() -> int:
	var c := 20 + 2 * unlocked
	return c * 2 / 3 if bld("estalagem") >= 2 else c


func rest_ratio() -> float:
	return 0.55 if bld("estalagem") >= 1 else 0.4


func rest() -> bool:
	if coins < rest_cost() or hp >= max_hp() - 0.5:
		return false
	coins -= rest_cost()
	hp = minf(max_hp(), hp + max_hp() * rest_ratio())
	save_game()
	data_changed.emit()
	return true


func bld(id: String) -> int:
	return int(buildings.get(id, 0))

func build_stars() -> int:
	return maxi(0, total_stars() - stars_spent)

func max_hp() -> float:
	return 100.0 + 12.0 * upg("vigor") + (10.0 if bld("curral") >= 2 else 0.0)

func arrow_dmg() -> float:
	return 3.0 * (1.0 + 0.15 * upg("arco")) * (1.08 if bld("campo") >= 3 else 1.0)

func shield_val() -> float:
	return 0.8 * (1.0 + 0.2 * upg("escudo"))

func herb_val() -> float:
	return 0.6 * (1.0 + 0.2 * upg("ervas")) * (1.15 if bld("horta") >= 2 else 1.0)

func feather_charge() -> float:
	return 0.05 * (1.0 + 0.06 * upg("aljava"))

func skill_dmg() -> float:
	return 40.0 * (1.0 + 0.12 * upg("aljava")) * (1.0 + 0.06 * upg("arco")) * (1.1 if bld("oficina") >= 3 else 1.0)

func start_meter() -> float:
	return 0.3 if bld("torre") >= 1 else 0.0

func special_mult() -> float:
	return 1.0 + 0.12 * upg("pontas")

func fx_mult() -> float:
	return FX_MULT[clampi(int(settings.fx_quality), 0, 3)]


# ---------- progresso ----------

func add_mat(id: String, n: int) -> void:
	mats[id] = int(mats.get(id, 0)) + n


func mat(id: String) -> int:
	return int(mats.get(id, 0))


func count(key: String, n := 1) -> void:
	counters[key] = int(counters.get(key, 0)) + n


func stage_stars(n: int) -> int:
	return int(stars.get(str(n), 0))


func total_stars() -> int:
	var s := 0
	for k in stars:
		s += int(stars[k])
	return s


func reset_progress(save := true) -> void:
	unlocked = 1
	stars = {}
	coins = 0
	mats = {}
	upgrades = {}
	hp = max_hp()
	seen_story = {}
	best_combo = 0
	act_done = false
	stars_spent = 0
	buildings = {}
	counters = {}
	quests = []
	quest_next = 0
	chests_opened = 0
	streak = 0
	next_booster = ""
	wool = 0
	lives = LIVES_MAX
	lives_t = 0
	life_ads = 0
	if save:
		save_game()
	data_changed.emit()


func save_game() -> void:
	var d := {
		"v": 2, "unlocked": unlocked, "stars": stars, "coins": coins, "mats": mats,
		"upgrades": upgrades, "hp": hp, "seen_story": seen_story, "best_combo": best_combo, "act_done": act_done,
		"stars_spent": stars_spent, "buildings": buildings, "counters": counters, "quests": quests,
		"quest_next": quest_next, "chests_opened": chests_opened, "streak": streak, "next_booster": next_booster,
		"wool": wool, "lives": lives, "lives_t": lives_t, "life_ads": life_ads,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		reset_progress(false)
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	var d = null
	if f:
		var js := JSON.new()
		if js.parse(f.get_as_text()) == OK:
			d = js.data
	if typeof(d) != TYPE_DICTIONARY:
		push_warning("Save ilegível; começando um jogo novo.")
		reset_progress(false)
		return
	# cada campo é conferido pelo tipo: save antigo (v1) ou editado/corrompido não pode travar o jogo
	unlocked = clampi(_num(d, "unlocked", 1), 1, STAGE_TABLE.size())
	stars = _dict(d, "stars")
	coins = maxi(0, _num(d, "coins", 0))
	mats = _dict(d, "mats")
	upgrades = _dict(d, "upgrades")
	seen_story = _dict(d, "seen_story")
	best_combo = _num(d, "best_combo", 0)
	act_done = bool(d.get("act_done", false)) if typeof(d.get("act_done")) == TYPE_BOOL else false
	stars_spent = maxi(0, _num(d, "stars_spent", 0))
	buildings = _dict(d, "buildings")
	counters = _dict(d, "counters")
	quests = []
	var qs = d.get("quests", [])
	if typeof(qs) == TYPE_ARRAY:
		for q in qs:
			if typeof(q) == TYPE_DICTIONARY and _is_num(q.get("q")) and _is_num(q.get("base")):
				quests.append({"q": maxi(0, int(q["q"])), "base": int(q["base"])})
	quest_next = maxi(0, _num(d, "quest_next", 0))
	chests_opened = maxi(0, _num(d, "chests_opened", 0))
	streak = maxi(0, _num(d, "streak", 0))
	wool = clampi(_num(d, "wool", 0), 0, 99)
	# saves da 0.8 guardavam "folego" (só da colheita): vira vida
	lives = clampi(_num(d, "lives", _num(d, "folego", LIVES_MAX)), 0, LIVES_MAX)
	lives_t = maxi(0, _num(d, "lives_t", _num(d, "folego_t", 0)))
	life_ads = clampi(_num(d, "life_ads", 0), 0, ADS_PER_LIFE - 1)
	next_booster = str(d.get("next_booster", ""))
	if not MATERIALS.has(next_booster):
		next_booster = ""
	hp = clampf(float(d["hp"]) if _is_num(d.get("hp")) else max_hp(), 1.0, max_hp())


func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


func _num(d: Dictionary, key: String, def: int) -> int:
	var v = d.get(key, def)
	return int(v) if _is_num(v) else def


## Dicionário salvo com valores numéricos (estrelas, materiais, níveis...); descarta o resto.
func _dict(d: Dictionary, key: String) -> Dictionary:
	var out := {}
	var v = d.get(key, {})
	if typeof(v) != TYPE_DICTIONARY:
		return out
	for k in v:
		if _is_num(v[k]) or typeof(v[k]) == TYPE_BOOL:
			out[str(k)] = v[k]
	return out


# ---------- configurações ----------

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(settings_path) == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("video_audio", k, settings[k])


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("video_audio", k, settings[k])
	cf.save(settings_path)


func apply_settings() -> void:
	var real_window := DisplayServer.get_name() != "headless" and not args.has("shots")
	if OS.has_feature("mobile"):
		# no celular é sempre tela cheia (esconde as barras do sistema)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif real_window:
		match int(settings.window_mode):
			0:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				_apply_window_size()
			1:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(settings.fps_cap)
	var sfx = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.apply_volumes()


func _apply_window_size() -> void:
	var res: Vector2i = RESOLUTIONS[clampi(int(settings.resolution), 0, RESOLUTIONS.size() - 1)]
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var size := Vector2i(mini(res.x, usable.size.x), mini(res.y, usable.size.y))
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(usable.position + (usable.size - size) / 2)
