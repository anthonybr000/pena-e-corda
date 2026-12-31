extends RefCounted
## O que aparece em cada ponto da campanha. No começo o jogo é só match-3; cada passo libera UMA
## novidade, com um cartão curto na hora. "at" = fase liberada a partir da qual a novidade existe.
## Regra: nada que ainda não foi apresentado aparece na tela.

const STEPS := [
	{"key": "defesa", "at": 4},      # vida de Arch, escudo e ervas (o 1º bicho que ataca)
	{"key": "disparo", "at": 3},     # Disparo Certeiro
	{"key": "bau", "at": 4},         # baús de estrelas, no mapa
	{"key": "quadrado", "at": 5},    # conjunto 2x2 (ensinado na luta)
	{"key": "vila", "at": 5},        # Vila, com a aba Equipamento
	{"key": "toques", "at": 6},      # desafios de toque na defesa
	{"key": "obras", "at": 7},       # Vila: construções
	{"key": "itens", "at": 7},       # bolsa de itens e o que cada bicho solta
	{"key": "colheita", "at": 8},    # repetir uma fase vencida na hora
	{"key": "consumiveis", "at": 9}, # levar um consumível para a fase
	{"key": "missoes", "at": 12},    # missões curtas
	{"key": "loja", "at": 21},       # loja de materiais, na Vila
	{"key": "guilda", "at": 26},     # a casa dos Vigias: a guilda de heróis
	{"key": "alcor", "at": 36},      # a cidade: treinadores e curandeira
	{"key": "poder", "at": 37},      # Flecha de Corda (Íris)
	{"key": "forja", "at": 42},      # arcos e capas (Brígida)
	{"key": "arvore", "at": 66},     # Flechas Elementais (parede de Teodor)
	{"key": "solar", "at": 71},      # Flecha Solar (o amuleto)
	{"key": "bairro", "at": 105},    # Pedravale queimou: as construções vão para Alcor
	{"key": "igreja", "at": 136},    # a igreja: equipamento do Cavaleiro e o cavalo
]

## Cartões de novidade (só os que mudam alguma tela). go = para onde o botão leva.
const CARDS := {
	"bau": {"title": "Baú de Estrelas", "text": "Cada 6 estrelas enchem um baú. Toque nele aqui no mapa para abrir!", "art": "bau", "go": "bau"},
	"vila": {"title": "A Vila abriu!", "text": "Aqui você fortalece Arch com moedas e descansa para recuperar a saúde.", "art": "v_estalagem_1", "go": "vila"},
	"obras": {"title": "Reconstrua a Vila", "text": "Suas estrelas agora viram construções. Cada uma dá um bônus que vale para sempre.", "art": "v_oficina_1", "go": "vila"},
	"colheita": {"title": "Colheita rápida", "text": "Venceu a fase? Toque nela de novo e pegue os itens na hora, sem jogar. Gasta 1 vida.", "art": "it_pelagem", "go": ""},
	"missoes": {"title": "Missões de Oren", "text": "Pedidos curtos que se cumprem jogando. O prêmio espera na Vila.", "art": "ui_missao", "go": ""},
	"loja": {"title": "A Loja da Vó Ilda", "text": "Venda o que sobra e compre o que falta, com moedas do jogo. O estoque é pequeno e volta todo dia.", "art": "ui_loja", "go": "loja"},
	"guilda": {"title": "A casa dos Vigias", "text": "Tem fumaça na ruína perto de Pedravale. Alguém acendeu a lareira, e há gente nova querendo ajudar.", "art": "v_torre_1", "go": "guilda"},
	"alcor": {"title": "Alcor abriu os portões!", "text": "Os treinadores da cidade levam cada peça até o nível 10. E a Malva já está com o filhote.", "art": "c_quartel", "go": "cidade"},
	"poder": {"title": "Novo poder: Flecha de Corda", "text": "Íris ensinou um disparo que prende o inimigo. Escolha o poder na janela de cada fase.", "art": "ui_corda", "go": ""},
	"arvore": {"title": "Flechas Elementais", "text": "Fogo, Gelo e Raio! Oren espera em Alcor, ao pé da Árvore, para treinar o primeiro tiro com você.", "art": "it_brasa", "go": "cidade"},
	"solar": {"title": "Novo poder: Flecha Solar", "text": "A luz do amuleto acerta espectros e a Sombra de verdade. Escolha o poder na janela de cada fase.", "art": "ui_solar", "go": ""},
	"bairro": {"title": "Bairro de Pedravale", "text": "Os moradores chegaram a Alcor com o que deu para salvar. Suas construções, a loja e as missões agora ficam aqui, com todos os bônus.", "art": "v_estalagem_2", "go": "vila"},
	"igreja": {"title": "A Igreja", "text": "O Cavaleiro abriu o arsenal da igreja. Aqui você troca e melhora as armas dele, a armadura e os aprimoramentos do cavalo.", "art": "m_igreja", "go": "igreja"},
	"forja": {"title": "A Forja de Brígida", "text": "Arcos e capas com efeitos próprios. Só um de cada fica em uso: escolha o que combina com a fase.", "art": "c_forja", "go": "cidade"},
}


static func at(key: String) -> int:
	for s in STEPS:
		if s["key"] == key:
			return int(s["at"])
	return 1


static func has(key: String) -> bool:
	return GameData.unlocked >= at(key) or GameData.act_done


## Cartões que estreiam quando a fase n é liberada.
static func cards_for(n: int) -> Array:
	var out := []
	for s in STEPS:
		if int(s["at"]) == n and CARDS.has(s["key"]):
			out.append(s["key"])
	return out
