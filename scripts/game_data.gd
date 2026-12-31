extends Node
const Loc = preload("res://scripts/loc.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
## Dados do jogo: fases, inimigos, melhorias, progresso salvo e configurações.

signal data_changed

## Cor da peça: a de sempre ou, na luta da guilda, a do herói.
func cor_peca(k: int) -> Color:
	if not cores_guilda.is_empty() and k >= 0 and k < cores_guilda.size():
		return cores_guilda[k]
	return KIND_COLORS[k] if k >= 0 and k < KIND_COLORS.size() else Color("ffe7a0")


const KIND_COLORS := [Color("e5484d"), Color("3b8cf2"), Color("43c159"), Color("a56ef0"), Color("f2c037"), Color("cf8a45"), Color("a9b5c9")]
const KIND_NAMES := ["Flecha", "Escudo", "Erva", "Pena", "Moeda", "Pata", "Cavaleiro"]
const PATA := 5
const CAVALEIRO := 6         # peça cinza: ataca, dá escudo e carrega o Cavaleiro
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
	# Ato 2
	"chifre": {"name": "Chifre", "color": Color("e8d6b0"), "cat": "raw"},
	"seda": {"name": "Seda de Aranha", "color": Color("eef3ff"), "cat": "raw"},
	"fungo": {"name": "Fungo Brilhante", "color": Color("9be36a"), "cat": "raw"},
	"brasa": {"name": "Brasa Viva", "color": Color("ff7a2a"), "cat": "raw"},
	"cristal": {"name": "Cristal do Eco", "color": Color("7fe0ff"), "cat": "raw"},
	"gelo_eterno": {"name": "Gelo Eterno", "color": Color("bfe8ff"), "cat": "raw"},
	"pena_aguia": {"name": "Pena de Águia", "color": Color("c8a070"), "cat": "raw"},
	# Ato 3
	"joia": {"name": "Joia da Capela", "color": Color("ff6a86"), "cat": "raw"},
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
const MATERIAL_ORDER := ["palha", "pelagem", "penas", "couro", "bolota", "presa", "la", "ferro", "mel", "erva_lua", "concha", "chifre", "seda", "fungo", "brasa", "cristal", "gelo_eterno", "pena_aguia", "joia"]
## Essência de cada elemento da árvore de habilidades.
const ESSENCIA := {"fogo": "brasa", "gelo": "gelo_eterno", "raio": "cristal"}
const CRAFT_ORDER := ["corda", "corda_ref", "couro_cur", "manta", "corda_arq"]
const BOOSTER_ORDER := ["b_perf", "b_cha", "b_capa", "b_isca"]

# drop_n = quantidade GARANTIDA do material ao derrotar (farm justo, sem sorteio). Cada bicho solta
# sempre os mesmos itens (extra = um segundo item, nos bichos do Ato 2); a região e as estrelas
# aumentam a quantidade (ver stage_loot).
# ability: "" (nenhuma), "esquiva", "rouba", "investida", "uivo", "fases" — ver scripts/battle_hooks.gd.
const ENEMIES := {
	"alvo": {"name": "Alvo de Palha", "hp": 90, "atk": 0, "every": 0, "drop": "palha", "drop_n": 1, "look": "alvo", "ability": ""},
	"alvo_movel": {"name": "Alvo de Balanço", "hp": 125, "atk": 0, "every": 0, "drop": "palha", "drop_n": 2, "look": "alvo2", "ability": "guarda"},
	"coelho": {"name": "Coelho Arisco", "hp": 144, "atk": 11, "every": 3, "drop": "pelagem", "drop_n": 2, "look": "coelho", "ability": ""},
	"raposa": {"name": "Raposa Ladina", "hp": 180, "atk": 14, "every": 3, "drop": "pelagem", "drop_n": 3, "look": "raposa", "ability": "esquiva"},
	"corvo": {"name": "Corvo Ladrão", "hp": 150, "atk": 10, "every": 2, "drop": "penas", "drop_n": 2, "look": "corvo", "ability": "rouba"},
	"javali": {"name": "Javali", "hp": 262, "atk": 16, "every": 4, "drop": "couro", "drop_n": 2, "look": "javali", "ability": "investida"},
	"javali_furioso": {"name": "Javali Furioso", "hp": 480, "atk": 19, "every": 3, "drop": "couro", "drop_n": 6, "look": "javali_rei", "boss": true, "ability": "investida"},
	"lobo_jovem": {"name": "Lobo Jovem", "hp": 231, "atk": 15, "every": 3, "drop": "presa", "drop_n": 1, "look": "lobo", "ability": "uivo"},
	"lobo_alfa": {"name": "Lobo Alfa", "hp": 700, "atk": 20, "every": 3, "drop": "presa", "drop_n": 6, "look": "lobo_alfa", "boss": true, "ability": "fases"},
	# Mata Funda: o bando de Cardo
	"batedor": {"name": "Batedor", "hp": 240, "atk": 19, "every": 3, "drop": "ferro", "drop_n": 2, "look": "batedor", "ability": "rouba"},
	"mastim": {"name": "Mastim", "hp": 225, "atk": 15, "every": 2, "drop": "presa", "drop_n": 2, "look": "mastim", "ability": "fareja"},
	"armadilheiro": {"name": "Armadilheiro", "hp": 285, "atk": 18, "every": 3, "drop": "couro", "drop_n": 3, "look": "armadilheiro", "ability": "rede"},
	"urso": {"name": "Urso do Mel", "hp": 580, "atk": 21, "every": 4, "drop": "mel", "drop_n": 3, "look": "urso", "ability": "investida"},
	"nico": {"name": "Nico", "hp": 470, "atk": 14, "every": 2, "drop": "pelagem", "drop_n": 4, "look": "nico", "ability": "esquiva"},
	"arqueiro": {"name": "Arqueiro do Bando", "hp": 265, "atk": 22, "every": 3, "drop": "penas", "drop_n": 3, "look": "arqueiro", "ability": "perfura"},
	"brutamontes": {"name": "Brutamontes", "hp": 470, "atk": 28, "every": 4, "drop": "ferro", "drop_n": 4, "look": "brutamontes", "ability": "guarda"},
	"cardo": {"name": "Cardo", "hp": 960, "atk": 23, "every": 3, "drop": "ferro", "drop_n": 8, "look": "cardo", "boss": true, "ability": "cilada"},
	# Alcor e a saída do condado
	"guarda": {"name": "Guarda de Alcor", "hp": 290, "atk": 21, "every": 3, "drop": "ferro", "drop_n": 3, "look": "guarda", "ability": "guarda"},
	"iris": {"name": "Capitã Íris", "hp": 470, "atk": 27, "every": 3, "drop": "ferro", "drop_n": 4, "look": "iris", "ability": "duelista"},
	"goblin": {"name": "Goblin", "hp": 280, "atk": 21, "every": 3, "drop": "couro", "drop_n": 3, "look": "goblin", "ability": "lama"},
	"goblin_rei": {"name": "Grumo", "hp": 920, "atk": 24, "every": 3, "drop": "ferro", "drop_n": 9, "look": "goblin_rei", "boss": true, "ability": "tremor"},
	# Brejo e litoral
	"sapo": {"name": "Sapo-Boi", "hp": 295, "atk": 22, "every": 3, "drop": "couro", "drop_n": 2, "look": "sapo", "ability": "lingua"},
	"gaivota": {"name": "Gaivota Gulosa", "hp": 285, "atk": 19, "every": 2, "drop": "penas", "drop_n": 4, "look": "gaivota", "ability": "rouba"},
	"caranguejo": {"name": "Caranguejo", "hp": 350, "atk": 25, "every": 3, "drop": "concha", "drop_n": 3, "look": "caranguejo", "ability": "guarda", "extra": {"ferro": 2}},
	"pirata": {"name": "Pirata", "hp": 375, "atk": 28, "every": 3, "drop": "concha", "drop_n": 4, "look": "pirata", "ability": "perfura", "extra": {"ferro": 3}},
	"sombra": {"name": "A Sombra", "hp": 730, "atk": 12, "every": 3, "drop": "concha", "drop_n": 6, "look": "sombra", "boss": true, "ability": "", "tipo": "magico", "espectro": true},
	# ---- Ato 2. fraco/resiste: elemento da árvore que causa +25% / -25%
	# Planície dos Ventos
	"lebre": {"name": "Lebre-do-Campo", "hp": 290, "atk": 20, "every": 2, "drop": "pelagem", "drop_n": 3, "look": "lebre", "ability": "salto", "fraco": "gelo"},
	"gaviao": {"name": "Gavião", "hp": 330, "atk": 30, "every": 3, "drop": "pena_aguia", "drop_n": 2, "look": "gaviao", "ability": "mergulho", "fraco": "raio"},
	"auroque": {"name": "Auroque", "hp": 460, "atk": 40, "every": 4, "drop": "chifre", "drop_n": 2, "look": "auroque", "ability": "investida", "fraco": "raio", "resiste": "fogo"},
	"auroque_branco": {"name": "Auroque Branco", "hp": 930, "atk": 31, "every": 3, "drop": "chifre", "drop_n": 8, "look": "auroque_branco", "boss": true, "ability": "estouro", "fraco": "fogo", "resiste": "gelo"},
	# Caverna do Eco: boca
	"morcego": {"name": "Morcego", "hp": 270, "atk": 20, "every": 2, "drop": "couro", "drop_n": 2, "look": "morcego", "ability": "voo", "fraco": "raio", "extra": {"presa": 1}},
	"texugo": {"name": "Texugo", "hp": 380, "atk": 31, "every": 3, "drop": "pelagem", "drop_n": 4, "look": "texugo", "ability": "cava", "fraco": "fogo", "extra": {"presa": 2}},
	"aranha": {"name": "Aranha-Tecelã", "hp": 320, "atk": 31, "every": 3, "drop": "seda", "drop_n": 3, "look": "aranha", "ability": "rede", "fraco": "fogo"},
	"urso_caverna": {"name": "Urso-das-Cavernas", "hp": 900, "atk": 40, "every": 4, "drop": "pelagem", "drop_n": 8, "look": "urso_caverna", "boss": true, "ability": "hiberna", "fraco": "fogo", "resiste": "gelo", "extra": {"presa": 8}},
	# Caverna: penumbra
	"grilo": {"name": "Grilo-Cavernícola", "hp": 255, "atk": 19, "every": 2, "drop": "fungo", "drop_n": 1, "look": "grilo", "ability": "salto", "fraco": "gelo", "extra": {"ferro": 1}},
	"centopeia": {"name": "Centopeia", "hp": 350, "atk": 25, "every": 3, "drop": "fungo", "drop_n": 2, "look": "centopeia", "ability": "veneno", "fraco": "raio", "extra": {"ferro": 2}},
	# Caverna: zona escura
	"salamandra": {"name": "Salamandra-Cega", "hp": 360, "atk": 31, "every": 3, "drop": "brasa", "drop_n": 3, "look": "salamandra", "ability": "regenera", "fraco": "gelo", "resiste": "fogo", "tipo": "magico"},
	"aranha_albina": {"name": "Aranha-Albina", "hp": 350, "atk": 32, "every": 3, "drop": "seda", "drop_n": 4, "look": "aranha_albina", "ability": "rede", "fraco": "fogo"},
	"escorpiao": {"name": "Escorpião-das-Cavernas", "hp": 400, "atk": 32, "every": 3, "drop": "cristal", "drop_n": 2, "look": "escorpiao", "ability": "veneno", "fraco": "gelo", "resiste": "raio", "extra": {"ferro": 2}},
	"teodor": {"name": "Teodor, o Vigia Esquecido", "hp": 1000, "atk": 33, "every": 3, "drop": "cristal", "drop_n": 5, "look": "teodor", "boss": true, "ability": "vigia", "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 8}, "tipo": "magico"},
	# O caminho de volta: servos da Sombra
	"lobo_geada": {"name": "Lobo de Geada", "hp": 300, "atk": 32, "every": 3, "drop": "gelo_eterno", "drop_n": 3, "look": "lobo_geada", "ability": "uivo", "fraco": "fogo", "resiste": "gelo", "extra": {"presa": 3, "pelagem": 3}, "tipo": "magico"},
	"corvo_geada": {"name": "Corvo de Geada", "hp": 225, "atk": 18, "every": 2, "drop": "gelo_eterno", "drop_n": 2, "look": "corvo_geada", "ability": "congela", "fraco": "fogo", "resiste": "gelo", "extra": {"penas": 3}, "tipo": "magico"},
	"espectro": {"name": "Espectro de Geada", "hp": 380, "atk": 32, "every": 3, "drop": "gelo_eterno", "drop_n": 3, "look": "espectro", "ability": "espectral", "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 3}, "tipo": "magico", "espectro": true},
	"bram": {"name": "O Capa Cinzenta", "hp": 900, "atk": 27, "every": 3, "drop": "ferro", "drop_n": 7, "look": "bram", "boss": true, "ability": "duelo", "fraco": "raio"},
	# Litoral do Farol
	"moreia": {"name": "Moreia", "hp": 360, "atk": 32, "every": 3, "drop": "concha", "drop_n": 3, "look": "moreia", "ability": "espreita", "fraco": "raio", "extra": {"presa": 3}},
	"polvo": {"name": "Polvo", "hp": 400, "atk": 32, "every": 3, "drop": "concha", "drop_n": 3, "look": "polvo", "ability": "tinta", "fraco": "raio", "resiste": "gelo"},
	"polvo_gigante": {"name": "Polvo Gigante", "hp": 1040, "atk": 31, "every": 3, "drop": "concha", "drop_n": 6, "look": "polvo_gigante", "boss": true, "ability": "tentaculos", "fraco": "raio", "resiste": "gelo"},
	# Serra Branca
	"lince": {"name": "Lince", "hp": 400, "atk": 33, "every": 3, "drop": "pelagem", "drop_n": 4, "look": "lince", "ability": "espreita", "fraco": "fogo", "extra": {"presa": 3}},
	"cervo": {"name": "Cervo", "hp": 420, "atk": 36, "every": 3, "drop": "chifre", "drop_n": 3, "look": "cervo", "ability": "galhada", "fraco": "raio"},
	"cabra": {"name": "Cabra-Montesa", "hp": 370, "atk": 33, "every": 3, "drop": "chifre", "drop_n": 3, "look": "cabra", "ability": "desliza", "fraco": "raio"},
	"marmota": {"name": "Marmota", "hp": 280, "atk": 22, "every": 2, "drop": "pelagem", "drop_n": 4, "look": "marmota", "ability": "cava", "fraco": "gelo"},
	"aguia": {"name": "Águia", "hp": 400, "atk": 33, "every": 3, "drop": "pena_aguia", "drop_n": 3, "look": "aguia", "ability": "mergulho", "fraco": "raio"},
	"aguia_real": {"name": "Águia-Real das Neves", "hp": 1200, "atk": 36, "every": 3, "drop": "pena_aguia", "drop_n": 12, "look": "aguia_real", "boss": true, "ability": "alturas", "fraco": "raio", "resiste": "gelo"},
	"abutre": {"name": "Abutre-Barbudo", "hp": 270, "atk": 22, "every": 2, "drop": "pena_aguia", "drop_n": 3, "look": "abutre", "ability": "fareja", "fraco": "fogo", "extra": {"ferro": 2}},
	"leopardo": {"name": "Leopardo-das-Neves", "hp": 400, "atk": 33, "every": 3, "drop": "pelagem", "drop_n": 5, "look": "leopardo", "ability": "rasga", "fraco": "fogo", "resiste": "gelo", "extra": {"presa": 4}},
	"dente_frio": {"name": "O Dente-Frio", "hp": 1250, "atk": 37, "every": 3, "drop": "gelo_eterno", "drop_n": 8, "look": "dente_frio", "boss": true, "ability": "couraca", "fraco": "fogo", "resiste": "gelo", "extra": {"presa": 16}, "tipo": "magico"},
	"eco_sombra": {"name": "Eco da Sombra", "hp": 420, "atk": 33, "every": 3, "drop": "gelo_eterno", "drop_n": 3, "look": "eco_sombra", "ability": "eco", "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 3}, "tipo": "magico", "espectro": true},
	"urso_branco": {"name": "Urso-Branco", "hp": 640, "atk": 42, "every": 4, "drop": "gelo_eterno", "drop_n": 4, "look": "urso_branco", "ability": "hiberna", "fraco": "fogo", "resiste": "gelo", "extra": {"presa": 5}},
	"guarda_geada": {"name": "Guarda Congelado", "hp": 390, "atk": 33, "every": 3, "drop": "gelo_eterno", "drop_n": 3, "look": "guarda_geada", "ability": "congela", "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 6}, "tipo": "magico"},
	"guardiao_gelo": {"name": "Guardião de Gelo", "hp": 880, "atk": 40, "every": 4, "drop": "gelo_eterno", "drop_n": 8, "look": "guardiao_gelo", "ability": "couraca", "couraca": 5, "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 12}, "tipo": "magico"},
	"eco_cardo": {"name": "Eco de Cardo", "hp": 334, "atk": 37, "every": 3, "drop": "gelo_eterno", "drop_n": 2, "look": "eco_cardo", "ability": "cilada", "ja": true, "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 4}, "tipo": "magico", "espectro": true},
	"eco_grumo": {"name": "Eco de Grumo", "hp": 345, "atk": 39, "every": 3, "drop": "gelo_eterno", "drop_n": 2, "look": "eco_grumo", "ability": "tremor", "ja": true, "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 4}, "tipo": "magico", "espectro": true},
	"eco_teodor": {"name": "Eco de Teodor", "hp": 345, "atk": 38, "every": 3, "drop": "gelo_eterno", "drop_n": 2, "look": "eco_teodor", "ability": "vigia", "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 4}, "tipo": "magico", "espectro": true},
	# 0.14: a geleira inteira é dos espectros
	"corvo_espectro": {"name": "Corvo Espectral", "hp": 240, "atk": 19, "every": 2, "drop": "gelo_eterno", "drop_n": 2, "look": "corvo_espectro", "ability": "congela", "fraco": "fogo", "resiste": "gelo", "extra": {"penas": 3}, "tipo": "magico", "espectro": true},
	"urso_espectro": {"name": "Urso Espectral", "hp": 620, "atk": 42, "every": 4, "drop": "gelo_eterno", "drop_n": 3, "look": "urso_espectro", "ability": "hiberna", "fraco": "fogo", "resiste": "gelo", "extra": {"presa": 5}, "tipo": "magico", "espectro": true},
	"vigia_espectro": {"name": "Vigia Espectral", "hp": 880, "atk": 40, "every": 4, "drop": "gelo_eterno", "drop_n": 4, "look": "vigia_espectro", "ability": "couraca", "couraca": 5, "fraco": "fogo", "resiste": "gelo", "extra": {"ferro": 6}, "tipo": "magico", "espectro": true},
	"sombra_final": {"name": "A Sombra", "hp": 1600, "atk": 41, "every": 3, "drop": "gelo_eterno", "drop_n": 8, "look": "sombra_alada", "boss": true, "ability": "final", "tipo": "magico", "espectro": true},
	# Ato 3 (0.15): o rastro do dragão, os goblins do velho rei, os ladrões da mina e o Coração Fúngico
	"auroque_brasa": {"name": "Auroque em Brasa", "hp": 830, "atk": 40, "every": 3, "drop": "chifre", "drop_n": 10, "look": "auroque_brasa", "boss": true, "ability": "estouro", "fraco": "gelo", "resiste": "fogo", "extra": {"brasa": 3, "couro": 6}},
	"goblin_guerreiro": {"name": "Goblin de Escudo", "hp": 290, "atk": 33, "every": 3, "drop": "ferro", "drop_n": 4, "look": "goblin_guerreiro", "ability": "guarda", "fraco": "raio", "resiste": "fogo", "extra": {"couro": 3}},
	"goblin_xama": {"name": "Goblin Xamã", "hp": 255, "atk": 30, "every": 3, "drop": "couro", "drop_n": 4, "look": "goblin_xama", "ability": "mandinga", "fraco": "gelo", "resiste": "raio", "extra": {"cristal": 1}, "tipo": "magico"},
	"goblin_cavador": {"name": "Goblin Cavador", "hp": 275, "atk": 31, "every": 3, "drop": "couro", "drop_n": 4, "look": "goblin", "ability": "desliza", "fraco": "fogo", "extra": {"ferro": 3}},
	"xama_mor": {"name": "Xamã do Fogo Verde", "hp": 860, "atk": 39, "every": 3, "drop": "cristal", "drop_n": 4, "look": "goblin_xama", "boss": true, "ability": "mandinga", "fraco": "gelo", "resiste": "raio", "extra": {"couro": 8, "ferro": 6}, "tipo": "magico"},
	"goblin_pai": {"name": "Grumaço, o Velho Rei", "hp": 1080, "atk": 41, "every": 3, "drop": "ferro", "drop_n": 14, "look": "goblin_pai", "boss": true, "ability": "martelo", "fraco": "raio", "resiste": "gelo", "extra": {"couro": 10}},
	"batedor_mina": {"name": "Ladrão da Mina", "hp": 285, "atk": 32, "every": 3, "drop": "joia", "drop_n": 2, "look": "batedor_mina", "ability": "rouba", "fraco": "fogo", "extra": {"ferro": 2}},
	"arqueiro_mina": {"name": "Besteiro da Mina", "hp": 270, "atk": 34, "every": 3, "drop": "joia", "drop_n": 2, "look": "arqueiro_mina", "ability": "perfura", "fraco": "raio", "extra": {"ferro": 2}},
	"armadilheiro_mina": {"name": "Armador da Mina", "hp": 300, "atk": 31, "every": 3, "drop": "joia", "drop_n": 2, "look": "armadilheiro_mina", "ability": "rede", "fraco": "fogo", "extra": {"couro": 3}},
	"brutamontes_mina": {"name": "Capataz", "hp": 420, "atk": 42, "every": 4, "drop": "joia", "drop_n": 3, "look": "brutamontes_mina", "ability": "guarda", "fraco": "raio", "extra": {"ferro": 5}},
	"batedor_fungo": {"name": "Ladrão Contaminado", "hp": 290, "atk": 32, "every": 3, "drop": "joia", "drop_n": 2, "look": "batedor_fungo", "ability": "contagio", "fraco": "fogo", "resiste": "gelo", "extra": {"fungo": 3}, "tipo": "magico"},
	"arqueiro_fungo": {"name": "Besteiro Contaminado", "hp": 285, "atk": 34, "every": 3, "drop": "joia", "drop_n": 2, "look": "arqueiro_fungo", "ability": "veneno", "fraco": "fogo", "resiste": "gelo", "extra": {"fungo": 3}, "tipo": "magico"},
	"brutamontes_fungo": {"name": "Capataz Contaminado", "hp": 440, "atk": 41, "every": 4, "drop": "joia", "drop_n": 3, "look": "brutamontes_fungo", "ability": "contagio", "fraco": "fogo", "resiste": "gelo", "extra": {"fungo": 5}, "tipo": "magico"},
	"coracao_fungico": {"name": "Coração Fúngico", "hp": 1250, "atk": 43, "every": 3, "drop": "joia", "drop_n": 14, "look": "coracao_fungico", "boss": true, "ability": "fungico", "fraco": "fogo", "resiste": "gelo", "extra": {"fungo": 12, "cristal": 4}, "tipo": "magico"},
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
	# 0.13: cada chefe e cada bicho com o seu truque
	"cilada": {"name": "Cilada", "desc": "Com metade da saúde, chama o bando: cada ataque prende 3 peças."},
	"tremor": {"name": "Tremor", "desc": "Com metade da saúde, bate a clava no chão: cada ataque derruba 2 pedras no tabuleiro."},
	"estouro": {"name": "Estouro", "desc": "Com metade da saúde, cada ataque pisoteia uma linha: as peças se misturam e as especiais dela se perdem."},
	"hiberna": {"name": "Hibernar", "desc": "Com metade da saúde, dorme e recupera 6% por jogada. Acorde-o com uma peça especial, o lobo ou um poder."},
	"vigia": {"name": "Guarda de Vigia", "desc": "Recebe metade do dano até a guarda quebrar, e levanta a guarda de novo depois de 4 jogadas."},
	"duelo": {"name": "Duelo", "desc": "A cada jogada sem Penas, ele estica mais o arco: +15% no próximo tiro. Junte Penas para atrapalhar a mira."},
	"tentaculos": {"name": "Tentáculos", "desc": "Cada ataque espirra tinta. Com metade da saúde, também agarra 2 peças."},
	"alturas": {"name": "Nas alturas", "desc": "Depois de atacar, sobe: na jogada seguinte só peças especiais, poderes e o lobo a alcançam direito. O golpe ignora metade do escudo."},
	"couraca": {"name": "Couraça de gelo", "desc": "Recebe metade do dano enquanto a couraça durar. Quebre peças de gelo, use fogo ou tochas para rachá-la."},
	"duelista": {"name": "Duelista", "desc": "Junte Escudos na jogada antes do golpe dela: você apara e recebe metade."},
	"espreita": {"name": "À espreita", "desc": "Não dá para ver quando ataca. Um combo x3 ou uma peça especial revela a contagem."},
	"rasga": {"name": "Garras", "desc": "O golpe rasga o que sobrar do seu escudo."},
	"lama": {"name": "Lama", "desc": "Cada ataque joga lama: 3 peças ficam cobertas por 2 jogadas."},
	"congela": {"name": "Sopro gelado", "desc": "Cada ataque congela 1 peça."},
	"fareja": {"name": "Fareja fraqueza", "desc": "Bate 40% mais forte quando você está com menos da metade da saúde."},
	"galhada": {"name": "Galhada", "desc": "Devolve uma parte das Flechas comuns que recebe. Peças especiais e poderes, não."},
	"desliza": {"name": "Deslizamento", "desc": "Cada ataque derruba 1 pedra no tabuleiro."},
	"eco": {"name": "Eco", "desc": "Imita quem você já enfrentou: a cada golpe, um truque diferente. Flechas comuns causam 25% menos."},
	"furia": {"name": "Fúria", "desc": "Com menos da metade da saúde, ataca mais rápido e mais forte."},
	"fases": {"name": "Olho-de-Brasa", "desc": "Com menos da metade da saúde, se enfurece: ataca mais rápido e mais forte."},
	"mergulho": {"name": "Mergulho", "desc": "Desce do céu: o golpe ignora metade do seu escudo."},
	"voo": {"name": "Voo", "desc": "Voa em zigue-zague: Flechas comuns causam 25% menos. Especiais e poderes, não."},
	"cava": {"name": "Toca", "desc": "Depois de atacar, se enfia na toca: no turno seguinte as Flechas causam metade."},
	"salto": {"name": "Salto", "desc": "Pula para longe: o primeiro conjunto de Flechas de cada jogada causa metade."},
	"veneno": {"name": "Veneno", "desc": "Cada ataque envenena Arch: perde um pouco de saúde a cada jogada, por 3 jogadas."},
	"regenera": {"name": "Regenera", "desc": "Recupera 4% da saúde a cada jogada sua."},
	"tinta": {"name": "Tinta", "desc": "Cada ataque espirra tinta: algumas peças ficam escondidas por 2 jogadas."},
	"espectral": {"name": "Espectral", "desc": "Feito de geada: Flechas comuns causam metade. A Flecha Solar acerta em cheio."},
	"nevasca": {"name": "Nevasca", "desc": "Cada ataque congela algumas peças."},
	"final": {"name": "???", "desc": "Ninguém sabe o que ela é."},
	# 0.15
	"mandinga": {"name": "Fumaça verde", "desc": "Cada ataque esconde 3 peças na fumaça e recupera 6% da saúde dele."},
	"martelo": {"name": "Martelada", "desc": "Um ataque sim, outro não, a martelada causa 60% a mais e quebra o escudo que sobrar. Com metade da saúde, também derruba 2 pedras."},
	"contagio": {"name": "Contágio", "desc": "Cada ataque espalha 2 esporos no tabuleiro. Junte peças ao lado para limpar."},
	"fungico": {"name": "Coração Fúngico", "desc": "Cada ataque envenena e espalha esporos. Enquanto houver esporos no tabuleiro, ele se regenera. Com metade da saúde, tentáculos saem do chão e agarram peças."},
}

## Elementos da árvore de habilidades (fraqueza = +25%, resistência = -25%).
const ELEMENT_NAMES := {"fogo": "Fogo", "gelo": "Gelo", "raio": "Raio"}
const TIPO_NAMES := {"fisico": "Físico", "magico": "Mágico"}

# Curva "serrote": por bloco de 10 fases, 7 fáceis, 2 médias e 1 difícil (a única com jogadas máximas).
const MEDIUM_STAGES := [6, 9, 15, 18, 25, 28, 33, 39, 44, 48, 54, 58, 63, 67, 73, 78, 83, 88, 93, 98, 105, 109, 118, 125, 128, 133, 138, 143, 148]
const MEDIUM_HP := 1.18

# itens garantidos da fase, além do que os inimigos soltam (100%, com qualquer número de estrelas)
const STAGE_BONUS := {
	# o ferro começa a faltar quando a Vila passa do 5 e Alcor abre: um pouco em quase toda fase par
	22: {"ferro": 3}, 24: {"ferro": 3}, 26: {"ferro": 4}, 28: {"ferro": 4}, 31: {"ferro": 4}, 33: {"ferro": 4}, 34: {"ferro": 4},
	36: {"erva_lua": 2, "ferro": 4}, 37: {"mel": 1, "presa": 3}, 38: {"erva_lua": 3, "ferro": 4}, 39: {"erva_lua": 3, "presa": 3}, 40: {"ferro": 4},
	41: {"erva_lua": 2, "ferro": 5}, 42: {"presa": 4}, 43: {"mel": 2, "ferro": 5}, 44: {"presa": 4, "erva_lua": 2}, 45: {"erva_lua": 2, "presa": 4},
	46: {"ferro": 6}, 47: {"presa": 4, "ferro": 5, "erva_lua": 2}, 48: {"ferro": 5}, 49: {"ferro": 6},
	# Ato 2: essências dos elementos, garantidas nos lugares de cada uma, e o ferro das pedras da caverna
	51: {"ferro": 5}, 52: {"presa": 3}, 53: {"presa": 4, "ferro": 4}, 54: {"ferro": 5}, 56: {"ferro": 6}, 57: {"ferro": 7, "presa": 4}, 58: {"ferro": 6},
	59: {"cristal": 1, "presa": 4}, 60: {"ferro": 6}, 61: {"ferro": 5}, 62: {"fungo": 4, "presa": 4}, 63: {"ferro": 5, "fungo": 3, "presa": 3}, 64: {"cristal": 2, "fungo": 3}, 65: {"ferro": 6, "fungo": 3},
	66: {"brasa": 2}, 67: {"ferro": 5, "fungo": 3}, 68: {"brasa": 1, "presa": 4}, 69: {"gelo_eterno": 2},
	71: {"presa": 3}, 73: {"ferro": 5, "presa": 3}, 74: {"gelo_eterno": 2}, 76: {"ferro": 5}, 77: {"presa": 5}, 78: {"ferro": 5}, 79: {"ferro": 5}, 80: {"presa": 5},
	81: {"ferro": 5}, 84: {"gelo_eterno": 2}, 88: {"ferro": 5}, 89: {"pena_aguia": 2}, 94: {"brasa": 2}, 96: {"gelo_eterno": 3},
	# Ato 3: ferro e presa para as últimas aulas de Alcor, e as joias que os ladrões deixaram cair
	101: {"ferro": 6, "presa": 5}, 103: {"presa": 5, "ferro": 5}, 104: {"brasa": 2}, 106: {"ferro": 6}, 107: {"presa": 6}, 108: {"ferro": 6}, 109: {"brasa": 2},
	112: {"presa": 5}, 115: {"cristal": 2}, 117: {"presa": 6}, 119: {"cristal": 2}, 122: {"presa": 6}, 124: {"cristal": 2}, 127: {"presa": 6}, 131: {"ferro": 8}, 132: {"presa": 6}, 133: {"ferro": 8},
	135: {"joia": 4, "ferro": 6}, 137: {"joia": 2}, 139: {"joia": 2}, 142: {"joia": 2}, 145: {"joia": 3}, 148: {"joia": 3},
}

# Regiões do mapa: última fase de cada uma.
const REGION_END := [9, 15, 20, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100, 103, 110, 114, 122, 130, 135, 140, 146, 150]
## Fase liberada a partir da qual cada coisa do Ato 2 existe.
const ARVORE_AT := 66        # parede de Teodor vencida (65): árvore de habilidades
const SOLAR_AT := 71         # amuleto (Teodor vencido na 70): Flecha Solar
const PONTO_99 := 100        # ponto extra da árvore quando a 99 é vencida
const ALCOR_AT := 36          # fase liberada que abre a cidade
## Ato 3
const BAIRRO_AT := 105        # a Vila queimou (104): construções, loja e missões passam para Alcor
const CAV_AT := 135           # o Cavaleiro luta da 135 em diante; saem Moeda e Escudo, entra a peça cinza
const IGREJA_AT := 136        # a igreja aparece no mapa
const DUO_AT := 140           # primeira luta contra dois ao mesmo tempo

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
	# ======== Ato 2 ========
	# Planície dos Ventos
	[["lebre", "lebre"], 8, 5, 0, 0, 0, "Planície dos Ventos"],
	[["gaviao"], 8, 5, 0, 4, 0, "Sombra no Capim"],
	[["lebre", "gaviao"], 8, 5, 0, 0, 0, "Vento Contra"],
	[["auroque"], 8, 5, 0, 0, 0, "A Manada"],
	[["auroque_branco"], 8, 5, 0, 0, 42, "O Auroque Branco"],
	# Caverna do Eco: boca
	[["morcego", "morcego"], 8, 5, 0, 0, 0, "Boca da Caverna", {"pedras": 4}],
	[["texugo"], 8, 5, 0, 0, 0, "Toca do Texugo", {"pedras": 5}],
	[["aranha", "morcego"], 8, 5, 0, 0, 0, "Teias", {"pedras": 4}],
	[["texugo", "aranha"], 8, 5, 0, 0, 0, "Eco", {"tochas": 3, "escuro": 1}],
	[["urso_caverna"], 8, 5, 0, 0, 38, "O Urso-das-Cavernas", {"pedras": 4}],
	# Caverna: penumbra
	[["grilo", "grilo"], 8, 5, 0, 0, 0, "Penumbra", {"escuro": 1}],
	[["centopeia"], 8, 5, 0, 0, 0, "Mil Pés", {"escuro": 1, "pedras": 4}],
	[["grilo", "morcego"], 8, 5, 0, 0, 0, "Colônia", {"escuro": 1}],
	[["centopeia", "grilo"], 8, 5, 0, 0, 0, "Cristais", {"escuro": 1, "tochas": 3}],
	[["aranha", "centopeia"], 8, 5, 0, 0, 0, "A Parede de Teodor", {"escuro": 1, "pedras": 3}],
	# Caverna: zona escura
	[["salamandra"], 8, 5, 0, 0, 0, "Águas Negras", {"escuro": 2, "tochas": 4}],
	[["aranha_albina", "salamandra"], 8, 5, 0, 0, 0, "Sem Olhos", {"escuro": 2, "tochas": 4}],
	[["escorpiao"], 8, 5, 0, 0, 0, "Ferrão no Escuro", {"escuro": 2, "tochas": 3, "pedras": 3}],
	[["escorpiao", "aranha_albina"], 8, 5, 6, 0, 0, "O Salão Gelado", {"escuro": 2, "tochas": 4}],
	[["teodor"], 8, 5, 6, 0, 40, "Teodor, o Vigia Esquecido", {"tochas": 4}],
	# O caminho de volta
	[["lobo_geada", "corvo_geada"], 8, 5, 5, 0, 0, "A Volta"],
	[["espectro"], 8, 5, 0, 0, 0, "Vultos no Trigo", {"tochas": 3}],
	[["corvo_geada", "corvo_geada", "corvo_geada"], 8, 5, 6, 0, 0, "Caçadores de Geada"],
	[["guarda_geada", "lobo_geada"], 8, 5, 7, 0, 0, "Estrada Fria"],
	[["bram"], 8, 5, 0, 0, 38, "O Capa Cinzenta"],
	# De volta ao Farol
	[["gaivota", "moreia"], 8, 5, 0, 0, 0, "De Volta ao Mar"],
	[["polvo"], 8, 5, 0, 0, 0, "Poças da Maré"],
	[["caranguejo", "polvo"], 8, 5, 0, 5, 0, "Rochas do Farol"],
	[["pirata", "moreia"], 8, 5, 0, 0, 0, "O Porão", {"tochas": 4}],
	[["polvo_gigante"], 8, 5, 0, 0, 40, "A Gruta Alagada"],
	# Serra Branca: bosque de pinheiros
	[["lince"], 8, 5, 0, 0, 0, "Pé da Serra", {"pedras": 3}],
	[["cervo", "lobo_geada"], 8, 5, 0, 0, 0, "Pinheiros"],
	[["cervo", "cervo"], 8, 5, 0, 0, 0, "Trilha dos Vigias", {"pedras": 4}],
	[["lobo_geada", "lobo_geada", "lince"], 8, 5, 6, 0, 0, "Uivos na Neve"],
	[["urso_branco"], 8, 5, 6, 0, 0, "Clareira Branca"],
	# Serra: campos de altitude
	[["marmota", "cabra"], 8, 5, 0, 0, 0, "Campos de Altitude", {"vento": 1}],
	[["aguia"], 8, 5, 0, 0, 0, "Céu Aberto", {"vento": 1}],
	[["cabra", "cabra"], 8, 5, 0, 0, 0, "Pastagem Alta", {"pedras": 4}],
	[["aguia", "marmota", "marmota"], 8, 5, 0, 5, 0, "O Ninho", {"vento": 1}],
	[["aguia_real"], 8, 5, 4, 0, 40, "A Águia-Real das Neves"],
	# Serra: encosta de pedra solta
	[["abutre", "leopardo"], 8, 5, 0, 0, 0, "Pedra Solta", {"pedras": 5}],
	[["leopardo"], 8, 5, 6, 0, 0, "Pegadas de Gato"],
	[["abutre", "abutre", "cabra"], 8, 5, 0, 0, 0, "Desfiladeiro do Vento", {"pedras": 4, "vento": 1}],
	[["guarda_geada", "leopardo"], 8, 5, 7, 0, 0, "Garras e Gelo", {"pedras": 3}],
	[["dente_frio"], 8, 5, 6, 0, 42, "O Dente-Frio", {"tochas": 3}],
	# Serra: geleira e cume
	[["corvo_espectro", "urso_espectro"], 8, 5, 8, 0, 0, "Geleira", {"nevasca": 1}],
	[["espectro", "eco_sombra"], 8, 5, 6, 0, 0, "O Eco"],
	[["vigia_espectro"], 8, 5, 6, 0, 0, "O Vigia do Gelo", {"tochas": 4}],
	[["eco_cardo", "eco_grumo", "eco_teodor"], 8, 5, 0, 0, 0, "O Trono de Gelo", {"nevasca": 1}],
	[["sombra_final"], 8, 5, 0, 0, 0, "A Sombra"],
	# Ato 3: a estrada de casa
	[["lebre", "gaviao"], 8, 5, 0, 3, 0, "Depois da Festa"],
	[["cervo", "lebre", "lebre"], 8, 5, 0, 0, 0, "Bichos em Fuga"],
	[["lince", "gaviao"], 8, 5, 0, 0, 0, "Céu Vermelho", {"pedras": 4}],
	# Pedravale em chamas e o rastro do dragão
	[["abutre", "abutre"], 8, 5, 0, 0, 0, "Pedravale em Chamas", {"tochas": 4}],
	[["urso_caverna"], 8, 5, 0, 0, 0, "Cinzas"],
	[["cabra", "gaviao"], 8, 5, 0, 4, 0, "Rastro Queimado"],
	[["auroque"], 8, 5, 0, 0, 0, "Pasto Vazio", {"pedras": 5}],
	[["abutre", "lince"], 8, 5, 0, 0, 0, "Marcas de Garra", {"tochas": 3}],
	[["cervo", "auroque"], 8, 5, 0, 0, 0, "Vento de Brasa", {"vento": 1}],
	[["auroque_brasa"], 8, 5, 0, 0, 40, "Auroque em Brasa", {"tochas": 3}],
	# Colinas goblins: a menina
	[["goblin_cavador", "goblin_cavador"], 8, 5, 0, 0, 0, "A Menina na Estrada"],
	[["mastim", "goblin_guerreiro"], 8, 5, 0, 3, 0, "Pegadas Pequenas"],
	[["goblin_xama", "goblin_cavador"], 8, 5, 0, 0, 0, "Fumaça Verde", {"pedras": 4}],
	[["goblin_guerreiro", "goblin_guerreiro"], 8, 5, 0, 0, 0, "Sentinelas da Toca"],
	# Caverna goblin
	[["morcego", "goblin_cavador"], 8, 5, 0, 0, 0, "Boca da Toca", {"tochas": 3}],
	[["goblin_guerreiro", "goblin_xama"], 8, 5, 0, 0, 0, "Túnel Baixo", {"pedras": 5}],
	[["goblin_cavador", "goblin_cavador", "goblin_cavador"], 8, 5, 0, 0, 0, "Turno de Escavação", {"pedras": 6}],
	[["goblin_xama", "goblin_guerreiro"], 8, 5, 0, 0, 0, "Olhos no Escuro", {"escuro": 1, "tochas": 3}],
	[["escorpiao", "goblin_xama"], 8, 5, 0, 4, 0, "Despensa Goblin"],
	[["xama_mor"], 8, 5, 0, 0, 40, "O Fogo Verde", {"tochas": 4}],
	[["goblin_guerreiro", "goblin_cavador"], 8, 5, 0, 0, 0, "Ponte de Ossos", {"pedras": 5}],
	[["morcego", "goblin_xama"], 8, 5, 0, 0, 0, "Poço Fundo", {"escuro": 1}],
	# Salão do velho rei
	[["goblin_guerreiro", "goblin_guerreiro"], 8, 5, 0, 0, 0, "Portão de Ferro", {"tochas": 4}],
	[["goblin_xama", "goblin_xama"], 8, 5, 0, 3, 0, "Caldeirões"],
	[["goblin_guerreiro", "goblin_xama", "goblin_cavador"], 8, 5, 0, 0, 0, "Vozes nas Celas"],
	[["goblin_cavador", "goblin_guerreiro"], 8, 5, 0, 0, 0, "Pedreira", {"pedras": 7}],
	[["mastim", "mastim", "goblin_xama"], 8, 5, 0, 0, 0, "Canil do Rei"],
	[["goblin_guerreiro", "goblin_guerreiro", "goblin_xama"], 8, 5, 0, 0, 0, "Guarda Real", {"tochas": 3}],
	[["goblin_xama", "goblin_guerreiro"], 8, 5, 0, 0, 0, "Antes do Trono", {"escuro": 1, "tochas": 4}],
	[["goblin_pai"], 8, 5, 0, 0, 44, "O Velho Rei", {"tochas": 3}],
	# Estrada da capela
	[["lebre", "cervo"], 8, 5, 0, 4, 0, "Estrada Aberta"],
	[["gaviao", "lince"], 8, 5, 0, 0, 0, "Rumo a Solstício", {"vento": 1}],
	[["urso_caverna", "cabra"], 8, 5, 0, 0, 0, "Marcas de Fogo", {"pedras": 4}],
	[["batedor_mina", "batedor_mina"], 8, 5, 0, 0, 0, "Botas na Lama"],
	[["batedor_mina", "arqueiro_mina"], 8, 5, 0, 0, 0, "A Capela Ferida"],
	# O rastro dos cavalos
	[["armadilheiro_mina", "batedor_mina"], 8, 5, 0, 3, 0, "Rastro dos Cavalos"],
	[["arqueiro_mina", "arqueiro_mina"], 8, 5, 0, 0, 0, "Emboscada na Mata"],
	[["brutamontes_mina", "batedor_mina"], 8, 5, 0, 0, 0, "Acampamento Frio", {"tochas": 3}],
	[["armadilheiro_mina", "arqueiro_mina"], 8, 5, 0, 0, 0, "Trilha da Pedreira", {"pedras": 5}],
	[["brutamontes_mina", "arqueiro_mina"], 8, 5, 0, 0, 42, "Dois Contra Dois", {"duo": 1}],
	# A mina velha: o cavalo ilumina dois terços do tabuleiro
	[["batedor_mina", "armadilheiro_mina"], 8, 5, 0, 0, 0, "Entrada da Mina", {"escuro": 3}],
	[["brutamontes_mina"], 8, 5, 0, 0, 0, "Trilhos Velhos", {"escuro": 3, "pedras": 4}],
	[["arqueiro_mina", "batedor_mina"], 8, 5, 0, 0, 0, "Primeiros Esporos", {"escuro": 3, "esporos": 4}],
	[["batedor_mina", "armadilheiro_mina"], 8, 5, 0, 0, 0, "Vagonetes", {"escuro": 3, "duo": 1}],
	[["brutamontes_mina", "arqueiro_mina"], 8, 5, 0, 0, 0, "Escoras Podres", {"escuro": 3, "esporos": 5}],
	[["batedor_fungo", "batedor_fungo"], 8, 5, 0, 0, 0, "Tosse no Escuro", {"escuro": 3, "esporos": 6}],
	# O fundo da mina
	[["batedor_fungo", "arqueiro_fungo"], 8, 5, 0, 0, 0, "Jardim Roxo", {"escuro": 3, "esporos": 6, "duo": 1}],
	[["brutamontes_fungo"], 8, 5, 0, 0, 0, "O Capataz", {"escuro": 3, "esporos": 8}],
	[["brutamontes_fungo", "arqueiro_fungo"], 8, 5, 0, 0, 0, "Antes do Tesouro", {"escuro": 3, "esporos": 8, "duo": 1}],
	[["coracao_fungico"], 8, 5, 0, 0, 50, "Coração Fúngico", {"esporos": 6}],
]

# tiers: material pedido a cada faixa de 3 níveis. Os itens feitos na Oficina (cat "craft")
# reaproveitam materiais antigos: palha → corda → corda reforçada → corda de arqueiro.
const UPGRADES := [
	{"id": "arco", "name": "Arco de Teixo", "desc": "Cada Flecha causa +15% de dano.", "icon": 0, "max": 20, "base": 30, "tiers": ["palha", "corda", "corda_ref", "corda_arq"]},
	{"id": "escudo", "name": "Escudo de Couro", "desc": "Cada Escudo bloqueia +20%.", "icon": 1, "max": 20, "base": 28, "tiers": ["palha", "pelagem", "couro_cur", "presa"]},
	{"id": "ervas", "name": "Bolsa de Ervas", "desc": "Cada Erva cura +20%.", "icon": 2, "max": 20, "base": 26, "tiers": ["palha", "pelagem", "bolota", "manta"]},
	{"id": "vigor", "name": "Gibão de Vigia", "desc": "+12 de saúde máxima.", "icon": 5, "max": 20, "base": 45, "tiers": ["pelagem", "couro", "manta", "presa"]},
	{"id": "aljava", "name": "Aljava Encantada", "desc": "Disparo Certeiro: carga +6% e dano +12%.", "icon": 3, "max": 20, "base": 40, "tiers": ["palha", "penas", "couro_cur", "corda_arq"]},
	{"id": "pontas", "name": "Pontas Afiadas", "desc": "Peças de especiais e combos valem +12%.", "icon": 6, "max": 20, "base": 50, "tiers": ["pelagem", "bolota", "penas", "presa"]},
]

# A Vila ensina cada peça até o nível 5; os treinadores de Alcor levam até o 10.
const VILA_MAX := 5
const VILA_TETO := 7        # 0.12: Pedravale ensina até o 7 (com ferro), Alcor segue depois
## Quanto cada lugar ensina, pela fase liberada (a espera entre a Vila e Alcor ficou curta).
const UPG_CAPS := [[1, 5], [21, 6], [28, 7], [36, 10], [56, 12], [71, 15], [101, 16], [106, 17], [112, 18], [121, 19], [131, 20]]
# Nível de Arch: 100 de experiência por nível. A Vila forma até o 30; Alcor, até o 50.
const XP_LEVEL := 100
const XP_WIN := 100          # primeira vitória na fase
const XP_AGAIN := 25         # fase repetida
const LEVEL_CAP_VILA := 30
const LEVEL_CAP := 50
const LEVEL_CAP_ATO2 := 100   # a parede de Teodor abre a árvore e o teto vai a 100
const LEVEL_CAP_ATO3 := 150

# Forja de Brígida (Alcor): arcos e capas. Só um de cada fica em uso.
const GEAR := [
	{"id": "arco_longo", "slot": "arco", "name": "Arco Longo", "desc": "Peças especiais e combos causam +20%.", "cost": {"coins": 700, "ferro": 10, "corda_ref": 2}},
	{"id": "arco_leve", "slot": "arco", "name": "Arco Leve", "desc": "Cada Pena carrega o arco 20% mais rápido.", "cost": {"coins": 700, "ferro": 6, "penas": 16}},
	{"id": "arco_osso", "slot": "arco", "name": "Arco de Osso", "desc": "+25% de dano contra chefes.", "cost": {"coins": 1100, "ferro": 12, "presa": 14, "concha": 4}},
	{"id": "capa_musgo", "slot": "capa", "name": "Capa de Musgo", "desc": "Acertar o toque de defesa cura 5% da saúde.", "cost": {"coins": 600, "couro_cur": 2, "erva_lua": 2}},
	{"id": "capa_cinza", "slot": "capa", "name": "Capa Cinzenta", "desc": "Começa toda fase com 20 de escudo.", "cost": {"coins": 600, "couro_cur": 2, "manta": 2}},
	{"id": "capa_mar", "slot": "capa", "name": "Capa do Mar", "desc": "Recebe 10% menos de dano.", "cost": {"coins": 1000, "manta": 2, "concha": 8}},
	{"id": "arco_cristal", "slot": "arco", "name": "Arco de Cristal", "desc": "Efeitos dos elementos +30%.", "cost": {"coins": 2400, "cristal": 10, "seda": 8, "chifre": 6}, "req": 66},
	{"id": "capa_neve", "slot": "capa", "name": "Capa de Neve", "desc": "Recebe 15% menos de dano de bichos de geada e espectros.", "cost": {"coins": 2600, "gelo_eterno": 12, "pena_aguia": 8, "manta": 3}, "req": 76},
]

# O segundo poder, ensinado por Íris em Alcor.
const POWERS := {
	"mira": {"name": "Disparo Certeiro", "desc": "Uma flecha de dano máximo.", "icon": "it_b_perf"},
	"corda": {"name": "Flecha de Corda", "desc": "60% do dano, mas prende o inimigo: ele ataca 2 turnos depois e perde a investida.", "icon": "ui_corda"},
	"solar": {"name": "Flecha Solar", "desc": "A luz do amuleto: 80% do dano, dobro contra espectros. Quebra a guarda e clareia o escuro.", "icon": "ui_solar"},
}

# O filhote do Lobo Alfa. Cada estágio pede itens e muda o que ele faz nas batalhas difíceis (a cada 10 fases).
## O lobo entra em todas as lutas depois de curado. Juntar Patas enche a barra dele; cheia, toque no botão
## do lobo e ele morde (dano = dmg x Disparo Certeiro).
const PET := [
	{"name": "Filhote", "look": "filhote", "scale": 0.92, "every": 3, "dmg": 0.4, "desc": "Junte Patas e ele morde o inimigo.",
		"cost": {"coins": 500, "erva_lua": 8, "mel": 4}},
	{"name": "Lobo Jovem", "look": "lobinho", "scale": 0.86, "every": 3, "dmg": 0.5, "desc": "Morde mais forte e assusta: o inimigo ataca 1 turno depois.",
		"cost": {"coins": 900, "presa": 10, "mel": 5, "ferro": 6}},
	{"name": "Lobo Guardião", "look": "lobinho", "scale": 1.0, "every": 2, "dmg": 0.6, "desc": "Depois de morder, volta e protege: Arch ganha escudo de 15% da saúde.",
		"cost": {"coins": 1600, "presa": 16, "erva_lua": 6, "concha": 10}},
	{"name": "Lobo do Eco", "look": "lobinho", "scale": 1.08, "every": 2, "dmg": 0.68, "req": 66, "desc": "A mordida marca o inimigo: ele recebe 15% mais dano por 2 jogadas.",
		"cost": {"coins": 2600, "presa": 18, "seda": 10, "fungo": 10}},
	{"name": "Lobo da Serra", "look": "lobinho", "scale": 1.16, "every": 2, "dmg": 0.75, "req": 86, "desc": "A mordida quebra guarda, couraça e esquiva. E ele aprende três posturas: Ofensiva, Defensiva e Elemental.",
		"cost": {"coins": 3600, "presa": 24, "gelo_eterno": 12, "chifre": 10}},
]

## O Lobo da Serra luta em uma destas posturas (troca livre, fora da luta).
const PET_ESCUDO := 0.15      # Lobo Guardião: escudo dado a Arch a cada mordida (parte da saúde)
const BOTE := 0.25            # conjunto 2x2 de Flechas ou Patas: parte da mordida
const TIPO_AT := 66           # a partir daqui a luta mostra se o golpe é físico ou mágico
## Vitórias sem festa: Teodor descansa (70), o tio revela quem é (75), e na véspera do fim ninguém ri (99).
const SEM_FESTA := [70, 75, 99]
## Quem não foge no fim da luta, e o que aparece no lugar de "Expulso!".
const FIM_TXT := {35: "Basta!", 70: "Em paz", 75: "Basta!"}
const POSTURA_AT := 5         # estágio do lobo que libera
const POSTURAS := {
	"ofensiva": {"name": "Ofensiva", "icon": "ui_post_ofensiva", "desc": "A mordida causa 25% mais dano."},
	"defensiva": {"name": "Defensiva", "icon": "ui_post_defensiva", "desc": "Arch recebe 10% menos dano mágico."},
	"elemental": {"name": "Elemental", "icon": "ui_post_elemental", "desc": "Fogo, Gelo e Raio causam 5% mais dano."},
}

## Árvore do Despertar: 1 ponto a cada 100 fases. Só o primeiro ícone existe; os outros aparecem trancados.
const AWAKE := [
	{"id": "despertar", "at": 100, "name": "Despertar", "icon": "ui_despertar", "desc": "A barra dourada enche conforme Arch perde saúde. Cheia, toque nela: por 3 jogadas, ele causa o dobro de dano e leva o dobro de dano."},
	{"id": "", "at": 200}, {"id": "", "at": 300}, {"id": "", "at": 400}, {"id": "", "at": 500},
]
# ---------- o Cavaleiro (Ato 3) ----------

## Duas maneiras de lutar, trocadas na janela da fase ou na Igreja. pec = peça cinza (parte da Flecha e do Escudo);
## p1 = poder de 1 círculo (parte do Disparo Certeiro e da saúde máxima em escudo).
const CAV_ARMAS := {
	"maca": {"name": "Maça e escudo", "icon": "eq_maca", "desc": "Mais escudo. O golpe de 1 círculo quebra guardas e couraças.", "pec_dano": 0.42, "pec_escudo": 0.70, "p1_dano": 0.55, "p1_escudo": 0.10},
	"espada": {"name": "Espada de duas mãos", "icon": "eq_espadao", "desc": "Mais dano. O golpe de 1 círculo acerta também o segundo inimigo.", "pec_dano": 0.68, "pec_escudo": 0.42, "p1_dano": 0.90, "p1_escudo": 0.055},
}
const CAV_MAX := 10
const CAV_PECAS := [
	{"id": "maca", "name": "Maça do Sol", "icon": "eq_maca", "desc": "+7% de dano com a maça."},
	{"id": "espadao", "name": "Espadão da Vigília", "icon": "eq_espadao", "desc": "+7% de dano com a espada."},
	{"id": "torre", "name": "Escudo de Torre", "icon": "eq_torre", "desc": "+7% em todo escudo que o Cavaleiro dá."},
	{"id": "armadura", "name": "Armadura do Clero", "icon": "eq_armadura", "desc": "+10 de saúde máxima para o grupo nas lutas com ele."},
]
## Aprimoramentos do cavalo: só efeitos passivos. Os trancados chegam com a história.
const CAVALO := [
	{"id": "galope", "name": "Galope Abençoado", "icon": "eq_galope", "max": 5, "desc": "O dano e o escudo do Cavaleiro aumentam."},
	{"id": "", "at": 200, "icon": "eq_ferradura"}, {"id": "", "at": 250, "icon": "eq_ferradura"},
]
const BENCAO_JOGADAS := 2      # oração: jogadas sem sofrer dano
const BENCAO_DANO := 1.10

const DESP_JOGADAS := 3
const DESP_MULT := 2.0
const DESP_PERDA := 0.7      # saúde perdida na luta (parte da máxima) que enche a barra

## Loja de materiais: [preço de venda, preço de compra, estoque por dia].
const LOJA_AT := 21
const LOJA_COMUM := [5, 20, 8]
const LOJA_MEDIO := [10, 40, 6]
const LOJA_ATO2 := [20, 80, 4]
const LOJA_CLASSE := {"palha": 0, "pelagem": 0, "penas": 0, "couro": 0, "bolota": 0, "presa": 1, "la": 1, "ferro": 1, "mel": 1, "erva_lua": 1, "concha": 1}

## Árvore de habilidades (Flechas Elementais): 1 ponto a cada 10 níveis de Arch, +1 na fase 99.
## Cada grau: 1 ponto + moedas + essência do elemento. 0.14: três ramos de 5 graus; o Veneno saiu.
const TREE_MAX := 5
const TREE := {
	"fogo": {"name": "Fogo", "desc": "Cada jogada com 3 Flechas ou mais deixa uma brasa no inimigo. As brasas queimam a cada jogada; o poder do arco explode todas de uma vez.", "cor": Color("ff7a2a")},
	"gelo": {"name": "Gelo", "desc": "Cada jogada com 3 Flechas ou mais deixa geada no inimigo. Cheia, ela o congela; o poder do arco estilhaça o que já juntou.", "cor": Color("8fd8ff")},
	"raio": {"name": "Raio", "desc": "Combos de x3 ou mais soltam raios. Cada jogada com 3 Flechas ou mais carrega o inimigo; o poder do arco descarrega tudo.", "cor": Color("ffe85a")},
}
const TREE_ORDER := ["fogo", "gelo", "raio"]
## 0.14: o poder do arco consome as cargas de cada elemento, e o efeito depende do poder. Um elemento não reage com outro.
const REACOES := {
	"fogo": {
		"mira": {"name": "Explosão de Brasa", "desc": "As brasas explodem juntas."},
		"corda": {"name": "Laço em Chamas", "desc": "O fogo sobe pela corda e queima por 3 jogadas."},
		"solar": {"name": "Sol de Brasa", "desc": "O calor explode e cura Arch."},
	},
	"gelo": {
		"mira": {"name": "Estilhaço", "desc": "O gelo se parte e quebra a guarda."},
		"corda": {"name": "Prisão de Gelo", "desc": "O inimigo fica preso por mais 1 turno."},
		"solar": {"name": "Orvalho", "desc": "O gelo derrete e vira escudo para Arch."},
	},
	"raio": {
		"mira": {"name": "Trovão", "desc": "Um raio enorme cai com toda a carga."},
		"corda": {"name": "Corda Elétrica", "desc": "A carga volta pela corda e recarrega o arco."},
		"solar": {"name": "Tempestade", "desc": "Raios caem no tabuleiro e criam Perfurantes."},
	},
}
## Com o Despertar ativo e DESP_CARGAS ou mais cargas do elemento, a reação vira outro golpe (desperto.gd):
## dano x1,5 e mais 10% por carga acima de 3. Três elementos fortes no mesmo tiro: Convergência.
const DESP_CARGAS := 3
const DESPERTOS := {
	"fogo": {
		"mira": {"name": "Fênix", "desc": "Uma ave de fogo atravessa o inimigo e cura Arch."},
		"corda": {"name": "Ciclone de Fogo", "desc": "O laço vira um redemoinho e queima por 4 jogadas."},
		"solar": {"name": "Supernova", "desc": "O sol explode do tamanho da tela e deixa 2 brasas acesas."},
	},
	"gelo": {
		"mira": {"name": "Zero Absoluto", "desc": "Tudo congela: o inimigo perde 2 turnos."},
		"corda": {"name": "Cárcere Glacial", "desc": "O inimigo perde 2 turnos e recebe 15% a mais por 2 jogadas."},
		"solar": {"name": "Aurora", "desc": "Um escudo enorme cobre Arch e limpa o veneno."},
	},
	"raio": {
		"mira": {"name": "Ira do Céu", "desc": "Raios em sequência, cada um mais forte."},
		"corda": {"name": "Rede Elétrica", "desc": "A carga volta inteira e recarrega 60% do arco."},
		"solar": {"name": "Juízo do Sol", "desc": "Colunas de luz criam 4 Perfurantes no tabuleiro."},
	},
}
const TREE_RESPEC_SECS := 3600

## Combinações raras: o nome só aparece depois de descoberta.
const SECRETS := {
	"rosa": {"name": "Rosa dos Ventos", "how": "3 flechas especiais encostadas", "rew": {"coins": 300, "pena_aguia": 2}},
	"tempestade": {"name": "Tempestade Celeste", "how": "4 ou mais flechas especiais encostadas", "rew": {"coins": 600, "cristal": 3}},
	"terremoto": {"name": "Terremoto", "how": "3 Explosivas encostadas", "rew": {"coins": 400, "ferro": 4}},
	"erupcao": {"name": "Erupção", "how": "4 ou mais Explosivas encostadas", "rew": {"coins": 700, "brasa": 3}},
	"aurora": {"name": "Aurora", "how": "Duas peças de cores juntas", "rew": {"coins": 800, "gelo_eterno": 3}},
	"chuva": {"name": "Chuva de Flechas", "how": "Peça de cores com uma flecha especial", "rew": {"coins": 350, "b_perf": 2}},
	"constelacao": {"name": "Constelação", "how": "Peça de cores com uma Explosiva", "rew": {"coins": 450, "b_capa": 2}},
	"furia": {"name": "Fúria do Vigia", "how": "Flechas especiais e Explosivas, 3 ou mais, encostadas", "rew": {"coins": 500, "presa": 4}},
}
const SECRET_ORDER := ["rosa", "tempestade", "terremoto", "erupcao", "chuva", "constelacao", "furia", "aurora"]

## Recompensa diária: um calendário de 7 dias que avança a cada dia em que o jogador entra (não zera).
const DAILY_AT := 4          # aparece a partir da fase liberada 4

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
var secrets := {}             # combinações raras descobertas: id -> vezes
var tree := {}                # árvore de habilidades: elemento -> grau (0..4)
var tree_lock := 0            # hora (unix) em que os pontos voltam depois de refazer a árvore
var awake := {}               # árvore do Despertar: id -> 1
var postura := "ofensiva"     # Lobo da Serra: ofensiva, defensiva ou elemental
var cav := {}                  # peças do Cavaleiro e do cavalo: id -> nível (1 = como veio)
var skins := {}                # aparências ganhas: "cavalo_natal" -> 1
var guilda := {}             # a guilda de heróis (regras em guilda.gd)
var pecas_guilda: Array = []  # luta da guilda: peça do tipo k = coluna do atlas peca_guilda (vazio = peças de sempre)
var cores_guilda: Array = []
var skin_cavalo := ""          # "" = a de sempre, ou "natal"
var cav_arma := "maca"         # "maca" ou "espada"
var loss_row := {}            # derrotas seguidas em cada fase (zera ao vencer)
var shop_day := ""            # dia do estoque da loja
var shop_out := {}            # quanto já foi comprado hoje: material -> unidades
var daily_i := 0              # dias de recompensa já pegos (o calendário mostra daily_i % 7)
var daily_last := ""          # data da última recompensa diária
var chest_pity := 0           # baús seguidos sem ouro (o 10º é ouro garantido)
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
			"tochas": int(extra.get("tochas", 0)), "cipos": int(extra.get("cipos", extra.get("esporos", 0))),
			"pedras": int(extra.get("pedras", 0)), "escuro": int(extra.get("escuro", 0)), "nevasca": int(extra.get("nevasca", 0)), "vento": int(extra.get("vento", 0)),
			"duo": int(extra.get("duo", 0)) > 0, "esporos": int(extra.get("esporos", 0)),
			"n": i + 1, "enemies": r[0], "size": r[1], "kinds": kinds, "ice": r[3],
			"collect": r[4], "moves": r[5], "hard": int(r[5]) > 0, "title": r[6],
			"medium": MEDIUM_STAGES.has(i + 1),
		})


func stage(n: int) -> Dictionary:
	return stages[clampi(n, 1, stages.size()) - 1]


## Tipos de peça da luta: com o lobo junto, entra a Pata.
func stage_kinds(n: int) -> Array:
	var k: Array = (stage(n)["kinds"] as Array).duplicate()
	if cav_fights(n):
		# sempre cinco peças: saem Escudo e Moeda, entra a do Cavaleiro (sem o lobo, a Moeda fica)
		k = [0, 2, 3, CAVALEIRO] if pet_fights(n) else [0, 2, 3, 4, CAVALEIRO]
	if pet_fights(n) and not k.has(PATA):
		k.append(PATA)
	return k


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
## Acerto fino do Ato 3 (medido com o robô): fases da mina que caíam depressa demais, e as quatro primeiras mais mansas.
const HP_ATO3 := {101: 0.82, 102: 0.74, 103: 0.95, 135: 1.40, 136: 1.25, 137: 1.60, 138: 1.35, 139: 1.35, 140: 1.40, 141: 1.55, 142: 1.95, 143: 1.55, 144: 1.70, 145: 1.60, 146: 1.40, 147: 1.45, 148: 1.60, 149: 1.65, 150: 1.35}


func hp_curve(n: int) -> float:
	var k := 0.03 * (mini(n, 20) - 1) + 0.012 * clampi(n - 20, 0, 15) + 0.036 * clampi(n - 35, 0, 15) + 0.0418 * clampi(n - 50, 0, 20) + 0.058 * clampi(n - 70, 0, 30) + 0.034 * clampi(n - 100, 0, 34) + 0.30 * clampi(n - 134, 0, 12) + 0.12 * maxi(0, n - 146) + (5.6 if n >= CAV_AT else 0.0)
	return 1.0 + k


func enemy_stats(id: String, n: int) -> Dictionary:
	var e: Dictionary = ENEMIES[id].duplicate(true)
	e["id"] = id
	var hp_mult := MEDIUM_HP if MEDIUM_STAGES.has(n) else 1.0
	e["hp"] = roundf(float(e.hp) * hp_curve(n) * hp_mult * float(HP_ATO3.get(n, 1.0)))
	e["atk"] = roundf(float(e.atk) * (1.0 + 0.02 * (mini(n, 20) - 1) + 0.012 * clampi(n - 20, 0, 30) + 0.005 * clampi(n - 50, 0, 50) + 0.011 * maxi(0, n - 106) + (1.45 if n >= CAV_AT else 0.0) + (0.75 if n > CAV_AT else 0.0) + (0.55 if n >= CAV_AT + 5 else 0.0) - (0.65 if n == 150 else 0.0) - (0.28 if n > 100 and n < 105 else 0.0)) * (1.0 if n <= 38 else (0.83 if n <= 44 else (0.73 if n <= 70 else 1.04))))
	e["hp_cur"] = e.hp
	# estado da habilidade (por inimigo, zera a cada novo inimigo)
	e["ab_n"] = 0
	e["dodge"] = 0
	e["fury"] = 0
	e["phase2"] = false
	# guarda alta: porta, escudo ou casca que segura metade do dano até quebrar
	e["guard"] = roundf(float(e.hp) * 0.3) if str(e.get("ability", "")) in ["guarda", "vigia"] else 0.0
	if e.has("couraca"):
		e["couraca0"] = true        # já nasce com couraça
	e["couraca"] = int(e.get("couraca", 0))
	e["phase2"] = bool(e.get("ja", false))
	return e


# ---------- ouro das fases (0.14: mais ouro no caminho, menos itens parados na bolsa) ----------

## Com o Cavaleiro não há mais peças de Moeda: o que elas davam entra no prêmio.
## Prêmio da vitória. A primeira vitória vale mais: quem só avança tem de conseguir melhorar.
## Até a 30 quase nada muda (lá falta palha, não ouro); da 31 em diante o prêmio cresce com o preço das aulas.
func ouro_fase(n: int, primeira: bool) -> int:
	return 8 + 2 * n + n * n / 100 + ((16 + n + 5 * maxi(0, n - 30)) if primeira else 0) + (140 if n >= CAV_AT else 0)


## Moedas que um inimigo solta ao cair.
func ouro_inimigo(n: int, chefe: bool) -> int:
	return (16 + n) if chefe else (8 + n / 5)


## Quanto vale cada peça de Moeda juntada.
func ouro_peca(n: int) -> float:
	return 1.0 + 0.02 * maxi(0, n - 10)


## Toda fase rende palha; da 6 em diante, o dobro (as cordas pedem cada vez mais).
func palha_da_fase(n: int) -> int:
	return 1 if n < 6 else 2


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
		var ex: Dictionary = e.get("extra", {})
		for k in ex:
			out[k] = int(out.get(k, 0)) + int(ex[k])
	out["palha"] = int(out.get("palha", 0)) + palha_da_fase(n)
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


func upgrade_cost(u: Dictionary, em := -1) -> Dictionary:
	var lvl := upg(u.id) if em < 0 else em
	var c := {"coins": int(round(float(u.base) * pow(1.42, lvl)))}
	var tiers: Array = u.tiers
	var t := mini(floori(lvl / 3.0), tiers.size() - 1)
	c[tiers[t]] = _tier_amount(tiers[t], mini(5, 1 + floori(lvl / 2.0)))
	if t > 0:
		c[tiers[t - 1]] = int(c.get(tiers[t - 1], 0)) + _tier_amount(tiers[t - 1], mini(4, 1 + floori(lvl / 3.0)))
	if lvl >= VILA_MAX:
		# aulas de Alcor: preço mais calmo que a curva da Vila, mais ferro e, no fim, conchas
		c["coins"] = int(round(float(u.base) * pow(1.42, VILA_MAX) * pow(1.24, lvl - VILA_MAX) / 5.0)) * 5
		c["ferro"] = 2 + (lvl - VILA_MAX)
		if lvl >= 8:
			c["concha"] = 2 + (lvl - 8) * 2
			c.erase(tiers[t - 1])
		if lvl >= 10:
			c.erase("concha")
			c["ferro"] = 3 + (lvl - 10)
			# do 11 em diante, materiais do Ato 2 na ordem em que aparecem (caverna, volta, serra)
			c[["seda", "fungo", "gelo_eterno", "chifre", "pena_aguia"][mini(lvl - 10, 4)]] = 3 + (lvl - 10) * 2
		if lvl >= 15:
			# Ato 3: couro, ferro e presa da terra dos goblins
			c.erase("pena_aguia")
			c["ferro"] = 6 + (lvl - 15)
			c["couro"] = 5 + (lvl - 15)
	return c


## Até que nível a peça pode subir agora (a Vila para no 5; em Alcor vai até o 10).
func upg_cap() -> int:
	var cap := VILA_MAX
	for r in UPG_CAPS:
		if unlocked >= int(r[0]) or act_done:
			cap = int(r[1])
	return cap


## Até onde a Vila ensina agora (nunca acima do teto das fases).
func vila_teto() -> int:
	return mini(upg_cap(), VILA_TETO)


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
	if unlocked > 100:
		return LEVEL_CAP_ATO3
	if unlocked >= ARVORE_AT:
		return LEVEL_CAP_ATO2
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
	if power == "solar" and unlocked < SOLAR_AT:
		return "mira"
	return power if unlocked >= 37 and POWERS.has(power) else "mira"


func powers_open() -> Array:
	var out := ["mira"]
	if unlocked >= 37:
		out.append("corda")
	if unlocked >= SOLAR_AT:
		out.append("solar")
	return out


## Próximo estágio do lobo (vazio = já é Guardião).
func pet_next() -> Dictionary:
	return PET[pet] if pet < PET.size() else {}


func pet_up() -> bool:
	var d := pet_next()
	if d.is_empty() or not alcor() or unlocked < int(d.get("req", 0)) or not can_afford(d["cost"]):
		return false
	_pay(d["cost"])
	pet += 1
	save_game()
	data_changed.emit()
	return true


## Curado, o lobo entra em todas as lutas (menos contra o próprio pai, na 20).
func pet_fights(n: int) -> bool:
	return pet > 0 and n != 20


# ---------- Cavaleiro ----------

## Da 105 em diante a Vila é um bairro dentro de Alcor (as construções e os bônus são os mesmos).
func bairro() -> bool:
	return unlocked >= BAIRRO_AT


func cav_fights(n: int) -> bool:
	return n >= CAV_AT


## Desenho do cavalo com a aparência escolhida.
func cavalo_look() -> String:
	return "cavalo_" + skin_cavalo if skin_cavalo != "" else "cavalo"


func cav_aberto() -> bool:
	return unlocked >= CAV_AT


## Nível de uma peça dele (vem com tudo no 1).
func cav_lv(id: String) -> int:
	return clampi(int(cav.get(id, 1)), 1, CAV_MAX)


func cav_max(id: String) -> int:
	return 5 if id == "galope" else CAV_MAX


## O cavalo aumenta o dano e o escudo do Cavaleiro.
func galope(lv := -1) -> float:
	return 0.10 + 0.02 * ((cav_lv("galope") if lv < 0 else lv) - 1)


func _cav_a(k: String) -> float:
	return float(CAV_ARMAS[cav_arma][k])


func cav_dano_mult() -> float:
	return (1.0 + 0.07 * (cav_lv("maca" if cav_arma == "maca" else "espadao") - 1)) * (1.0 + galope())


func cav_escudo_mult() -> float:
	return (1.0 + 0.07 * (cav_lv("torre") - 1)) * (1.0 + galope())


## Cada peça cinza: dano, escudo (o Escudo de Couro de Arch continua valendo aqui) e carga do círculo.
func cav_pec_dano() -> float:
	return arrow_dmg() * _cav_a("pec_dano") * cav_dano_mult()


func cav_pec_escudo() -> float:
	return shield_val() * _cav_a("pec_escudo") * cav_escudo_mult()


func cav_carga() -> float:
	return 0.044


## Poder de 1 círculo.
func cav_p1_dano() -> float:
	return skill_dmg() * _cav_a("p1_dano") * cav_dano_mult()


func cav_p1_escudo() -> float:
	return max_hp() * _cav_a("p1_escudo") * cav_escudo_mult() * (1.0 + 0.01 * upg("escudo"))


func cav_cost(id: String, lv := -1) -> Dictionary:
	var l := cav_lv(id) if lv < 0 else lv
	if id == "galope":
		return {"coins": 900 + 500 * (l - 1), "joia": 4 + 2 * l, "couro": 6 + 2 * l}
	return {"coins": int(round(420.0 * pow(1.22, l - 1) / 10.0)) * 10, "joia": 1 + l / 2, "ferro": 3 + l}


func cav_up(id: String) -> bool:
	if not cav_aberto() or cav_lv(id) >= cav_max(id) or not can_afford(cav_cost(id)):
		return false
	_pay(cav_cost(id))
	cav[id] = cav_lv(id) + 1
	save_game()
	data_changed.emit()
	return true


func postura_ativa() -> String:
	return postura if pet >= POSTURA_AT else ""


func _pay(cost: Dictionary) -> void:
	for k in cost:
		if k == "coins":
			coins -= int(cost[k])
		else:
			mats[k] = mat(k) - int(cost[k])


func max_hp() -> float:
	return 100.0 + (hero_level() - 1) + 12.0 * upg("vigor") + (10.0 if bld("curral") >= 2 else 0.0) + (10.0 * (cav_lv("armadura") - 1) if cav_aberto() else 0.0)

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
	return 1.0 + 0.12 * upg("pontas") + (0.2 if wears("arco_longo") else 0.0) + 0.05 * tree_rank("raio")


## Carga da barra do lobo por Pata (a barra enche em ~16 Patas).
func paw_charge() -> float:
	return 0.09 * (1.0 + 0.07 * maxi(0, pet - 1))


# ---------- árvore de habilidades ----------

func tree_open() -> bool:
	return unlocked >= ARVORE_AT or act_done


func tree_rank(el: String) -> int:
	return int(tree.get(el, 0))


func tree_points() -> int:
	if not tree_open():
		return 0
	return hero_level() / 10 + (1 if (unlocked >= PONTO_99 or stage_stars(99) > 0) else 0)


func tree_spent() -> int:
	var n := 0
	for el in TREE_ORDER:
		n += tree_rank(el)
	return n


func tree_free() -> int:
	if tree_lock > _now():
		return 0
	return maxi(0, tree_points() - tree_spent())


func tree_cost(el: String) -> Dictionary:
	var r := tree_rank(el)
	return {"coins": 600 + 450 * r, ESSENCIA[el]: 2 + 2 * r}


func tree_up(el: String) -> bool:
	if not TREE.has(el) or tree_rank(el) >= TREE_MAX or tree_free() <= 0 or not can_afford(tree_cost(el)):
		return false
	_pay(tree_cost(el))
	tree[el] = tree_rank(el) + 1
	save_game()
	data_changed.emit()
	return true


# --- o que cada grau vale (a batalha e a tela da árvore usam os mesmos números)

## Quantas cargas cabem no inimigo.
func carga_max(el: String, r := -1) -> int:
	if r < 0:
		r = tree_rank(el)
	return (geada_cheia(r) if el == "gelo" else 2 + r) if r > 0 else 0


## Queimadura por brasa, a cada jogada.
func brasa_dmg(r := -1) -> float:
	if r < 0:
		r = tree_rank("fogo")
	return arrow_dmg() * (0.6 + 0.25 * r) if r > 0 else 0.0


## Geada necessária para congelar.
func geada_cheia(r := -1) -> int:
	if r < 0:
		r = tree_rank("gelo")
	return [6, 6, 5, 5, 4, 4][clampi(r, 0, 5)]


## Turnos que o inimigo perde ao congelar.
func gelo_turnos(r := -1) -> int:
	if r < 0:
		r = tree_rank("gelo")
	return 2 if r >= 5 else 1


## Raio de um combo x3 (cresce com o combo).
func raio_dmg(combo: int, r := -1) -> float:
	if r < 0:
		r = tree_rank("raio")
	return arrow_dmg() * combo * (0.5 + 0.35 * r) if r > 0 else 0.0


## Dano de cada carga quando o poder do arco consome todas (Disparo Certeiro; os outros poderes trocam dano por efeito).
func reacao_dmg(el: String, r := -1) -> float:
	if r < 0:
		r = tree_rank(el)
	if r <= 0:
		return 0.0
	return arrow_dmg() * {"fogo": 3.5, "gelo": 4.0, "raio": 4.5}[el] * (1.0 + 0.12 * (r - 1))


## Linhas da tela da árvore: [texto, valor] no grau r (0 = ainda não aprendeu).
func tree_info(el: String, r: int) -> Array:
	var q := func(v: float) -> String: return str(int(round(v)))
	match el:
		"fogo":
			return [["Brasas no inimigo", tr("até %d") % carga_max(el, r) if r > 0 else "0"], ["Dano de cada brasa por jogada", q.call(brasa_dmg(r))], ["Explosão com o arco, por brasa", q.call(reacao_dmg(el, r))]]
		"gelo":
			return [["Geada para congelar", str(geada_cheia(r)) if r > 0 else "0"], ["Turnos que ele perde", "+%d" % gelo_turnos(r) if r > 0 else "0"], ["Estilhaço com o arco, por geada", q.call(reacao_dmg(el, r))]]
	return [["Raio de um combo x3", q.call(raio_dmg(3, r))], ["Cargas no inimigo", tr("até %d") % carga_max(el, r) if r > 0 else "0"], ["Trovão com o arco, por carga", q.call(reacao_dmg(el, r))], ["Dano das peças especiais", "+%d%%" % (5 * r)]]


func tree_respec_cost() -> int:
	return 800 + 250 * tree_spent()


## Refazer: devolve os pontos (não as moedas nem as essências), que só voltam depois de 1 hora.
func tree_respec() -> bool:
	if tree_spent() == 0 or coins < tree_respec_cost():
		return false
	coins -= tree_respec_cost()
	tree = {}
	tree_lock = _now() + TREE_RESPEC_SECS
	save_game()
	data_changed.emit()
	return true


# ---------- árvore do Despertar ----------

## Pontos: 1 por marco de 100 fases vencido.
func awake_points() -> int:
	var n := 0
	for k in range(100, stages.size() + 1, 100):
		if stage_stars(k) > 0:
			n += 1
	return n


func awake_free() -> int:
	return maxi(0, awake_points() - awake.size())


func awake_up(id: String) -> bool:
	if awake.has(id) or awake_free() <= 0:
		return false
	for a in AWAKE:
		if a["id"] == id and id != "":
			awake[id] = 1
			save_game()
			data_changed.emit()
			return true
	return false


# ---------- modo desenvolvedor ----------

## Só no APK "Android dev" ou com --dev no PC. Os arquivos da loja nem levam o painel.
func dev() -> bool:
	return (OS.has_feature("dev") or args.has("dev")) and ResourceLoader.exists("res://scripts/dev_panel.gd")


## Fraqueza (+25%) ou resistência (-25%) do inimigo ao elemento.
static func elem_mult(e: Dictionary, el: String) -> float:
	if str(e.get("fraco", "")) == el:
		return 1.25
	if str(e.get("resiste", "")) == el:
		return 0.75
	return 1.0


# ---------- combinações raras ----------

## Registra a combinação; devolve a recompensa se for a primeira vez (senão, vazio).
func secret_found(id: String) -> Dictionary:
	var first := not secrets.has(id)
	secrets[id] = int(secrets.get(id, 0)) + 1
	var rew: Dictionary = {}
	if first and SECRETS.has(id):
		rew = SECRETS[id]["rew"]
		for k in rew:
			if k == "coins":
				coins += int(rew[k])
			else:
				add_mat(k, int(rew[k]))
	save_game()
	return rew


# ---------- recompensa diária ----------

func daily_ready() -> bool:
	return unlocked >= DAILY_AT and daily_last != Time.get_date_string_from_system()


## O Cavalo de Natal é só de quem jogou o teste: sai no 7º dia e, uma vez ganho, fica para sempre.
func skin_de_teste() -> bool:
	return (beta() or OS.has_feature("dev") or args.has("dev")) and not skins.has("cavalo_natal")


## O que o dia i do calendário dá (cresce com o progresso). 4º dia: ouro. 7º dia: baú bom e, no teste, o cavalo.
func daily_reward(i: int) -> Dictionary:
	var dia := i % 7
	var g := 1.0 + unlocked / 20.0
	var tem := []
	for m in ["pelagem", "couro", "presa", "ferro", "concha", "chifre", "seda", "gelo_eterno", "pena_aguia", "joia"]:
		for n in range(1, unlocked + 1):
			if stage_loot(n, 1).has(m):
				tem.append(m)
				break
	var m1: String = tem[-1] if tem.size() > 0 else "palha"
	var m2: String = tem[-2] if tem.size() > 1 else "palha"
	var q := 5 + unlocked / 10
	var q1 := 4 if m1 == "joia" else q      # joia é rara: vale por fase inteira
	var q2 := 4 if m2 == "joia" else q + 4
	match dia:
		0: return {"coins": int(140 * g), "b_cha": 1}
		1: return {m1: q1, "coins": int(100 * g)}
		2: return {"b_perf": 2, "b_capa": 1, "coins": int(80 * g)}
		3: return {"coins": int(360 * g), "selo": 15} if unlocked >= 26 else {"coins": int(520 * g)}
		4: return {m2: q2, m1: q1, "b_isca": 1} if m1 != m2 else {m1: q + 6, "b_isca": 1}
		5: return {"coins": int(220 * g), "b_perf": 2, "b_cha": 2}
	var r := {"bau": 1, "coins": int(300 * g)}
	if skin_de_teste():
		r["skin_cavalo_natal"] = 1
	return r


## Pega a recompensa do dia. "bau" = abre um Baú do Dia (pelo menos de Ouro).
func daily_take() -> Dictionary:
	if not daily_ready():
		return {}
	var rew := daily_reward(daily_i)
	daily_i += 1
	daily_last = Time.get_date_string_from_system()
	for k in rew:
		if k == "coins":
			coins += int(rew[k])
		elif k == "skin_cavalo_natal":
			skins["cavalo_natal"] = 1
			skin_cavalo = "natal"
		elif k == "selo":
			load("res://scripts/guilda.gd").ganha("selo", int(rew[k]))
		elif k != "bau":
			add_mat(k, int(rew[k]))
	save_game()
	data_changed.emit()
	return rew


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
	secrets = {}
	tree = {}
	tree_lock = 0
	daily_i = 0
	daily_last = ""
	chest_pity = 0
	awake = {}
	postura = "ofensiva"
	cav = {}
	skins = {}
	guilda = {}
	skin_cavalo = ""
	cav_arma = "maca"
	loss_row = {}
	shop_day = ""
	shop_out = {}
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
		"v": 6, "unlocked": unlocked, "stars": stars, "coins": coins, "mats": mats,
		"upgrades": upgrades, "hp": hp, "seen_story": seen_story, "best_combo": best_combo, "act_done": act_done,
		"stars_spent": stars_spent, "buildings": buildings, "counters": counters, "quests": quests,
		"quest_next": quest_next, "chests_opened": chests_opened, "streak": streak, "next_booster": next_booster,
		"wool": wool, "lives": lives, "lives_t": lives_t, "life_ads": life_ads,
		"xp": xp, "pet": pet, "gear": gear, "gear_on": gear_on, "power": power,
		"tally": tally, "days": days, "day_last": day_last,
		"secrets": secrets, "tree": tree, "tree_lock": tree_lock, "daily_i": daily_i, "daily_last": daily_last,
		"chest_pity": chest_pity, "awake": awake, "postura": postura, "loss_row": loss_row, "shop_day": shop_day, "shop_out": shop_out,
		"cav": cav, "cav_arma": cav_arma, "skins": skins, "skin_cavalo": skin_cavalo, "guilda": guilda,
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
	guilda = d["guilda"] if typeof(d.get("guilda")) == TYPE_DICTIONARY else {}     # tem listas e textos: guilda.gd confere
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
	secrets = _dict(d, "secrets")
	tree = {}
	var tr_ = _dict(d, "tree")
	for el in TREE_ORDER:
		if tr_.has(el):
			tree[el] = clampi(int(tr_[el]), 0, TREE_MAX)
	# 0.14: o Veneno saiu da árvore. Os pontos voltam sozinhos; moedas e fungos gastos também.
	var vr := clampi(int(tr_.get("veneno", 0)), 0, 4)
	for i in vr:
		coins += 600 + 450 * i
		mats["fungo"] = int(mats.get("fungo", 0)) + 3 + 3 * i
	tree_lock = maxi(0, _num(d, "tree_lock", 0))
	daily_i = maxi(0, _num(d, "daily_i", 0))
	daily_last = str(d.get("daily_last", ""))
	chest_pity = clampi(_num(d, "chest_pity", 0), 0, 99)
	awake = {}
	var aw := _dict(d, "awake")
	for a in AWAKE:
		if a["id"] != "" and aw.has(a["id"]):
			awake[a["id"]] = 1
	postura = str(d.get("postura", "ofensiva"))
	if not POSTURAS.has(postura):
		postura = "ofensiva"
	cav = {}
	var cv := _dict(d, "cav")
	for id in ["maca", "espadao", "torre", "armadura", "galope"]:
		if cv.has(id):
			cav[id] = clampi(int(cv[id]), 1, cav_max(id))
	skins = {}
	for k in _dict(d, "skins"):
		skins[str(k)] = 1
	skin_cavalo = str(d.get("skin_cavalo", ""))
	if not skins.has("cavalo_" + skin_cavalo):
		skin_cavalo = ""
	cav_arma = str(d.get("cav_arma", "maca"))
	if not CAV_ARMAS.has(cav_arma):
		cav_arma = "maca"
	loss_row = _dict(d, "loss_row")
	shop_day = str(d.get("shop_day", ""))
	shop_out = _dict(d, "shop_out")
	if _num(d, "v", 1) < 3:
		_migra_v3()
	if _num(d, "v", 1) < 4:
		_migra_v4()
	if _num(d, "v", 1) < 5:
		_migra_v5()
	if _num(d, "v", 1) < 6:
		_migra_v6()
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


## Saves de antes da 0.12: quem terminou o beta (fase 50) segue para a 51.
func _migra_v4() -> void:
	if act_done or stage_stars(50) > 0:
		act_done = false
		unlocked = maxi(unlocked, 51)
		seen_story.erase("w50")


## Saves de antes da 0.14: a lista de missões cresceu (os pedidos em curso continuam os mesmos) e o cartão das
## Flechas Elementais volta a aparecer, porque os elementos mudaram.
func _migra_v5() -> void:
	const Q := preload("res://scripts/meta.gd").QUESTS
	for q in quests:
		q["q"] = (int(q["q"]) / 19) * Q.size() + int(q["q"]) % 19
	quest_next = (quest_next / 19) * Q.size() + quest_next % 19
	if act_done:
		seen_story.erase("fim2")


## Saves de antes da 0.15: quem terminou a 100 segue para o Ato 3.
func _migra_v6() -> void:
	if act_done or stage_stars(100) > 0:
		act_done = false
		unlocked = maxi(unlocked, 101)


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
