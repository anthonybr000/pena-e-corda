extends RefCounted
## A guilda (protótipo): heróis, missões, tempo, profissões e salas. Só regras e dados; quem grava é game_data.gd
## (GameData.guilda). Telas: guilda_tela.gd (sede), guilda_luta.gd (batalha) e guilda_cena.gd (cinemáticas).

const Papo = preload("res://scripts/guilda_papo.gd")

const PAPEL := {
	"dps": {"nome": "DPS", "diz": "Causa o dano da equipe", "cor": Color("ff8a78")},
	"tank": {"nome": "Tank", "diz": "Segura os golpes", "cor": Color("8fc0ff")},
	"suporte": {"nome": "Suporte", "diz": "Cura e limpa males", "cor": Color("93e39a")},
}
## Cor da peça, ordem no atlas (peca_guilda.png), função, profissão e os dois poderes (1 e 2 círculos).
const HEROIS := {
	"kaia": {"nome": "Kaia", "titulo": "Duelista", "papel": "dps", "cor": Color("ff4b5c"), "peca": 0, "prof": "cacador",
		"p1": ["Corte Veloz", "Golpe rápido que corta até 4 teias."],
		"p2": ["Dança das Lâminas", "Muito dano num inimigo e corta todas as teias."],
		"chega": "Ouvi dizer que aqui pagam por trabalho bem-feito. Eu só faço desse tipo."},
	"toras": {"nome": "Toras", "titulo": "Guarda-Portão", "papel": "tank", "cor": Color("3f8cff"), "peca": 2, "prof": "minerador",
		"p1": ["Erguer Escudo", "Escudo para o grupo."],
		"p2": ["Comigo!", "Escudo grande e provoca: os 2 próximos golpes vão nele, pela metade e sem mal nenhum."],
		"chega": "Guardei portão a vida toda. Este aqui caiu. Quero ajudar a pôr de pé."},
	"mirela": {"nome": "Mirela", "titulo": "Jardineira", "papel": "suporte", "cor": Color("4fcf5a"), "peca": 4, "prof": "alquimista",
		"p1": ["Orvalho", "Cura e limpa veneno e ferimentos."],
		"p2": ["Jardim Sereno", "Cura muito, limpa todos os males e protege contra novos por 3 jogadas."],
		"chega": "A terra queimada é a que mais precisa de flor. Posso ficar?"},
	"teo": {"nome": "Téo", "titulo": "Bardo", "papel": "suporte", "cor": Color("ff62b8"), "peca": 5, "prof": "cozinheiro",
		"p1": ["Canção Leve", "Cura um pouco, solta poderes travados e dá carga aos outros dois."],
		"p2": ["Hino da Guilda", "Todos causam +40% de dano por 3 jogadas e ganham muita carga."],
		"chega": "Uma guilda sem canção é só gente andando junta. E eu também cozinho!"},
	"dorn": {"nome": "Dorn", "titulo": "Ferreiro", "papel": "tank", "cor": Color("2fb9b4"), "peca": 3, "prof": "ferreiro",
		"p1": ["Martelada", "Dano que quebra couraças e dá um pouco de escudo."],
		"p2": ["Bigorna", "Atordoa: todos os inimigos perdem 2 jogadas. Também dá escudo."],
		"chega": "Porta boa não se joga fora. Esta virou meu escudo. Onde eu bato?"},
	"pim": {"nome": "Pim", "titulo": "Foguetista", "papel": "dps", "cor": Color("ff8a1f"), "peca": 1, "prof": "herborista",
		"p1": ["Estopim", "Dano em todos os inimigos."],
		"p2": ["Kabum!", "Muito dano em todos e solta teias e pedras do tabuleiro."],
		"chega": "Goblin entra? Prometo só explodir o que vocês mandarem!"},
}
const ORDEM := ["kaia", "toras", "mirela", "teo", "dorn", "pim"]
## Quem chega depois de quantas missões vencidas.
const CHEGADA := {"kaia": 0, "toras": 0, "mirela": 0, "teo": 1, "dorn": 2, "pim": 3}

const PROF := {
	"cacador": {"nome": "Caçadora", "faz": ["carne"], "diz": "Traz carne na metade do tempo."},
	"minerador": {"nome": "Minerador", "faz": ["minerio"], "diz": "Traz minério na metade do tempo."},
	"herborista": {"nome": "Herborista", "faz": ["erva"], "diz": "Traz ervas na metade do tempo."},
	"cozinheiro": {"nome": "Cozinheiro", "faz": ["sopa"], "diz": "Faz sopa na metade do tempo. Com ele em casa, todos descansam 30% mais rápido."},
	"alquimista": {"nome": "Alquimista", "faz": ["antidoto", "oleo"], "diz": "Faz antídoto e óleo na metade do tempo."},
	"ferreiro": {"nome": "Ferreiro", "faz": ["amolar", "broquel"], "diz": "Faz pedra de amolar e broquel na metade do tempo."},
}
const MAT := {"carne": ["Carne", "it_g_carne"], "erva": ["Erva", "it_erva_lua"], "minerio": ["Minério", "it_ferro"], "obra": ["Mão de obra", "it_obra"], "selo": ["Selos", "it_selo"],
	"sopa": ["Sopa", "it_g_sopa"], "antidoto": ["Antídoto", "it_g_antidoto"], "amolar": ["Pedra de amolar", "it_g_amolar"], "oleo": ["Óleo", "it_g_oleo"], "broquel": ["Broquel", "it_g_broquel"]}
## Itens da mochila: o que fazem na luta e o que custam para fazer.
const ITEM := {
	"sopa": {"diz": "Cura 34 do grupo.", "custo": {"carne": 1, "erva": 1}, "vale": 7},
	"antidoto": {"diz": "Limpa veneno e ferimentos e cura 12.", "custo": {"erva": 2}, "vale": 7},
	"amolar": {"diz": "+25% de dano por 4 jogadas.", "custo": {"minerio": 2}, "vale": 9},
	"oleo": {"diz": "Solta teias e pedras e atrasa os inimigos em 1 jogada.", "custo": {"erva": 1, "minerio": 1}, "vale": 9},
	"broquel": {"diz": "Escudo de 45 para o grupo.", "custo": {"minerio": 2, "carne": 1}, "vale": 11},
}
const ITENS := ["sopa", "antidoto", "amolar", "oleo", "broquel"]
const COLETA := ["carne", "erva", "minerio"]
const VALE := {"carne": 2, "erva": 2, "minerio": 3}
## Quanto a despensa guarda, pelo nível da Cozinha.
const CABE_MAT := [12, 18, 24, 32]
const CABE_ITEM := [4, 6, 8, 10]
const SEG_ANUNCIO := 900
const ANUNCIOS_DIA := 5

## Perigos: o nome, o que faz e as respostas (função, herói que responde melhor, outra saída).
const PERIGO := {
	"veneno": {"nome": "Veneno", "art": "ic_veneno", "diz": "Envenena um herói: o grupo perde saúde a cada jogada.", "papel": "suporte", "resp": "Suporte limpa. Antídoto na mochila também."},
	"teia": {"nome": "Teia", "art": "pg_teia", "diz": "Prende peças do tabuleiro.", "papel": "dps", "resp": "DPS corta. Conjuntos ao lado e óleo também soltam."},
	"bote": {"nome": "Bote", "art": "ui_fisico", "diz": "Golpe muito forte, avisado antes.", "papel": "tank", "resp": "Tank segura. Junte escudo antes, ou use um broquel."},
	"furto": {"nome": "Furto", "art": "ui_bolsa", "diz": "Rouba a carga do herói mais carregado.", "papel": "tank", "resp": "Gaste o poder antes, ou provoque com o Tank."},
	"mira": {"nome": "Flecha certeira", "art": "ui_espada", "diz": "Mira o mais fraco e fere: a peça dele para de funcionar por 3 jogadas.", "papel": "suporte", "resp": "Escudo cheio segura a flecha. Suporte cura o ferido."},
	"couro": {"nome": "Couro grosso", "art": "pedra", "diz": "As peças causam metade do dano até o couro abrir.", "papel": "dps", "resp": "Qualquer poder de dano abre o couro."},
	"rugido": {"nome": "Rugido", "art": "ui_cadeado", "diz": "Trava os poderes de todos por 2 jogadas.", "papel": "suporte", "resp": "Téo solta na hora. Ou use os poderes antes."},
	"golpe": {"nome": "Golpe", "art": "ui_fisico", "diz": "Golpe simples.", "papel": "tank", "resp": "Escudo segura."},
}

## Missões. seg = tempo de viagem; seq = o que cada inimigo faz, em ordem: [perigo, jogadas até fazer, dano].
const MISSOES := {
	"ninho": {
		"nome": "O ninho da Tecelã", "lugar": "Grutas do bosque", "estrela": 1, "seg": 10800, "seg1": 60, "regiao": 10, "peca": 6, "obj": "Aldeões", "obj1": "aldeão", "obj_n": 11,
		"pedido": "Três aldeões sumiram perto das grutas. Só voltaram os fios de seda.",
		"obj_diz": "Junte casulos: a cada 11, um aldeão se solta, cura o grupo e joga uma pedra na aranha.",
		"desafio": "Soltar os 3 aldeões", "salario": 12, "paga": 34, "mat": {"erva": 3, "carne": 1, "obra": 4}, "xp": 40,
		"inimigos": [{"nome": "Tecelã", "look": "aranha", "big": 1.55, "hp": 760, "seq": [["veneno", 2, 22], ["teia", 2, 18], ["bote", 3, 104]]}],
		"perigos": ["veneno", "teia", "bote"],
	},
	"estrada": {
		"nome": "Emboscada na estrada", "lugar": "Estrada de Alcor", "estrela": 2, "seg": 1800, "seg1": 1800, "regiao": 4, "peca": 7, "obj": "Cargas", "obj1": "carga", "obj_n": 11,
		"pedido": "Dois ladrões param toda carroça que vem ajudar Pedravale. A comida está com eles.",
		"obj_diz": "Junte caixas: a cada 11, uma carga volta para vocês e vira escudo.",
		"desafio": "Recuperar as 3 cargas", "salario": 14, "paga": 42, "mat": {"carne": 4, "minerio": 2, "obra": 3}, "xp": 46,
		"inimigos": [
			{"nome": "Olho-Torto", "look": "batedor", "big": 1.0, "hp": 440, "seq": [["golpe", 2, 31], ["furto", 3, 20]]},
			{"nome": "Mira-Fina", "look": "arqueiro", "big": 1.0, "hp": 400, "seq": [["mira", 3, 46], ["golpe", 2, 27]]}],
		"perigos": ["furto", "mira"],
	},
	"urso": {
		"nome": "O urso da caverna", "lugar": "Encosta fria", "estrela": 3, "seg": 28800, "seg1": 28800, "regiao": 11, "peca": 8, "obj": "Mel", "obj1": "pote", "obj_n": 11,
		"pedido": "Um urso enorme tomou a mina de ferro. Não queremos machucá-lo. Só mandar embora.",
		"obj_diz": "Junte mel: a cada 11, o urso para e come. Ele perde 2 jogadas.",
		"desafio": "Meia saúde no fim", "salario": 18, "paga": 60, "mat": {"minerio": 6, "erva": 2, "obra": 5}, "xp": 64,
		"inimigos": [{"nome": "Rochedo", "look": "urso_caverna", "big": 1.2, "hp": 1400, "seq": [["couro", 1, 0], ["golpe", 2, 56], ["rugido", 2, 36], ["bote", 3, 148]]}],
		"perigos": ["couro", "rugido", "bote"],
	},
}
const LISTA := ["ninho", "estrada", "urso"]

## Salas da sede. Cada uma é uma construção de Pedravale que se reergue.
const SALAS := {
	"mesa": {"nome": "Mesa de Missões", "art": "v_torre_", "max": 2, "x": 138.0, "niveis": ["Pedidos de 1 estrela.", "Pedidos de 2 e 3 estrelas.", "Duas equipes na rua ao mesmo tempo."]},
	"aloj": {"nome": "Alojamento", "art": "v_estalagem_", "max": 2, "x": 372.0, "niveis": ["Descanso de 1 hora.", "Descanso de 30 minutos.", "Descanso de 15 minutos."]},
	"cozinha": {"nome": "Cozinha e Despensa", "art": "v_oficina_", "max": 3, "x": 604.0, "niveis": ["Guarda 12 de cada material e 4 de cada item. Mochila a cada 9 peças.", "Guarda 18 e 6. Mochila a cada 8 peças.", "Guarda 24 e 8. Mochila a cada 7 peças.", "Guarda 32 e 10. Mochila a cada 6 peças."]},
	"patio": {"nome": "Pátio de Treino", "art": "v_campo_", "max": 3, "x": 800.0, "niveis": ["Treinar dá 2 de experiência a cada 10 min.", "Treinar dá 3 a cada 10 min.", "Treinar dá 4 a cada 10 min.", "Treinar dá 6 a cada 10 min."]},
}
const CUSTO_SALA := [{"selo": 25, "obra": 4, "minerio": 2}, {"selo": 60, "obra": 12, "minerio": 6, "carne": 6}, {"selo": 110, "obra": 24, "minerio": 12, "erva": 12}]

## Talentos: no nível 3 e no 6, escolher 1 de 2 (por função).
const TALENTO := {
	"dps": {3: [["Lâmina Afiada", "A peça causa +25% de dano."], ["Golpe Treinado", "Os poderes causam +30% de dano."]]},
	"tank": {3: [["Muralha", "Escudos 30% maiores."], ["Espinhos", "Quem bate no escudo leva 40% de volta."]]},
	"suporte": {3: [["Mãos Leves", "Curas 30% maiores."], ["Pressa", "O poder enche 25% mais rápido."]]},
	"todos": {6: [["Pronto para tudo", "Começa a luta com o poder 1 pronto."], ["Parceria", "Golpe em dupla +25%."]]},
}
const NIVEL_MAX := 10


# ---------------- estado ----------------

static func agora() -> int:
	return int(Time.get_unix_time_from_system())


static func e() -> Dictionary:
	var g: Dictionary = GameData.guilda
	for k in [["herois", {}], ["viagens", {}], ["feitas", {}], ["salas", {}], ["lacos", {}], ["mat", {"carne": 2, "erva": 2, "minerio": 2}], ["vistos", {}]]:
		if typeof(g.get(k[0])) != TYPE_DICTIONARY:
			g[k[0]] = k[1].duplicate()
	for k in [["selo", 40], ["rep", 0]]:
		if not (typeof(g.get(k[0])) in [TYPE_INT, TYPE_FLOAT]):
			g[k[0]] = k[1]
	# 0.16.1: itens, ordem do dia, encomendas e conversas (quem já tinha guilda ganha o começo também)
	if typeof(g.get("itens")) != TYPE_DICTIONARY:
		g["itens"] = {"sopa": 2, "antidoto": 1}
		for x in g["herois"]:
			g["herois"][x]["pxp"] = int(g["herois"][x].get("pxp", 0)) * 4
	for k in ["pedidos", "marcos"]:
		if typeof(g.get(k)) != TYPE_ARRAY:
			g[k] = []
	if typeof(g.get("anun")) != TYPE_DICTIONARY:
		g["anun"] = {"dia": "", "n": 0}
	if typeof(g.get("visitante")) != TYPE_DICTIONARY:
		g["visitante"] = {"id": -1, "em": 0}
	for x in g["herois"]:
		var hh: Dictionary = g["herois"][x]
		if not hh.has("tar"):
			hh["tar"] = PROF[HEROIS[x]["prof"]]["faz"][0]
			hh["t0"] = agora()
			hh["dorme"] = int(hh.get("cansa", 0)) > agora()
			hh["papo"] = 0
			hh["papo_em"] = 0
	return g


static func salva() -> void:
	GameData.save_game()


static func zera() -> void:
	GameData.guilda = {}
	salva()


static func tem(id: String) -> bool:
	return e()["herois"].has(id)


static func todos() -> Array:
	return ORDEM.filter(func(h): return tem(h))


static func entra(id: String) -> void:
	e()["herois"][id] = {"xp": 0, "pxp": 0, "tal": {}, "cansa": 0}
	e()
	salva()


static func vitorias() -> int:
	var n := 0
	for m in e()["feitas"]:
		n += int(e()["feitas"][m].get("v", 0))
	return n


## O próximo que bate à porta ("" = ninguém).
static func visita() -> String:
	for h in ORDEM:
		if not tem(h) and vitorias() >= int(CHEGADA[h]):
			return h
	return ""


# ---------------- heróis ----------------

static func h(id: String) -> Dictionary:
	return e()["herois"].get(id, {"xp": 0, "pxp": 0, "tal": {}, "cansa": 0, "tar": "", "t0": 0, "dorme": false, "papo": 0, "papo_em": 0})


static func xp_ate(nv: int) -> int:
	return 25 * nv * (nv - 1)      # 2: 50, 3: 150, 4: 300...


static func nivel(id: String) -> int:
	var x := int(h(id)["xp"])
	var n := 1
	while n < NIVEL_MAX and x >= xp_ate(n + 1):
		n += 1
	return n


static func forca(id: String) -> float:
	return 1.0 + 0.09 * (nivel(id) - 1)


## Nível do ofício: 1 a 3, sobe trabalhando no que sabe fazer.
static func oficio(id: String) -> int:
	var x := int(h(id)["pxp"])
	return 3 if x >= 30 else (2 if x >= 10 else 1)


static func talentos_livres(id: String) -> Array:
	var out := []
	for n in [3, 6]:
		if nivel(id) >= n and not h(id)["tal"].has(str(n)):
			out.append(n)
	return out


static func opcoes(id: String, n: int) -> Array:
	return TALENTO["todos"][n] if TALENTO["todos"].has(n) else TALENTO[HEROIS[id]["papel"]][n]


static func talento(id: String, nome: String) -> bool:
	for n in h(id)["tal"]:
		if str(opcoes(id, int(n))[int(h(id)["tal"][n])][0]) == nome:
			return true
	return false


static func escolhe(id: String, n: int, i: int) -> void:
	h(id)["tal"][str(n)] = i
	salva()


static func descansa_em(id: String) -> int:
	return maxi(0, int(h(id)["cansa"]) - agora())


static func fora(id: String) -> bool:
	for v in e()["viagens"].values():
		if id in v["equipe"]:
			return true
	return false


static func livre(id: String) -> bool:
	return tem(id) and not fora(id) and descansa_em(id) <= 0


## Quem está em casa (cansado também cozinha e forja).
static func em_casa(menos: Array = []) -> Array:
	return todos().filter(func(x): return not fora(x) and not x in menos)


static func par(a: String, b: String) -> String:
	return a + "+" + b if a < b else b + "+" + a


static func laco(a: String, b: String) -> int:
	return mini(5, int(e()["lacos"].get(par(a, b), 0)) + (1 if sabe(a, "amigo") and Papo.AMIGO[a] == b else 0) + (1 if sabe(b, "amigo") and Papo.AMIGO[b] == a else 0))


# ---------------- ordem do dia ----------------

## Tudo o que dá para mandar fazer: materiais, itens, "treina" e "obra".
static func tarefas() -> Array:
	return COLETA + ITENS + ["obra", "treina"]


static func especialista(x: String, t: String) -> bool:
	return t in PROF[HEROIS[x]["prof"]]["faz"] or (t == "obra" and HEROIS[x]["papel"] == "tank")


## Segundos de um ciclo de trabalho.
static func ciclo(x: String, t: String) -> int:
	var s := 600.0 if t == "treina" else (1200.0 if t in COLETA or t == "obra" else 2400.0)
	if especialista(x, t):
		s *= 0.5
		if t != "obra":
			s /= 1.0 + 0.25 * (oficio(x) - 1)
			if sabe(x, "oficio"):
				s /= 1.2
	return int(s)


static func xp_treino() -> int:
	return [2, 3, 4, 6][sala("patio")]


static func nome_tarefa(t: String) -> String:
	return {"carne": "Caçar", "erva": "Colher ervas", "minerio": "Minerar", "obra": "Trabalhar na obra", "treina": "Treinar"}.get(t, "Fazer " + str(MAT.get(t, [t])[0]).to_lower())


static func manda(x: String, t: String) -> void:
	acerta()
	h(x)["tar"] = t
	h(x)["t0"] = maxi(agora(), int(h(x)["cansa"]) if h(x)["dorme"] else 0)
	salva()


## Descansar primeiro (2x mais rápido) ou trabalhar cansado.
static func dorme(x: String, sim: bool) -> void:
	acerta()
	var d := h(x)
	var r := descansa_em(x)
	if r <= 0 or bool(d["dorme"]) == sim:
		return
	d["dorme"] = sim
	d["cansa"] = agora() + (r / 2 if sim else r * 2)
	d["t0"] = int(d["cansa"]) if sim else agora()
	salva()


static func cabe(k: String) -> int:
	return (CABE_ITEM if ITEM.has(k) else CABE_MAT)[sala("cozinha")] if k != "selo" and k != "obra" else 999


## Por que a tarefa não rende agora ("" = rende).
static func parado(x: String) -> String:
	var t := str(h(x)["tar"])
	if t == "treina":
		return "Já está no nível máximo." if nivel(x) >= NIVEL_MAX else ""
	if t == "obra":
		return ""
	if tem_mat(t) >= cabe(t):
		return "A despensa está cheia de %s." % str(MAT[t][0]).to_lower()
	for k in ITEM.get(t, {}).get("custo", {}):
		if tem_mat(k) < int(ITEM[t]["custo"][k]):
			return "Falta %s." % str(MAT[k][0]).to_lower()
	return ""


static func trabalha(x: String) -> bool:
	return tem(x) and not fora(x) and not (h(x)["dorme"] and descansa_em(x) > 0)


## Paga o trabalho feito desde a última vez. Devolve {"itens": {k: n}, "xp": {x: n}, "sobe": [], "oficio": []}.
static func acerta() -> Dictionary:
	var r := {"itens": {}, "xp": {}, "sobe": [], "oficio": []}
	var ag := agora()
	for volta in 4000:
		var q := ""
		var quando := ag + 1
		for x in todos():
			if not trabalha(x):
				continue
			h(x)["t0"] = maxi(int(h(x)["t0"]), ag - 259200)
			var f := int(h(x)["t0"]) + ciclo(x, str(h(x)["tar"]))
			if f < quando:
				quando = f
				q = x
		if q == "":
			break
		var d := h(q)
		var t := str(d["tar"])
		d["t0"] = quando
		if parado(q) != "":
			continue
		if t == "treina":
			var n0 := nivel(q)
			d["xp"] = int(d["xp"]) + xp_treino()
			r["xp"][q] = int(r["xp"].get(q, 0)) + xp_treino()
			if nivel(q) > n0:
				r["sobe"].append(q)
			continue
		for k in ITEM.get(t, {}).get("custo", {}):
			ganha(k, -int(ITEM[t]["custo"][k]))
			r["itens"][k] = int(r["itens"].get(k, 0)) - int(ITEM[t]["custo"][k])
		ganha(t, 1)
		r["itens"][t] = int(r["itens"].get(t, 0)) + 1
		if especialista(q, t) and t != "obra":
			var o0 := oficio(q)
			d["pxp"] = int(d["pxp"]) + 1
			if oficio(q) > o0:
				r["oficio"].append(q)
	for x in todos():
		if h(x)["dorme"] and descansa_em(x) <= 0:
			h(x)["dorme"] = false
	for k in r["itens"].keys():
		if int(r["itens"][k]) == 0:
			r["itens"].erase(k)
	return r


# ---------------- conversas na fogueira ----------------

static func sabe(x: String, tipo: String) -> bool:
	return tem(x) and int(e()["herois"][x].get("papo", 0)) > Papo.TIPOS.find(tipo)


static func papo_pronto(x: String) -> bool:
	var n := int(h(x)["papo"])
	return tem(x) and not fora(x) and vitorias() > 0 and n < 5 and nivel(x) >= n + 1 and agora() >= int(h(x)["papo_em"])


## Quem chama para conversar (um de cada vez): quem conversou menos.
static func chama() -> String:
	var q := todos().filter(papo_pronto)
	q.sort_custom(func(a, b): return int(h(a)["papo"]) < int(h(b)["papo"]))
	return q[0] if not q.is_empty() else ""


static func nomes(tipo: String, k: String) -> String:
	return str(MAT[k][0]).to_lower() if tipo == "item" else str(HEROIS[k]["nome"])


## Fecha a conversa: guarda a descoberta e dá o presente da resposta.
static func conversou(x: String, presente: String) -> void:
	acerta()
	h(x)["papo"] = int(h(x)["papo"]) + 1
	h(x)["papo_em"] = agora() + 7200
	_acorda(x, 1200 if presente == "sono" else 300)
	if presente == "xp":
		h(x)["xp"] = int(h(x)["xp"]) + 15
	salva()


static func _acorda(x: String, s: int) -> void:
	if descansa_em(x) > 0:
		h(x)["cansa"] = maxi(agora(), int(h(x)["cansa"]) - s)
		if h(x)["dorme"]:
			h(x)["t0"] = int(h(x)["cansa"])


# ---------------- anúncio: só para o descanso ----------------

static func cansados() -> Array:
	return todos().filter(func(x): return not fora(x) and descansa_em(x) > 0)


static func anuncios_restam() -> int:
	var a: Dictionary = e()["anun"]
	if str(a["dia"]) != Time.get_date_string_from_system():
		a["dia"] = Time.get_date_string_from_system()
		a["n"] = 0
	return maxi(0, ANUNCIOS_DIA - int(a["n"]))


static func descanso_anuncio() -> void:
	acerta()
	anuncios_restam()
	e()["anun"]["n"] = int(e()["anun"]["n"]) + 1
	for x in cansados():
		_acorda(x, SEG_ANUNCIO)
	salva()


# ---------------- encomendas, mercador e visitantes ----------------

const QUEM := ["Dona Celina", "Seu Baltazar", "Rita do moinho", "Tonho pescador", "Capitã da guarda", "Vó Inácia", "Os irmãos Prado"]
const MOTIVO := {
	"carne": ["O ensopado da praça está sem carne.", "Chegou visita e a despensa está vazia."],
	"erva": ["As crianças estão com tosse.", "Quero chá para a noite fria."],
	"minerio": ["Preciso de pregos para o telhado.", "A roda do moinho pede ferro novo."],
	"sopa": ["O pessoal da obra não come quente há dias.", "Levo a sopa para quem dorme no celeiro."],
	"antidoto": ["Uma cobra picou o meu burro.", "Quero ter um frasco em casa, por garantia."],
	"amolar": ["Minha foice não corta mais nem capim.", "A guarda está com as lâminas cegas."],
	"oleo": ["A carroça range e assusta os cavalos.", "As lamparinas da ponte apagaram."],
	"broquel": ["A ronda da noite anda sem escudo.", "Meu filho vai para a guarda. Quero ele protegido."],
}
const SEG_PEDIDO := 2400
const SEG_VISITA := 10800
## [quem, texto, [opção, custo, ganho, resposta] x2]
const VISITA := [
	["Família da estrada", "Perdemos a casa no incêndio. Podemos passar a noite aqui?", ["Servir sopa", {"sopa": 1}, {"obra": 8}, "Amanhã a gente ajuda a levantar parede. Todos nós!"], ["Oferecer um canto", {}, {"obra": 3}, "Obrigado. De manhã, damos uma mão na obra."]],
	["Vendedora de sementes", "Troco sementes raras por qualquer coisa quente ou brilhante.", ["Trocar minério", {"minerio": 2}, {"erva": 6}, "Brilha bonito! Leve estas aqui."], ["Comprar com selos", {"selo": 8}, {"erva": 4}, "Negócio fechado, freguês."]],
	["Soldado cansado", "Vim de Alcor a pé. Meu escudo rachou no caminho.", ["Dar um broquel", {"broquel": 1}, {"selo": 24}, "Alcor paga bem quem ajuda a guarda."], ["Remendar o dele", {"minerio": 1}, {"selo": 6}, "Aguenta até em casa. Obrigado!"]],
	["Menina com um balde", "Achei estas pedras no rio. São de comer?", ["Trocar por carne", {"carne": 2}, {"minerio": 4}, "Eba! Vou buscar mais no verão."], ["Explicar com calma", {}, {"minerio": 1}, "Ah! Então toma uma de presente."]],
	["Mestre de obras", "Vi vocês reerguendo a vila. Minha turma está sem serviço.", ["Contratar a turma", {"selo": 20}, {"obra": 12}, "Amanhã cedo estamos aqui, com martelo e tudo."], ["Pedir conselho", {}, {"obra": 2}, "Escora primeiro, parede depois. Já ajuda."]],
	["Curandeira de passagem", "Meus frascos quebraram na ponte. Tenho doentes me esperando.", ["Dar um antídoto", {"antidoto": 1}, {"selo": 16}, "Salvou o meu dia. E o de três pessoas."], ["Dar ervas", {"erva": 2}, {"selo": 6}, "Dá para o começo. Obrigada!"]],
]


static func _novo_pedido() -> Dictionary:
	var ks: Array = COLETA + ["sopa"] + (ITENS if vitorias() >= 2 else ["antidoto"])
	var usados: Array = e()["pedidos"].filter(func(p): return p.has("k")).map(func(p): return p["k"])
	ks = ks.filter(func(k): return not k in usados)
	var k: String = ks[randi() % ks.size()]
	var n := randi_range(1, 2) if ITEM.has(k) else randi_range(3, 6)
	var v := int(ITEM[k]["vale"]) if ITEM.has(k) else int(VALE[k])
	return {"k": k, "n": n, "paga": int(ceil(v * n * 1.35)), "quem": randi() % QUEM.size(), "por": randi() % 2}


## Três encomendas por vez; a que sai dá lugar a outra depois de um tempo.
static func pedidos() -> Array:
	var p: Array = e()["pedidos"]
	while p.size() < 3:
		p.append(_novo_pedido())
	for i in 3:
		if p[i].has("em") and agora() >= int(p[i]["em"]):
			p[i] = {}
			p[i] = _novo_pedido()
	return p


static func entrega(i: int) -> int:
	var p: Dictionary = pedidos()[i]
	if p.has("em") or tem_mat(p["k"]) < int(p["n"]):
		return 0
	ganha(p["k"], -int(p["n"]))
	ganha("selo", int(p["paga"]))
	e()["pedidos"][i] = {"em": agora() + SEG_PEDIDO}
	salva()
	return int(p["paga"])


static func recusa(i: int) -> void:
	e()["pedidos"][i] = {"em": agora() + SEG_PEDIDO / 2}
	salva()


static func preco_venda(k: String) -> int:
	return 2 if k == "minerio" else 1


static func preco_compra(k: String) -> int:
	return 6 if k == "minerio" else 5


static func vende(k: String) -> bool:
	if tem_mat(k) <= 0:
		return false
	ganha(k, -1)
	ganha("selo", preco_venda(k))
	salva()
	return true


static func compra(k: String) -> bool:
	if tem_mat(k) >= cabe(k) or tem_mat("selo") < preco_compra(k):
		return false
	ganha("selo", -preco_compra(k))
	ganha(k, 1)
	salva()
	return true


## Visitante de agora (-1 = ninguém). Fica o tempo que for preciso.
static func visitante() -> int:
	var v: Dictionary = e()["visitante"]
	if vitorias() < 1:
		return -1
	if int(v["id"]) < 0 and agora() >= int(v["em"]):
		v["id"] = (int(v.get("ult", -1)) + 1) % VISITA.size()
	return int(v["id"])


static func atende(op: int) -> bool:
	var o: Array = VISITA[visitante()][2 + op]
	if not paga(o[1]):
		return false
	for k in o[2]:
		ganha(k, int(o[2][k]))
	var v: Dictionary = e()["visitante"]
	v["ult"] = v["id"]
	v["id"] = -1
	v["em"] = agora() + SEG_VISITA
	salva()
	return true


# ---------------- selos que vêm da campanha ----------------

static func selo_fase(n: int) -> int:
	return 25 if n % 10 == 0 else 0


## Primeira vitória numa fase que paga selos. Devolve quantos.
static func marco(n: int) -> int:
	if selo_fase(n) <= 0 or marcou(n):
		return 0
	e()["marcos"].append(n)
	ganha("selo", selo_fase(n))
	return selo_fase(n)


static func marcou(n: int) -> bool:
	return e()["marcos"].any(func(x): return int(x) == n)


## Fases vencidas antes de a guilda existir: 10 selos cada, uma vez.
static func atrasados() -> int:
	var t := 0
	for n in range(10, 1000, 10):
		if n >= GameData.unlocked + 1:
			break
		if GameData.stage_stars(n) > 0 and not marcou(n):
			e()["marcos"].append(n)
			t += 10
	ganha("selo", t)
	return t


# ---------------- mochila ----------------

static func descobre_mochila(equipe: Array, moch: Array) -> Array:
	return equipe.filter(func(x): return sabe(x, "gosto") and Papo.GOSTO[x] in moch)


static func prov_n() -> int:
	return 9 - sala("cozinha")


# ---------------- salas ----------------

static func sala(id: String) -> int:
	return int(e()["salas"].get(id, 0))


static func custo_sala(id: String) -> Dictionary:
	return CUSTO_SALA[mini(sala(id), CUSTO_SALA.size() - 1)]


static func tem_mat(k: String) -> int:
	return int(e()["selo"]) if k == "selo" else int(e()["itens" if ITEM.has(k) else "mat"].get(k, 0))


static func ganha(k: String, n: int) -> void:
	if k == "selo":
		e()["selo"] = maxi(0, int(e()["selo"]) + n)
	else:
		var d: Dictionary = e()["itens" if ITEM.has(k) else "mat"]
		var t := int(d.get(k, 0))
		d[k] = clampi(t + n, 0, maxi(t, cabe(k)))


static func paga(custo: Dictionary) -> bool:
	for k in custo:
		if tem_mat(k) < int(custo[k]):
			return false
	for k in custo:
		ganha(k, -int(custo[k]))
	return true


static func sobe_sala(id: String) -> bool:
	if sala(id) >= int(SALAS[id]["max"]) or not paga(custo_sala(id)):
		return false
	e()["salas"][id] = sala(id) + 1
	salva()
	return true


static func erguido() -> float:
	var n := 0
	var mx := 0
	for s in SALAS:
		n += sala(s)
		mx += int(SALAS[s]["max"])
	return float(n) / mx


static func seg_descanso(casa: Array) -> int:
	var s: int = [3600, 1800, 900][sala("aloj")]
	return int(s * 0.7) if casa.any(func(x): return HEROIS[x]["prof"] == "cozinheiro") else s


# ---------------- missões ----------------

static func feita(m: String) -> Dictionary:
	var f: Dictionary = e()["feitas"]
	if not f.has(m):
		f[m] = {"v": 0, "est": [false, false, false]}
	return f[m]


static func estrelas(m: String) -> int:
	return feita(m)["est"].filter(func(x): return bool(x)).size()


static func aberta(m: String) -> bool:
	return int(MISSOES[m]["estrela"]) == 1 or sala("mesa") >= 1


static func equipes() -> int:
	return 2 if sala("mesa") >= 2 else 1


static func viagem(m: String) -> Dictionary:
	return e()["viagens"].get(m, {})


static func falta(m: String) -> int:
	return maxi(0, int(viagem(m).get("fim", 0)) - agora())


static func dura(m: String) -> int:
	return int(MISSOES[m]["seg1"] if int(feita(m)["v"]) == 0 else MISSOES[m]["seg"])


## Por que não dá para partir ("" = pode).
static func trava(m: String, equipe: Array) -> String:
	if not viagem(m).is_empty():
		return "Esta missão já está em andamento."
	if e()["viagens"].size() >= equipes():
		return "Só uma equipe por vez. A Mesa de Missões no nível 2 libera a segunda."
	if equipe.size() < 3:
		return "Escolha 3 heróis."
	for x in equipe:
		if not livre(x):
			return "%s ainda descansa." % HEROIS[x]["nome"]
	if int(e()["selo"]) < int(MISSOES[m]["salario"]):
		return "Faltam selos para o pagamento."
	return ""


static func parte(m: String, equipe: Array, moch: Array = []) -> bool:
	if trava(m, equipe) != "":
		return false
	ganha("selo", -int(MISSOES[m]["salario"]))
	acerta()
	var leva := []
	for k in moch.slice(0, 3):
		if tem_mat(k) > 0:
			ganha(k, -1)
			leva.append(k)
	e()["viagens"][m] = {"equipe": equipe.duplicate(), "ini": agora(), "fim": agora() + dura(m), "casa": em_casa(equipe), "moch": leva}
	salva()
	return true


## Quanto do caminho já foi andado (0 a 1).
static func andou(m: String) -> float:
	var v := viagem(m)
	var tot := float(int(v.get("fim", 0)) - int(v.get("ini", int(v.get("fim", 0)) - dura(m))))
	return clampf(1.0 - falta(m) / maxf(1.0, tot), 0.0, 1.0)


static func apressa(m: String) -> void:
	if not viagem(m).is_empty():
		viagem(m)["fim"] = agora()
		salva()


static func fim_viagem(m: String) -> void:
	e()["viagens"].erase(m)
	salva()


## Devolve à despensa o que não foi usado.
static func _guarda(m: String, usados: Array) -> void:
	var sobra: Array = viagem(m).get("moch", []).duplicate()
	for u in usados:
		sobra.erase(u)
	for k in sobra:
		e()["itens"][k] = int(e()["itens"].get(k, 0)) + 1


## Fecha a missão vencida. est = [venceu, sem poderes, desafio]. Devolve o que mudou, para a tela mostrar.
static func vence(m: String, est: Array, usados: Array = []) -> Dictionary:
	_guarda(m, usados)
	var d: Dictionary = MISSOES[m]
	var v := viagem(m)
	var equipe: Array = v.get("equipe", [])
	var casa: Array = v.get("casa", [])
	var f := feita(m)
	var primeira := int(f["v"]) == 0
	var r := {"itens": {}, "sobe": [], "oficio": [], "novas": 0, "primeira": primeira, "lacos": []}
	if primeira:
		est[1] = false        # "sem poderes" só conta depois da primeira vitória
	for i in 3:
		if bool(est[i]) and not bool(f["est"][i]):
			f["est"][i] = true
			r["novas"] += 1
	f["v"] = int(f["v"]) + 1
	r["itens"]["selo"] = int(d["paga"]) + 10 * int(r["novas"])
	for k in d["mat"]:
		r["itens"][k] = int(d["mat"][k])
	for k in r["itens"]:
		ganha(k, int(r["itens"][k]))
	e()["rep"] = int(e()["rep"]) + 1 + int(r["novas"])
	for x in equipe:
		var n0 := nivel(x)
		h(x)["xp"] = int(h(x)["xp"]) + int(d["xp"])
		if nivel(x) > n0:
			r["sobe"].append(x)
	for i in equipe.size():
		for j in range(i + 1, equipe.size()):
			var k := par(equipe[i], equipe[j])
			var l0 := laco(equipe[i], equipe[j])
			e()["lacos"][k] = int(e()["lacos"].get(k, 0)) + 1
			if laco(equipe[i], equipe[j]) > l0:
				r["lacos"].append([equipe[i], equipe[j]])
	_cansa(equipe, casa)
	fim_viagem(m)
	return r


static func _cansa(equipe: Array, casa: Array) -> void:
	for x in equipe:
		h(x)["cansa"] = agora() + seg_descanso(casa) / 2      # volta e já descansa (2x mais rápido)
		h(x)["dorme"] = true
		h(x)["t0"] = h(x)["cansa"]


## Voltaram sem vencer: descansam, ninguém morre e nada se perde além do pagamento.
static func volta_sem(m: String, usados: Array = []) -> void:
	_guarda(m, usados)
	var v := viagem(m)
	_cansa(v.get("equipe", []), v.get("casa", []))
	fim_viagem(m)


static func descansa_ja() -> void:
	for x in todos():
		h(x)["cansa"] = 0
		h(x)["t0"] = mini(int(h(x)["t0"]), agora())
	salva()


static func tempo(s: int) -> String:
	if s >= 3600:
		return "%d h %02d min" % [s / 3600, (s % 3600) / 60] if s % 3600 >= 60 else "%d h" % (s / 3600)
	if s >= 60:
		return "%d min" % int(ceil(s / 60.0))
	return "%d s" % s
