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
	"ferro": {"name": "Ferro", "color": Color("a9b6cc"), "cat": "raw"},
	"mel": {"name": "Mel de Barranco", "color": Color("ffb21a"), "cat": "raw"},
	"erva_lua": {"name": "Erva-lua", "color": Color("bcd8ff"), "cat": "raw"},
	"concha": {"name": "Concha", "color": Color("ff9fa8"), "cat": "raw"},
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
const MATERIAL_ORDER := ["palha", "pelagem", "penas", "couro", "bolota", "presa", "la", "ferro", "mel", "erva_lua", "concha"]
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
	"javali_furioso": {"name": "Javali Furioso", "hp": 480, "atk": 19, "every": 3, "drop": "couro", "drop_n": 6, "look": "javali_rei", "boss": true, "ability": "investida"},
	"lobo_jovem": {"name": "Lobo Jovem", "hp": 231, "atk": 15, "every": 3, "drop": "presa", "drop_n": 1, "look": "lobo", "ability": "uivo"},
	"lobo_alfa": {"name": "Lobo Alfa", "hp": 700, "atk": 20, "every": 3, "drop": "presa", "drop_n": 6, "look": "lobo_alfa", "boss": true, "ability": "fases"},
	# Mata Funda: o bando de Cardo
	"batedor": {"name": "Batedor", "hp": 240, "atk": 19, "every": 3, "drop": "ferro", "drop_n": 2, "look": "batedor", "ability": "rouba"},
	"mastim": {"name": "Mastim", "hp": 225, "atk": 15, "every": 2, "drop": "presa", "drop_n": 2, "look": "mastim", "ability": "uivo"},
	"armadilheiro": {"name": "Armadilheiro", "hp": 285, "atk": 18, "every": 3, "drop": "couro", "drop_n": 3, "look": "armadilheiro", "ability": "rede"},
	"urso": {"name": "Urso do Mel", "hp": 580, "atk": 21, "every": 4, "drop": "mel", "drop_n": 3, "look": "urso", "ability": "investida"},
	"nico": {"name": "Nico", "hp": 470, "atk": 14, "every": 2, "drop": "pelagem", "drop_n": 4, "look": "nico", "ability": "esquiva"},
	"arqueiro": {"name": "Arqueiro do Bando", "hp": 265, "atk": 22, "every": 3, "drop": "penas", "drop_n": 3, "look": "arqueiro", "ability": "perfura"},
	"brutamontes": {"name": "Brutamontes", "hp": 470, "atk": 28, "every": 4, "drop": "ferro", "drop_n": 4, "look": "brutamontes", "ability": "guarda"},
	"cardo": {"name": "Cardo", "hp": 960, "atk": 22, "every": 3, "drop": "ferro", "drop_n": 8, "look": "cardo", "boss": true, "ability": "furia"},
	# Alcor e a saída do condado
	"guarda": {"name": "Guarda de Alcor", "hp": 290, "atk": 21, "every": 3, "drop": "ferro", "drop_n": 3, "look": "guarda", "ability": "guarda"},
	"iris": {"name": "Capitã Íris", "hp": 470, "atk": 25, "every": 3, "drop": "ferro", "drop_n": 4, "look": "iris", "ability": "esquiva"},
	"goblin": {"name": "Goblin", "hp": 280, "atk": 21, "every": 3, "drop": "couro", "drop_n": 3, "look": "goblin", "ability": "rouba"},
	"goblin_rei": {"name": "Grumo", "hp": 1140, "atk": 25, "every": 3, "drop": "ferro", "drop_n": 9, "look": "goblin_rei", "boss": true, "ability": "furia"},
	# Brejo e litoral
	"sapo": {"name": "Sapo-Boi", "hp": 335, "atk": 24, "every": 3, "drop": "couro", "drop_n": 3, "look": "sapo", "ability": "lingua"},
	"gaivota": {"name": "Gaivota Gulosa", "hp": 285, "atk": 19, "every": 2, "drop": "penas", "drop_n": 4, "look": "gaivota", "ability": "rouba"},
	"caranguejo": {"name": "Caranguejo", "hp": 350, "atk": 25, "every": 3, "drop": "concha", "drop_n": 3, "look": "caranguejo", "ability": "guarda"},
	"pirata": {"name": "Pirata", "hp": 375, "atk": 28, "every": 3, "drop": "concha", "drop_n": 4, "look": "pirata", "ability": "perfura"},
	"sombra": {"name": "A Sombra", "hp": 730, "atk": 12, "every": 3, "drop": "concha", "drop_n": 6, "look": "sombra", "boss": true, "ability": ""},
}

# Textos curtos das habilidades (painel da fase e vila).
const ABILITY_INFO := {
	"esquiva": {"name": "Esquiva", "desc": "Depois de atacar, desvia: o próximo turno de flechas causa 40% menos."},
	"rouba": {"name": "Ladrão", "desc": "Cada ataque rouba algumas moedas recolhidas na fase."},
	"investida": {"name": "Investida", "desc": "Um ataque sim, outro não, avança com dano dobrado (avisa antes)."},
	"uivo": {"name": "Uivo", "desc": "Cada ataque vem com um uivo: +15% de ataque (até 3 vezes)."},
	"rede": {"name": "Rede", "desc": "Cada ataque prende 2 peças. Junte peças ao lado para soltá-las."},
	"perfura": {"name": "Flecha perfurante", "desc": "O golpe ignora metade do seu escudo."},
	"guarda": {"name": "Guarda alta", "desc": "Recebe metade do dano até a guarda quebrar. O Disparo Certeiro quebra na hora."},
	"lingua": {"name": "Linguada", "desc": "Cada ataque engole parte da carga do arco."},
	"furia": {"name": "Fúria", "desc": "Com menos da metade da saúde, ataca mais rápido e mais forte."},
	"fases": {"name": "Olho-de-Brasa", "desc": "Com menos da metade da saúde, se enfurece: ataca mais rápido e mais forte."},
}

# Curva "serrote": por bloco de 10 fases, 7 fáceis, 2 médias e 1 difícil (a única com jogadas máximas).
const MEDIUM_STAGES := [6, 9, 15, 18, 25, 28, 33, 39, 44, 48]
const MEDIUM_HP := 1.18

# itens garantidos da fase, além do que os inimigos soltam (100%, com qualquer número de estrelas)
const STAGE_BONUS := {
	36: {"erva_lua": 2}, 37: {"mel": 1}, 38: {"erva_lua": 3}, 39: {"erva_lua": 3}, 43: {"mel": 2}, 45: {"erva_lua": 2},
}

# Regiões do mapa: última fase de cada uma.
const REGION_END := [9, 15, 20, 30, 35, 40, 45, 50]
const ALCOR_AT := 36          # fase liberada que abre a cidade

# [inimigos, tamanho do tabuleiro, nº de tipos, gelo, bolotas, jogadas máximas (0 = sem limite), nome,
#  (opcional) mecânicas do lugar: tochas = quantas, cipos = quantos no começo]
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
	[["javali_furioso"], 8, 5, 4, 0, 26, "Rasga-Raiz"],
	[["corvo", "coelho"], 8, 5, 0, 3, 0, "Entrada do Bosque"],
	[["javali"], 8, 5, 5, 0, 0, "Trilha da Lama"],
	[["raposa", "raposa"], 8, 5, 6, 0, 0, "Riacho Gelado"],
	[["coelho", "javali"], 8, 5, 0, 3, 0, "Clareira Silenciosa"],
	[["corvo", "raposa", "coelho"], 8, 5, 0, 0, 0, "Fuga em Bando"],
	[["lobo_jovem"], 8, 5, 6, 0, 0, "Pegadas na Geada"],
	[["javali", "corvo"], 8, 5, 0, 4, 0, "Pomar Abandonado"],
	[["lobo_jovem", "raposa"], 8, 5, 7, 0, 0, "Ruínas da Torre"],
	[["lobo_jovem", "lobo_jovem", "lobo_jovem"], 8, 5, 0, 0, 0, "A Matilha"],
	[["lobo_alfa"], 8, 5, 6, 0, 34, "O Lobo Alfa"],
	# Mata Funda: a carta roubada
	[["corvo", "javali"], 8, 5, 0, 3, 0, "Estrada do Vau"],
	[["batedor", "batedor"], 8, 5, 0, 0, 0, "Emboscada!"],
	[["batedor", "mastim"], 8, 5, 0, 0, 0, "Rastro na Lama"],
	[["armadilheiro", "batedor"], 8, 5, 0, 4, 0, "Trilha das Armadilhas"],
	[["urso"], 8, 5, 0, 0, 0, "Mel na Trilha"],
	[["nico"], 8, 5, 0, 0, 0, "O Menino do Estilingue"],
	[["arqueiro", "arqueiro"], 8, 5, 0, 0, 0, "Arqueiros na Encosta"],
	[["brutamontes"], 8, 5, 0, 0, 0, "O Portão de Troncos"],
	[["mastim", "mastim", "batedor"], 8, 5, 0, 0, 0, "Mastins do Acampamento"],
	[["cardo"], 8, 5, 0, 0, 34, "Cardo, o Rei da Mata"],
	# Campos Reais: a entrega da carta
	[["corvo", "corvo", "raposa"], 8, 5, 0, 4, 0, "Campos de Trigo"],
	[["batedor", "arqueiro"], 8, 5, 0, 0, 0, "Os Últimos do Bando"],
	[["brutamontes", "armadilheiro"], 8, 5, 0, 0, 0, "Pedágio Falso"],
	[["javali", "mastim"], 8, 5, 0, 5, 0, "Muralhas à Vista"],
	[["guarda", "iris"], 8, 5, 0, 0, 0, "Portões de Alcor"],
	# Desfiladeiro: ervas-lua, goblins e a ponte
	[["corvo", "raposa"], 8, 5, 0, 0, 0, "Clareira da Lua", {"tochas": 3}],
	[["urso"], 8, 5, 0, 4, 0, "Colmeia do Barranco"],
	[["goblin", "goblin"], 8, 5, 0, 0, 0, "Acampamento Goblin", {"tochas": 4}],
	[["goblin", "lobo_jovem"], 8, 5, 8, 0, 0, "Gruta Escura", {"tochas": 3}],
	[["goblin_rei"], 8, 5, 0, 0, 36, "A Ponte do Condado"],
	# Brejo: os cipós crescem
	[["sapo"], 8, 5, 0, 0, 0, "Do Outro Lado", {"cipos": 5}],
	[["sapo", "sapo"], 8, 5, 0, 0, 0, "Brejo dos Sapos", {"cipos": 6}],
	[["goblin", "sapo"], 8, 5, 0, 0, 0, "Raízes Vivas", {"cipos": 8}],
	[["sapo", "corvo"], 8, 5, 0, 0, 0, "Luzes no Brejo", {"tochas": 4}],
	[["urso", "sapo"], 8, 5, 0, 5, 0, "Fim do Brejo"],
	# Litoral
	[["gaivota", "gaivota"], 8, 5, 0, 0, 0, "Cheiro de Sal"],
	[["caranguejo", "gaivota"], 8, 5, 0, 5, 0, "Dunas"],
	[["pirata", "pirata"], 8, 5, 0, 0, 0, "Naufrágio"],
	[["caranguejo", "pirata"], 8, 5, 6, 0, 0, "O Farol Apagado", {"tochas": 4}],
	[["sombra"], 8, 5, 0, 0, 40, "A Sombra"],
]

# tiers: material pedido a cada faixa de 3 níveis. Os itens feitos na Oficina (cat "craft")
# reaproveitam materiais antigos: palha → corda → corda reforçada → corda de arqueiro.
const UPGRADES := [
	{"id": "arco", "name": "Arco de Teixo", "desc": "Cada Flecha causa +15% de dano.", "icon": 0, "max": 10, "base": 30, "tiers": ["palha", "corda", "corda_ref", "corda_arq"]},
	{"id": "escudo", "name": "Escudo de Couro", "desc": "Cada Escudo bloqueia +20%.", "icon": 1, "max": 10, "base": 28, "tiers": ["palha", "pelagem", "couro_cur", "presa"]},
	{"id": "ervas", "name": "Bolsa de Ervas", "desc": "Cada Erva cura +20%.", "icon": 2, "max": 10, "base": 26, "tiers": ["palha", "pelagem", "bolota", "manta"]},
	{"id": "vigor", "name": "Gibão de Vigia", "desc": "+12 de saúde máxima.", "icon": 5, "max": 10, "base": 45, "tiers": ["pelagem", "couro", "manta", "presa"]},
	{"id": "aljava", "name": "Aljava Encantada", "desc": "Disparo Certeiro: carga +6% e dano +12%.", "icon": 3, "max": 10, "base": 40, "tiers": ["palha", "penas", "couro_cur", "corda_arq"]},
	{"id": "pontas", "name": "Pontas Afiadas", "desc": "Peças de especiais e combos valem +12%.", "icon": 6, "max": 10, "base": 50, "tiers": ["pelagem", "bolota", "penas", "presa"]},
]

# A Vila ensina cada peça até o nível 5; os treinadores de Alcor levam até o 10.
const VILA_MAX := 5
# Nível de Arch: 100 de experiência por nível. A Vila forma até o 30; Alcor, até o 50.
const XP_LEVEL := 100
const XP_WIN := 100          # primeira vitória na fase
const XP_AGAIN := 25         # fase repetida
const LEVEL_CAP_VILA := 30
const LEVEL_CAP := 50

# Forja de Brígida (Alcor): arcos e capas. Só um de cada fica em uso.
const GEAR := [
	{"id": "arco_longo", "slot": "arco", "name": "Arco Longo", "desc": "Peças especiais e combos causam +20%.", "cost": {"coins": 700, "ferro": 10, "corda_ref": 2}},
	{"id": "arco_leve", "slot": "arco", "name": "Arco Leve", "desc": "Cada Pena carrega o arco 20% mais rápido.", "cost": {"coins": 700, "ferro": 6, "penas": 16}},
	{"id": "arco_osso", "slot": "arco", "name": "Arco de Osso", "desc": "+25% de dano contra chefes.", "cost": {"coins": 1100, "ferro": 12, "presa": 14, "concha": 4}},
	{"id": "capa_musgo", "slot": "capa", "name": "Capa de Musgo", "desc": "Acertar o toque de defesa cura 5% da saúde.", "cost": {"coins": 600, "couro_cur": 2, "erva_lua": 2}},
	{"id": "capa_cinza", "slot": "capa", "name": "Capa Cinzenta", "desc": "Começa toda fase com 20 de escudo.", "cost": {"coins": 600, "couro_cur": 2, "manta": 2}},
	{"id": "capa_mar", "slot": "capa", "name": "Capa do Mar", "desc": "Recebe 10% menos de dano.", "cost": {"coins": 1000, "manta": 2, "concha": 8}},
]

# O segundo poder, ensinado por Íris em Alcor.
const POWERS := {
	"mira": {"name": "Disparo Certeiro", "desc": "Uma flecha de dano máximo.", "icon": "it_b_perf"},
	"corda": {"name": "Flecha de Corda", "desc": "60% do dano, mas prende o inimigo: ele ataca 2 turnos depois e perde a investida.", "icon": "ui_corda"},
}

# O filhote do Lobo Alfa. Cada estágio pede itens e muda o que ele faz nas batalhas difíceis (a cada 10 fases).
const PET := [
	{"name": "Filhote", "look": "filhote", "scale": 0.92, "every": 3, "dmg": 0.35, "desc": "Morde o inimigo a cada 3 turnos.",
		"cost": {"coins": 500, "erva_lua": 8, "mel": 4}},
	{"name": "Lobo Jovem", "look": "lobinho", "scale": 0.86, "every": 3, "dmg": 0.55, "desc": "Morde mais forte e assusta: o inimigo ataca 1 turno depois.",
		"cost": {"coins": 900, "presa": 10, "mel": 5, "ferro": 6}},
	{"name": "Lobo Guardião", "look": "lobinho", "scale": 1.06, "every": 2, "dmg": 0.6, "desc": "Morde a cada 2 turnos e, uma vez por fase, salva Arch do golpe final.",
		"cost": {"coins": 1600, "presa": 16, "erva_lua": 6, "concha": 10}},
]

const Historia = preload("res://scripts/historia.gd")
const STORY := Historia.STORY
const REGION_INTRO := Historia.REGION_INTRO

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
var lives := 5                # vidas: perder ou desistir gasta 1; vencer não gasta
var lives_t := 0              # hora (unix) em que a próxima vida começou a recarregar
var life_ads := 0             # anúncios já vistos para a próxima vida (0 ou 1)
var next_booster := ""        # consumível escolhido para a próxima fase
var xp := 0                   # experiência de Arch (ver hero_level)
var pet := 0                  # 0 = ainda ferido; 1..3 = estágio do lobo
var gear := {}                # peças feitas na Forja: id -> 1
var gear_on := {"arco": "", "capa": ""}
var power := "mira"           # poder escolhido para o arco
# medição da dificuldade: só neste aparelho; o jogador manda junto com a opinião, se quiser
var tally := {}               # fase -> [vitórias, derrotas, desistências, segundos jogados]
var days := 0                 # dias diferentes em que jogou
var day_last := ""
var recovered := false        # o progresso veio da cópia de segurança nesta abertura

var settings := {
	"resolution": 1, "window_mode": 0, "vsync": true, "fx_quality": 2, "shake": true, "vibrate": true,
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
		var extra: Dictionary = r[7] if r.size() > 7 else {}
		stages.append({
			"tochas": int(extra.get("tochas", 0)), "cipos": int(extra.get("cipos", 0)),
			"n": i + 1, "enemies": r[0], "size": r[1], "kinds": kinds, "ice": r[3],
			"collect": r[4], "moves": r[5], "hard": int(r[5]) > 0, "title": r[6],
			"medium": MEDIUM_STAGES.has(i + 1),
		})


func stage(n: int) -> Dictionary:
	return stages[clampi(n, 1, stages.size()) - 1]


## Falas de uma chave da história (com a troca de quem ainda não curou o lobo).
func story(key: String) -> Array:
	var out: Array = (STORY.get(key, []) as Array).duplicate()
	if key == "w50" and pet == 0:
		out[2] = Historia.W50_SEM_LOBO
	return out


func region_of(n: int) -> int:
	for r in REGION_END.size():
		if n <= int(REGION_END[r]):
			return r
	return REGION_END.size() - 1


## Vida dos inimigos ao longo da campanha. Na estrada (21 a 35) a curva quase para, porque as peças
## só voltam a melhorar em Alcor; depois ela retoma.
func hp_curve(n: int) -> float:
	var k := 0.03 * (mini(n, 20) - 1) + 0.012 * clampi(n - 20, 0, 15) + 0.045 * maxi(0, n - 35)
	return 1.0 + k


func enemy_stats(id: String, n: int) -> Dictionary:
	var e: Dictionary = ENEMIES[id].duplicate(true)
	e["id"] = id
	var hp_mult := MEDIUM_HP if MEDIUM_STAGES.has(n) else 1.0
	e["hp"] = roundf(float(e.hp) * hp_curve(n) * hp_mult)
	e["atk"] = roundf(float(e.atk) * (1.0 + 0.02 * (mini(n, 20) - 1) + 0.012 * maxi(0, n - 20)))
	e["hp_cur"] = e.hp
	# estado da habilidade (por inimigo, zera a cada novo inimigo)
	e["ab_n"] = 0
	e["dodge"] = 0
	e["fury"] = 0
	e["phase2"] = false
	# guarda alta: porta, escudo ou casca que segura metade do dano até quebrar
	e["guard"] = roundf(float(e.hp) * 0.3) if str(e.get("ability", "")) == "guarda" else 0.0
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
	var fixo: Dictionary = STAGE_BONUS.get(n, {})
	for k in fixo:
		out[k] = int(out.get(k, 0)) + int(fixo[k])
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
# Perder ou desistir gasta 1 vida; vencer não gasta. A colheita rápida gasta 1.
# Uma volta a cada 20 minutos, até 5. Dois anúncios premiados devolvem 1.

const LIVES_MAX := 5
const LIFE_SECS := 1200
const ADS_PER_LIFE := 2


## Versão de teste (APK de teste, AAB do teste fechado ou --beta): partidas não gastam vida.
func beta() -> bool:
	return OS.has_feature("teste") or OS.has_feature("testefechado") or args.has("beta")


## Pode começar uma partida? No teste, sempre.
func can_play() -> bool:
	return beta() or autotest or lives_now() > 0


## Cobra a vida de uma derrota ou desistência. Na versão de teste não cobra.
func pay_loss() -> void:
	if not beta():
		use_life()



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
	if lvl >= VILA_MAX:
		# aulas de Alcor: preço mais calmo que a curva da Vila, mais ferro e, no fim, conchas
		c["coins"] = int(round(float(u.base) * pow(1.42, VILA_MAX) * pow(1.24, lvl - VILA_MAX) / 5.0)) * 5
		c["ferro"] = 2 + (lvl - VILA_MAX)
		if lvl >= 8:
			c["concha"] = 2 + (lvl - 8) * 2
			c.erase(tiers[t - 1])
	return c


## Até que nível a peça pode subir agora (a Vila para no 5; em Alcor vai até o 10).
func upg_cap() -> int:
	return 10 if alcor() else VILA_MAX


func alcor() -> bool:
	return unlocked >= ALCOR_AT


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
	if u.is_empty() or upg(id) >= upg_cap():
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

# ---------- nível de Arch ----------

func level_cap() -> int:
	return LEVEL_CAP if alcor() else LEVEL_CAP_VILA


func hero_level() -> int:
	return mini(level_cap(), 1 + xp / XP_LEVEL)


## Parte já cheia do nível atual (0..1); no teto, 1.
func xp_ratio() -> float:
	return 1.0 if hero_level() >= level_cap() else float(xp % XP_LEVEL) / XP_LEVEL


## Cada nível: +1 de saúde e +1% de dano nas flechas.
func level_mult() -> float:
	return 1.0 + 0.01 * (hero_level() - 1)


# ---------- forja, poder e lobo ----------

func gear_def(id: String) -> Dictionary:
	for g in GEAR:
		if g["id"] == id:
			return g
	return {}


func wears(id: String) -> bool:
	return gear_on.get(gear_def(id).get("slot", ""), "") == id


func forge_gear(id: String) -> bool:
	var g := gear_def(id)
	if g.is_empty() or gear.has(id) or not can_afford(g["cost"]):
		return false
	_pay(g["cost"])
	gear[id] = 1
	gear_on[g["slot"]] = id
	save_game()
	data_changed.emit()
	return true


func wear(id: String) -> void:
	var g := gear_def(id)
	if g.is_empty() or not gear.has(id):
		return
	gear_on[g["slot"]] = "" if wears(id) else id
	save_game()
	data_changed.emit()


func power_id() -> String:
	return power if unlocked >= 37 and POWERS.has(power) else "mira"


## Próximo estágio do lobo (vazio = já é Guardião).
func pet_next() -> Dictionary:
	return PET[pet] if pet < PET.size() else {}


func pet_up() -> bool:
	var d := pet_next()
	if d.is_empty() or not alcor() or not can_afford(d["cost"]):
		return false
	_pay(d["cost"])
	pet += 1
	save_game()
	data_changed.emit()
	return true


## O lobo só entra nas batalhas difíceis, a cada 10 fases (menos contra o próprio pai).
func pet_fights(n: int) -> bool:
	return pet > 0 and n % 10 == 0 and n != 20


func _pay(cost: Dictionary) -> void:
	for k in cost:
		if k == "coins":
			coins -= int(cost[k])
		else:
			mats[k] = mat(k) - int(cost[k])


func max_hp() -> float:
	return 100.0 + (hero_level() - 1) + 12.0 * upg("vigor") + (10.0 if bld("curral") >= 2 else 0.0)

func arrow_dmg() -> float:
	return 3.0 * level_mult() * (1.0 + 0.15 * upg("arco")) * (1.08 if bld("campo") >= 3 else 1.0)

func shield_val() -> float:
	return 0.8 * (1.0 + 0.2 * upg("escudo"))

func herb_val() -> float:
	return 0.6 * (1.0 + 0.2 * upg("ervas")) * (1.15 if bld("horta") >= 2 else 1.0)

func feather_charge() -> float:
	return 0.05 * (1.0 + 0.06 * upg("aljava")) * (1.2 if wears("arco_leve") else 1.0)

func skill_dmg() -> float:
	return 40.0 * level_mult() * (1.0 + 0.12 * upg("aljava")) * (1.0 + 0.06 * upg("arco")) * (1.1 if bld("oficina") >= 3 else 1.0)

func start_meter() -> float:
	return 0.3 if bld("torre") >= 1 else 0.0

func special_mult() -> float:
	return 1.0 + 0.12 * upg("pontas") + (0.2 if wears("arco_longo") else 0.0)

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
	xp = 0
	pet = 0
	gear = {}
	gear_on = {"arco": "", "capa": ""}
	power = "mira"
	tally = {}
	days = 0
	day_last = ""
	hp = max_hp()
	if save:
		# apagar é apagar: a cópia de segurança vai junto
		for p in [save_path, save_path + ".bak", save_path + ".tmp"]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		save_game()
	data_changed.emit()


## Soma uma partida na medição: res = 0 vitória, 1 derrota, 2 desistência.
func tally_add(n: int, res: int, secs: float) -> void:
	var r: Array = tally.get(str(n), [0, 0, 0, 0])
	r[res] += 1
	r[3] += int(round(secs))
	tally[str(n)] = r
	var today := Time.get_date_string_from_system()
	if today != day_last:
		day_last = today
		days += 1


## Grava em arquivo novo, confere e só então troca. O anterior vira a cópia de segurança
## quando já tem 45 s (tempo de o aparelho ter gravado de verdade no disco).
func _write_safe(text: String) -> void:
	var tmp := save_path + ".tmp"
	var bak := save_path + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(text)
	var bad := f.get_error() != OK
	f.close()
	if bad or FileAccess.get_file_as_string(tmp) != text:
		push_warning("Sem espaço para salvar; o progresso anterior foi mantido.")
		return
	var real := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path):
		var age := absf(Time.get_unix_time_from_system() - FileAccess.get_modified_time(save_path))
		if (age >= 45.0 or not FileAccess.file_exists(bak)) and _read_save(save_path) != null:
			DirAccess.rename_absolute(real, ProjectSettings.globalize_path(bak))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), real)


## Lê um arquivo de progresso; null se não existe ou está estragado.
func _read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(path)) != OK or typeof(js.data) != TYPE_DICTIONARY:
		return null
	return js.data


func save_game() -> void:
	var d := {
		"v": 3, "unlocked": unlocked, "stars": stars, "coins": coins, "mats": mats,
		"upgrades": upgrades, "hp": hp, "seen_story": seen_story, "best_combo": best_combo, "act_done": act_done,
		"stars_spent": stars_spent, "buildings": buildings, "counters": counters, "quests": quests,
		"quest_next": quest_next, "chests_opened": chests_opened, "streak": streak, "next_booster": next_booster,
		"wool": wool, "lives": lives, "lives_t": lives_t, "life_ads": life_ads,
		"xp": xp, "pet": pet, "gear": gear, "gear_on": gear_on, "power": power,
		"tally": tally, "days": days, "day_last": day_last,
	}
	_write_safe(JSON.stringify(d))


func load_game() -> void:
	recovered = false
	var d = _read_save(save_path)
	if d == null:
		# principal ausente ou estragado: tenta o que estava sendo gravado e depois a cópia
		for p in [save_path + ".tmp", save_path + ".bak"]:
			d = _read_save(p)
			if d != null:
				recovered = true
				push_warning("Progresso recuperado de " + p)
				break
	if d == null:
		if FileAccess.file_exists(save_path):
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
	xp = clampi(_num(d, "xp", 0), 0, 99999)
	pet = clampi(_num(d, "pet", 0), 0, PET.size())
	tally = {}
	var ty = d.get("tally", {})
	if typeof(ty) == TYPE_DICTIONARY:
		for k in ty:
			if typeof(ty[k]) == TYPE_ARRAY and ty[k].size() == 4 and ty[k].all(_is_num):
				tally[str(k)] = ty[k].map(func(x): return maxi(0, int(x)))
	days = maxi(0, _num(d, "days", 0))
	day_last = str(d.get("day_last", ""))
	gear = _dict(d, "gear")
	gear_on = {"arco": "", "capa": ""}
	var go = d.get("gear_on", {})
	if typeof(go) == TYPE_DICTIONARY:
		for k in gear_on:
			if gear.has(str(go.get(k, ""))) and gear_def(str(go[k])).get("slot", "") == k:
				gear_on[k] = str(go[k])
	power = str(d.get("power", "mira"))
	if not POWERS.has(power):
		power = "mira"
	if _num(d, "v", 1) < 3:
		_migra_v3()
	hp = clampf(float(d["hp"]) if _is_num(d.get("hp")) else max_hp(), 1.0, max_hp())


## Saves de antes da 0.10: a história mudou da fase 16 em diante. Quem já tinha passado da 20 volta para
## a luta com o Lobo Alfa (é nela que o filhote é resgatado), com nível, itens e construções intactos.
func _migra_v3() -> void:
	xp = maxi(xp, (unlocked - 1) * XP_LEVEL)
	for k in ["m20", "m26", "m30", "end", "r2"]:
		seen_story.erase(k)
	if unlocked > 20 or act_done:
		unlocked = 20
		for k in stars.keys():
			if int(k) >= 20:
				stars.erase(k)
	act_done = false
	quests = []
	stars_spent = mini(stars_spent, total_stars())
	# peças acima do novo teto (10) devolvem as moedas
	for u in UPGRADES:
		while upg(u.id) > int(u.max):
			upgrades[u.id] = upg(u.id) - 1
			coins += int(round(float(u.base) * pow(1.42, upg(u.id))))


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
