extends RefCounted
## A guilda (protótipo): heróis, missões, tempo, profissões e salas. Só regras e dados; quem grava é game_data.gd
## (GameData.guilda). Telas: guilda_tela.gd (sede), guilda_luta.gd (batalha) e guilda_cena.gd (cinemáticas).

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
	"cacador": {"nome": "Caçadora", "tipo": "coleta", "da": "carne", "diz": "Em casa, traz carne para a cozinha."},
	"minerador": {"nome": "Minerador", "tipo": "coleta", "da": "minerio", "diz": "Em casa, traz minério para a forja."},
	"herborista": {"nome": "Herborista", "tipo": "coleta", "da": "erva", "diz": "Em casa, traz ervas para os frascos."},
	"cozinheiro": {"nome": "Cozinheiro", "tipo": "faz", "usa": "carne", "diz": "Em casa, a Provisão cura o grupo e os heróis descansam 30% mais rápido."},
	"alquimista": {"nome": "Alquimista", "tipo": "faz", "usa": "erva", "diz": "Em casa, a Provisão limpa veneno e ferimentos."},
	"ferreiro": {"nome": "Ferreiro", "tipo": "faz", "usa": "minerio", "diz": "Em casa, a Provisão dá +25% de dano por 3 jogadas."},
}
const MAT := {"carne": ["Carne", "it_presa"], "erva": ["Erva", "it_erva_lua"], "minerio": ["Minério", "it_ferro"], "selo": ["Selos", "ui_missao"]}

## Perigos: o nome, o que faz e as respostas (função, herói que responde melhor, outra saída).
const PERIGO := {
	"veneno": {"nome": "Veneno", "art": "ic_veneno", "diz": "Envenena um herói: o grupo perde saúde a cada jogada.", "papel": "suporte", "resp": "Suporte limpa. Alquimista em casa também."},
	"teia": {"nome": "Teia", "art": "pg_teia", "diz": "Prende peças do tabuleiro.", "papel": "dps", "resp": "DPS corta. Ou forme conjuntos ao lado da teia."},
	"bote": {"nome": "Bote", "art": "ui_fisico", "diz": "Golpe muito forte, avisado antes.", "papel": "tank", "resp": "Tank segura. Junte escudo antes da hora."},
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
		"desafio": "Soltar os 3 aldeões", "salario": 12, "paga": 34, "mat": {"erva": 3, "carne": 1}, "xp": 40,
		"inimigos": [{"nome": "Tecelã", "look": "aranha", "big": 1.55, "hp": 760, "seq": [["veneno", 2, 22], ["teia", 2, 18], ["bote", 3, 104]]}],
		"perigos": ["veneno", "teia", "bote"],
	},
	"estrada": {
		"nome": "Emboscada na estrada", "lugar": "Estrada de Alcor", "estrela": 2, "seg": 1800, "seg1": 1800, "regiao": 4, "peca": 7, "obj": "Cargas", "obj1": "carga", "obj_n": 11,
		"pedido": "Dois ladrões param toda carroça que vem ajudar Pedravale. A comida está com eles.",
		"obj_diz": "Junte caixas: a cada 11, uma carga volta para vocês e vira escudo.",
		"desafio": "Recuperar as 3 cargas", "salario": 14, "paga": 42, "mat": {"carne": 3, "minerio": 1}, "xp": 46,
		"inimigos": [
			{"nome": "Olho-Torto", "look": "batedor", "big": 1.0, "hp": 440, "seq": [["golpe", 2, 31], ["furto", 3, 20]]},
			{"nome": "Mira-Fina", "look": "arqueiro", "big": 1.0, "hp": 400, "seq": [["mira", 3, 46], ["golpe", 2, 27]]}],
		"perigos": ["furto", "mira"],
	},
	"urso": {
		"nome": "O urso da caverna", "lugar": "Encosta fria", "estrela": 3, "seg": 28800, "seg1": 28800, "regiao": 11, "peca": 8, "obj": "Mel", "obj1": "pote", "obj_n": 11,
		"pedido": "Um urso enorme tomou a mina de ferro. Não queremos machucá-lo. Só mandar embora.",
		"obj_diz": "Junte mel: a cada 11, o urso para e come. Ele perde 2 jogadas.",
		"desafio": "Meia saúde no fim", "salario": 18, "paga": 60, "mat": {"minerio": 4, "erva": 1}, "xp": 64,
		"inimigos": [{"nome": "Rochedo", "look": "urso_caverna", "big": 1.2, "hp": 1400, "seq": [["couro", 1, 0], ["golpe", 2, 56], ["rugido", 2, 36], ["bote", 3, 148]]}],
		"perigos": ["couro", "rugido", "bote"],
	},
}
const LISTA := ["ninho", "estrada", "urso"]

## Salas da sede. Cada uma é uma construção de Pedravale que se reergue.
const SALAS := {
	"mesa": {"nome": "Mesa de Missões", "art": "v_torre_", "max": 2, "x": 138.0, "niveis": ["Pedidos de 1 estrela.", "Pedidos de 2 e 3 estrelas.", "Duas equipes na rua ao mesmo tempo."]},
	"aloj": {"nome": "Alojamento", "art": "v_estalagem_", "max": 2, "x": 372.0, "niveis": ["Descanso de 1 hora.", "Descanso de 30 minutos.", "Descanso de 15 minutos."]},
	"cozinha": {"nome": "Cozinha", "art": "v_oficina_", "max": 3, "x": 604.0, "niveis": ["Provisão a cada 9 peças.", "Provisão a cada 8 peças.", "Provisão a cada 7 peças.", "Provisão a cada 6 peças."]},
	"patio": {"nome": "Pátio de Treino", "art": "v_campo_", "max": 3, "x": 800.0, "niveis": ["Quem fica em casa não treina.", "Quem fica em casa ganha 30% da experiência.", "Quem fica ganha 50%.", "Quem fica ganha 70%."]},
}
const CUSTO_SALA := [{"selo": 25, "carne": 1}, {"selo": 60, "minerio": 3, "carne": 2}, {"selo": 110, "minerio": 5, "erva": 4}]

## Talentos: no nível 3 e no 6, escolher 1 de 2 (por função).
const TALENTO := {
	"dps": {3: [["Lâmina Afiada", "A peça causa +25% de dano."], ["Golpe Treinado", "Os poderes causam +30% de dano."]]},
	"tank": {3: [["Muralha", "Escudos 30% maiores."], ["Espinhos", "Quem bate no escudo leva 40% de volta."]]},
	"suporte": {3: [["Mãos Leves", "Curas 30% maiores."], ["Pressa", "O círculo enche 25% mais rápido."]]},
	"todos": {6: [["Pronto para tudo", "Começa a luta com 1 círculo cheio."], ["Parceria", "Golpe em dupla +25%."]]},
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
	return e()["herois"].get(id, {"xp": 0, "pxp": 0, "tal": {}, "cansa": 0})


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


## Nível do ofício: 1 a 3, sobe por missão em que ficou em casa.
static func oficio(id: String) -> int:
	var x := int(h(id)["pxp"])
	return 3 if x >= 6 else (2 if x >= 2 else 1)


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
	return mini(5, int(e()["lacos"].get(par(a, b), 0)))


# ---------------- provisão ----------------

## O que a Provisão faz, por quem fica em casa: {"cura", "limpa", "forja", "pao", "nomes", "capricho"}.
static func provisao(casa: Array) -> Dictionary:
	var p := {"cura": 0.0, "limpa": false, "forja": 0.0, "pao": false, "nomes": [], "usa": []}
	for x in casa:
		var of: String = HEROIS[x]["prof"]
		var k := 1.0 + 0.25 * (oficio(x) - 1)
		var farto: bool = PROF[of]["tipo"] == "faz" and int(e()["mat"].get(PROF[of].get("usa", ""), 0)) > 0
		if farto:
			k *= 1.5
		match of:
			"cozinheiro": p["cura"] = 16.0 * k
			"alquimista":
				p["limpa"] = true
				p["cura"] = float(p["cura"]) + 5.0 * k
			"ferreiro": p["forja"] = 0.25 * k
		if PROF[of]["tipo"] == "faz":
			p["nomes"].append(x)
			if farto:
				p["usa"].append(PROF[of]["usa"])
	if p["nomes"].is_empty():
		p["pao"] = true
		p["cura"] = 7.0
	return p


static func provisao_txt(casa: Array) -> String:
	var p := provisao(casa)
	if p["pao"]:
		return "Pão seco: cura só %d. Ninguém em casa sabe cozinhar, forjar ou fazer frascos." % int(p["cura"])
	var t := []
	if float(p["cura"]) > 0.0:
		t.append("cura %d" % int(round(p["cura"])))
	if p["limpa"]:
		t.append("limpa veneno e ferimentos")
	if float(p["forja"]) > 0.0:
		t.append("+%d%% de dano por 3 jogadas" % int(round(float(p["forja"]) * 100)))
	var s := ", ".join(t)
	return "%s: %s." % [" e ".join(p["nomes"].map(func(x): return HEROIS[x]["nome"])), s] + (" Caprichada, usa %s." % " e ".join(p["usa"].map(func(m): return "1 " + str(MAT[m][0]).to_lower())) if not p["usa"].is_empty() else "")


static func prov_n() -> int:
	return 9 - sala("cozinha")


# ---------------- salas ----------------

static func sala(id: String) -> int:
	return int(e()["salas"].get(id, 0))


static func custo_sala(id: String) -> Dictionary:
	return CUSTO_SALA[mini(sala(id), CUSTO_SALA.size() - 1)]


static func tem_mat(k: String) -> int:
	return int(e()["selo"]) if k == "selo" else int(e()["mat"].get(k, 0))


static func ganha(k: String, n: int) -> void:
	if k == "selo":
		e()["selo"] = maxi(0, int(e()["selo"]) + n)
	else:
		e()["mat"][k] = maxi(0, int(e()["mat"].get(k, 0)) + n)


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


static func parte(m: String, equipe: Array) -> bool:
	if trava(m, equipe) != "":
		return false
	ganha("selo", -int(MISSOES[m]["salario"]))
	var casa := em_casa(equipe)
	var p := provisao(casa)
	for u in p["usa"]:
		ganha(u, -1)
	e()["viagens"][m] = {"equipe": equipe.duplicate(), "fim": agora() + dura(m), "casa": casa, "prov": {"cura": p["cura"], "limpa": p["limpa"], "forja": p["forja"], "pao": p["pao"]}}
	salva()
	return true


static func apressa(m: String) -> void:
	if not viagem(m).is_empty():
		viagem(m)["fim"] = agora()
		salva()


static func fim_viagem(m: String) -> void:
	e()["viagens"].erase(m)
	salva()


## Fecha a missão vencida. est = [venceu, sem poderes, desafio]. Devolve o que mudou, para a tela mostrar.
static func vence(m: String, est: Array) -> Dictionary:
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
	# quem ficou: coleta material, treina e melhora no ofício
	for x in casa:
		var of: Dictionary = PROF[HEROIS[x]["prof"]]
		var antes := oficio(x)
		if of["tipo"] == "coleta":
			r["itens"][of["da"]] = int(r["itens"].get(of["da"], 0)) + antes
		h(x)["pxp"] = int(h(x)["pxp"]) + 1
		if oficio(x) > antes:
			r["oficio"].append(x)
	for k in r["itens"]:
		ganha(k, int(r["itens"][k]))
	e()["rep"] = int(e()["rep"]) + 1 + int(r["novas"])
	var tr: float = [0.0, 0.3, 0.5, 0.7][sala("patio")]
	for x in equipe + casa:
		var n0 := nivel(x)
		h(x)["xp"] = int(h(x)["xp"]) + int(round(float(d["xp"]) * (1.0 if x in equipe else tr)))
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
		h(x)["cansa"] = agora() + seg_descanso(casa)


## Voltaram sem vencer: descansam, ninguém morre e nada se perde além do pagamento.
static func volta_sem(m: String) -> void:
	var v := viagem(m)
	_cansa(v.get("equipe", []), v.get("casa", []))
	fim_viagem(m)


static func descansa_ja() -> void:
	for x in todos():
		h(x)["cansa"] = 0
	salva()


static func tempo(s: int) -> String:
	if s >= 3600:
		return "%d h %02d min" % [s / 3600, (s % 3600) / 60] if s % 3600 >= 60 else "%d h" % (s / 3600)
	if s >= 60:
		return "%d min" % int(ceil(s / 60.0))
	return "%d s" % s
