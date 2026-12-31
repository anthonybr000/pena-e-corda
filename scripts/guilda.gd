extends RefCounted
## A guilda: heróis, missões, tempo, ofícios, obras e novidades. Só regras; os dados e textos estão em
## guilda_dados.gd e as conversas em guilda_papo.gd. Quem grava é game_data.gd (GameData.guilda).
## Telas: guilda_tela.gd (mapa e lugares), guilda_heroi.gd (detalhes e evolução), guilda_luta.gd e guilda_cena.gd.

const Papo = preload("res://scripts/guilda_papo.gd")
const Dados = preload("res://scripts/guilda_dados.gd")
const PAPEL := Dados.PAPEL
const HEROIS := Dados.HEROIS
const PROF := Dados.PROF
const MAT := Dados.MAT
const ITEM := Dados.ITEM
const ITENS := Dados.ITENS
const COLETA := Dados.COLETA
const RAROS := Dados.RAROS
const VALE := Dados.VALE
const PERIGO := Dados.PERIGO
const MISSOES := Dados.MISSOES
const LISTA := Dados.LISTA
const SALAS := Dados.SALAS
const LUGARES := Dados.LUGARES
const TALENTO := Dados.TALENTO
const QUEM := Dados.QUEM
const MOTIVO := Dados.MOTIVO
const VISITA := Dados.VISITA

const ABRE := 26              # fase da campanha em que a guilda aparece
const ORDEM := ["kaia", "toras", "mirela", "teo", "dorn", "pim"]
## Quem chega depois: [fase da campanha, missões vencidas].
const CHEGADA := {"kaia": [26, 0], "toras": [26, 0], "mirela": [26, 0], "teo": [26, 2], "dorn": [36, 4], "pim": [41, 6]}
## Fase que libera cada nível das obras: a mesma escada das missões.
const AT_SALA := [26, 31, 36, 41, 51, 66, 86, 101, 111, 131]
const DESCANSOS_DIA := 5
const NIVEL_MAX := 13


# ---------------- estado ----------------

static func agora() -> int:
	return int(Time.get_unix_time_from_system())


static func e() -> Dictionary:
	var g: Dictionary = GameData.guilda
	for k in [["herois", {}], ["viagens", {}], ["feitas", {}], ["salas", {}], ["lacos", {}], ["mat", {"carne": 2, "erva": 2, "minerio": 2}], ["vistos", {}], ["obras", {}], ["veste", {}], ["merc", {"dia": ""}]]:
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
		for q in hh["tal"].keys():
			if not str(q) in ["3", "6", "9"]:
				hh["tal"].erase(q)
	# 0.17: obras com tempo; a Mesa virou o Salão, que já começa de pé
	var sl: Dictionary = g["salas"]
	if sl.has("mesa"):
		sl["salao"] = maxi(1, int(sl["mesa"]))
		sl.erase("mesa")
	if int(sl.get("salao", 0)) < 1:
		sl["salao"] = 1
	g["mat"].erase("obra")
	# 0.17.1: material raro de cada missão; quem já venceu recebe o da primeira vez
	if typeof(g.get("sem")) != TYPE_DICTIONARY:
		g["sem"] = {}
		for m in g["feitas"]:
			if MISSOES.has(m) and int(g["feitas"][m].get("v", 0)) > 0:
				g["mat"][MISSOES[m]["raro"]] = int(g["mat"].get(MISSOES[m]["raro"], 0)) + 2
	return g


static func salva() -> void:
	GameData.save_game()


static func zera() -> void:
	GameData.guilda = {}
	salva()


## Fase da campanha liberada (151 = tudo vencido).
static func fase() -> int:
	return GameData.unlocked + (1 if GameData.act_done and GameData.unlocked >= 150 else 0)


static func liberada() -> bool:
	return fase() >= ABRE or not (GameData.guilda.get("herois", {}) as Dictionary).is_empty()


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
		if not tem(h) and fase() >= int(CHEGADA[h][0]) and vitorias() >= int(CHEGADA[h][1]):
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
	while n < nivel_max() and x >= xp_ate(n + 1):
		n += 1
	return n


## O Pátio decide até onde dá para subir. A experiência que sobra fica guardada.
static func nivel_max() -> int:
	return mini(NIVEL_MAX, 3 + sala("patio"))


static func forca(id: String) -> float:
	return 1.0 + 0.09 * (nivel(id) - 1)


## Nível do ofício: 1 a 3, sobe trabalhando no que sabe fazer.
static func oficio(id: String) -> int:
	var x := int(h(id)["pxp"])
	return 3 if x >= 30 else (2 if x >= 10 else 1)


static func talentos_livres(id: String) -> Array:
	return [3, 6, 9].filter(func(n): return nivel(id) >= n and not h(id)["tal"].has(str(n)))


## Aprimoramento escolhido? q = "3a", "6b"...
static func tal(id: String, q: String) -> bool:
	var t: Dictionary = h(id)["tal"]
	return t.has(q[0]) and int(t[q[0]]) == (0 if q[1] == "a" else 1)


## Aparência de agora: roupa de festa, a do aprimoramento do nível 3 ou a de sempre.
static func look(id: String) -> String:
	if str(e()["veste"].get(id, "")) == "ano" and GameData.skins.has(id + "_ano"):
		return id + "_ano"
	var t: Dictionary = h(id)["tal"]
	return id + ("_a" if int(t["3"]) == 0 else "_b") if t.has("3") else id


static func veste(id: String, q: String) -> void:
	e()["veste"][id] = q
	salva()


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
	return mini(5, int(e()["lacos"].get(par(a, b), 0)) )


# ---------------- ordem do dia ----------------

## O que dá para mandar fazer hoje: só o que já tem lugar de pé.
static func tarefas() -> Array:
	return COLETA + ITENS.filter(func(k): return sabe_fazer(k)) + (["treina"] if sala("patio") >= 1 else []) + (["obra"] if not em_obra().is_empty() else [])


static func sabe_fazer(k: String) -> bool:
	return sala(ITEM[k]["onde"]) >= int(ITEM[k]["nv"])


static func especialista(x: String, t: String) -> bool:
	return t in PROF[HEROIS[x]["prof"]]["faz"] or (t == "obra" and HEROIS[x]["papel"] == "tank")


## Segundos de um ciclo de trabalho.
static func ciclo(x: String, t: String) -> int:
	var s := 600.0 if t == "treina" else (1200.0 if t in COLETA else 2400.0)
	if especialista(x, t):
		s *= 0.5
		s /= 1.0 + 0.25 * (oficio(x) - 1)
	return int(s)


static func xp_treino() -> int:
	return (2 + sala("patio") / 2) * (2 if sala("patio") >= 5 else 1)


static func nome_tarefa(t: String) -> String:
	return Dados.NOME_TAREFA.get(t, t)


## Onde a pessoa está agora ("" = na estrada).
static func lugar_de(x: String) -> String:
	if fora(x):
		return ""
	if descansa_em(x) > 0 and h(x)["dorme"]:
		return "aloj" if sala("aloj") >= 1 else "salao"
	if not vistos("ordem"):
		return "salao"
	var t := str(h(x)["tar"])
	match t:
		"carne": return "mata"
		"erva": return "campina"
		"minerio": return "pedreira"
		"treina": return "patio"
		"obra": return e()["obras"].keys()[0] if not e()["obras"].is_empty() else "salao"
	return str(ITEM[t]["onde"]) if ITEM.has(t) and sala(ITEM[t]["onde"]) >= 1 else "salao"


static func vistos(k: String) -> bool:
	return e()["vistos"].has(k)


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
	return 99999 if k == "selo" or k in RAROS else (4 + sala("cozinha") / 2 if ITEM.has(k) else 12 + 3 * sala("cozinha"))


## Por que a tarefa não rende agora ("" = rende).
static func parado(x: String) -> String:
	var t := str(h(x)["tar"])
	if t == "treina":
		return TranslationServer.translate("Já está no nível máximo que o Pátio permite.") if nivel(x) >= nivel_max() and int(h(x)["xp"]) >= xp_ate(nivel_max() + 1) else ""
	if t == "obra":
		return "" if not em_obra().is_empty() else str(TranslationServer.translate("Nenhuma obra em andamento."))
	if tem_mat(t) >= cabe(t):
		return str(TranslationServer.translate("Despensa cheia: %s.")) % TranslationServer.translate(MAT[t][0])
	for k in ITEM.get(t, {}).get("custo", {}):
		if tem_mat(k) < int(ITEM[t]["custo"][k]):
			return str(TranslationServer.translate("Falta: %s.")) % TranslationServer.translate(MAT[k][0])
	return ""


static func trabalha(x: String) -> bool:
	return tem(x) and vistos("ordem") and not fora(x) and not (h(x)["dorme"] and descansa_em(x) > 0)


## Paga o trabalho feito desde a última vez. Devolve {"itens": {k: n}, "xp": {x: n}, "sobe": [], "oficio": []}.
static func acerta() -> Dictionary:
	var r := {"itens": {}, "xp": {}, "sobe": [], "oficio": []}
	var ag := agora()
	_anda_obras(ag)
	for volta in 4000:
		var q := ""
		var quando := ag + 1
		for x in todos():
			if not trabalha(x):
				continue
			if str(h(x)["tar"]) == "obra":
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
		var bonus := _acha_extra(q, t)
		for k in bonus:
			ganha(k, int(bonus[k]))
			r["itens"][k] = int(r["itens"].get(k, 0)) + int(bonus[k])
		if especialista(q, t):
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


## Achados de quem você conheceu melhor: de tantas em tantas unidades, vem algo a mais.
static func _acha_extra(x: String, t: String) -> Dictionary:
	var d := h(x)
	d["n_" + t] = int(d.get("n_" + t, 0)) + 1
	var n := int(d["n_" + t])
	if x == "kaia" and t == "carne" and sabe(x, 1) and n % 3 == 0:
		return {"erva": 1}
	if x == "toras" and t == "minerio" and sabe(x, 1) and n % 4 == 0:
		return {"selo": 2}
	if x == "teo" and t == "sopa" and sabe(x, 1) and n % 4 == 0:
		return {"sopa": 1}
	if x == "dorn" and t in ["amolar", "broquel"] and sabe(x, 1) and n % 4 == 0:
		return {t: 1}
	if x == "pim" and t == "erva" and sabe(x, 1) and n % 4 == 0:
		return {"oleo": 1}
	return {}


## A flor de Mirela: um antídoto por dia. Devolve true quando nasceu um agora.
static func flor_do_dia() -> bool:
	if not sabe("mirela", 0) or str(e().get("flor", "")) == Time.get_date_string_from_system():
		return false
	e()["flor"] = Time.get_date_string_from_system()
	ganha("antidoto", 1)
	return true


# ---------------- conversas na fogueira ----------------

## Já descobriu a i-ésima coisa sobre esta pessoa (0 a 4)?
static func sabe(x: String, i: int) -> bool:
	return tem(x) and int(e()["herois"][x].get("papo", 0)) > i


static func papo_pronto(x: String) -> bool:
	var n := int(h(x)["papo"])
	return tem(x) and not fora(x) and vitorias() >= 3 and n < 5 and nivel(x) >= [1, 2, 4, 6, 8][n] and agora() >= int(h(x)["papo_em"])


## Quem chama para conversar (um de cada vez): quem conversou menos.
static func chama() -> String:
	var q := todos().filter(papo_pronto)
	q.sort_custom(func(a, b): return int(h(a)["papo"]) < int(h(b)["papo"]))
	return q[0] if not q.is_empty() else ""


## Fecha a conversa: guarda a descoberta e dá o presente da resposta.
static func conversou(x: String, presente: String) -> void:
	acerta()
	h(x)["papo"] = int(h(x)["papo"]) + 1
	h(x)["papo_em"] = agora() + 7200
	_acorda(x, (1200 if presente == "sono" else 300) * (2 if sala("aloj") >= 4 else 1))
	if presente == "xp":
		h(x)["xp"] = int(h(x)["xp"]) + 15
	salva()


static func _acorda(x: String, s: int) -> void:
	if descansa_em(x) > 0:
		h(x)["cansa"] = maxi(agora(), int(h(x)["cansa"]) - s)
		if h(x)["dorme"]:
			h(x)["t0"] = int(h(x)["cansa"])


# ---------------- descanso rápido (o vídeo com prêmio entra aqui quando houver anúncios) ----------------

static func cansados() -> Array:
	return todos().filter(func(x): return not fora(x) and descansa_em(x) > 0)


static func rapidos_restam() -> int:
	var a: Dictionary = e()["anun"]
	if str(a["dia"]) != Time.get_date_string_from_system():
		a["dia"] = Time.get_date_string_from_system()
		a["n"] = 0
	return maxi(0, DESCANSOS_DIA - int(a["n"]))


## Corta pela metade o que falta para todos os cansados (menos de 5 min: ficam prontos).
static func descanso_rapido() -> void:
	acerta()
	rapidos_restam()
	e()["anun"]["n"] = int(e()["anun"]["n"]) + 1
	for x in cansados():
		var f := descansa_em(x)
		_acorda(x, f if f <= 300 else f / 2)
	salva()


# ---------------- encomendas, mercador e visitantes ----------------

const SEG_PEDIDO := 2400
const SEG_VISITA := 10800


## Quantas encomendas cabem no Portão.
static func vagas_pedido() -> int:
	var p := sala("portao")
	return 0 if p < 1 else (4 if p >= 7 else (3 if p >= 4 else 2))


static func _novo_pedido() -> Dictionary:
	var ks: Array = COLETA + ITENS.filter(func(k): return sabe_fazer(k))
	var usados: Array = e()["pedidos"].filter(func(p): return p.has("k")).map(func(p): return p["k"])
	ks = ks.filter(func(k): return not k in usados)
	var k: String = ks[randi() % ks.size()]
	var n := randi_range(1, 2) if ITEM.has(k) else mini(cabe(k), randi_range(3, 6) + sala("portao"))
	var v := int(ITEM[k]["vale"]) if ITEM.has(k) else int(VALE[k])
	return {"k": k, "n": n, "paga": int(ceil(v * n * (1.35 + 0.05 * sala("portao")))), "quem": randi() % QUEM.size(), "por": randi() % 2}


## Três encomendas por vez; a que sai dá lugar a outra depois de um tempo.
static func pedidos() -> Array:
	var p: Array = e()["pedidos"]
	while p.size() < vagas_pedido():
		p.append(_novo_pedido())
	for i in p.size():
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


## Limite de cada dia com o mercador, por material e por lado ("v" vende, "c" compra).
static func merc_max() -> int:
	return 8 + 2 * sala("portao")


static func merc_feito(lado: String, k: String) -> int:
	var m: Dictionary = e()["merc"]
	if str(m.get("dia", "")) != Time.get_date_string_from_system():
		m.clear()
		m["dia"] = Time.get_date_string_from_system()
	return int(m.get(lado + k, 0))


static func max_venda(k: String) -> int:
	return clampi(merc_max() - merc_feito("v", k), 0, tem_mat(k))


static func max_compra(k: String) -> int:
	return maxi(0, mini(mini(merc_max() - merc_feito("c", k), cabe(k) - tem_mat(k)), tem_mat("selo") / preco_compra(k)))


static func vende(k: String, n := 1) -> int:
	n = mini(n, max_venda(k))
	if n <= 0:
		return 0
	ganha(k, -n)
	ganha("selo", preco_venda(k) * n)
	e()["merc"]["v" + k] = merc_feito("v", k) + n
	salva()
	return n


static func compra(k: String, n := 1) -> int:
	n = mini(n, max_compra(k))
	if n <= 0:
		return 0
	ganha("selo", -preco_compra(k) * n)
	ganha(k, n)
	e()["merc"]["c" + k] = merc_feito("c", k) + n
	salva()
	return n


## Visitante de agora (-1 = ninguém). Fica o tempo que for preciso.
static func visitante() -> int:
	var v: Dictionary = e()["visitante"]
	if sala("portao") < 2:
		return -1
	if int(v["id"]) < 0 and agora() >= int(v["em"]):
		v["id"] = (int(v.get("ult", -1)) + 1) % VISITA.size()
	return int(v["id"])


static func atende(op: int) -> bool:
	var o: Array = VISITA[visitante()][2 + op]
	if not paga(o[1]):
		return false
	for k in o[2]:
		if k != "obra":
			ganha(k, int(o[2][k]))
		elif em_obra().is_empty():
			ganha("selo", maxi(2, int(o[2][k]) / 5))
		else:
			_adianta(em_obra()[0], int(o[2][k]) * 60)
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

static func prov_n() -> int:
	var c := sala("cozinha")
	return 9 - int(c >= 3) - int(c >= 6) - int(c >= 9)


## Itens melhores com a Oficina melhor.
static func item_n(k: String) -> int:
	var n := 30.0 if k == "antidoto" and sabe("mirela", 1) else float(ITEM[k]["n"])
	return int(round(n * (1.0 + 0.05 * sala("oficina"))))


static func item_diz(k: String) -> String:
	var t := str(TranslationServer.translate(ITEM[k]["diz"]))
	return t % item_n(k) if "%d" in t else t


# ---------------- obras ----------------

static func sala(id: String) -> int:
	return int(e()["salas"].get(id, 0))


## Nível mais alto que a campanha já permite.
static func teto_sala() -> int:
	return AT_SALA.filter(func(a): return fase() >= a).size()


static func custo_sala(id: String) -> Dictionary:
	var n := mini(9, sala(id))
	var c := {"selo": [20, 45, 75, 110, 150, 195, 245, 300, 360, 430][n], SALAS[id]["mat"]: 4 + 2 * n}
	c.merge(SALAS[id]["raros"][n])
	return c


static func seg_obra(id: String) -> int:
	return 60 if id == "cozinha" and sala(id) == 0 else int(Dados.SEG_OBRA[mini(9, sala(id))])


static func vagas_obra() -> int:
	return 2 if sala("salao") >= 6 else 1


## Obras que ainda correm (as prontas esperam a inauguração).
static func em_obra() -> Array:
	return e()["obras"].keys().filter(func(id): return float(e()["obras"][id]["resta"]) > 0.0)


static func pronta(id: String) -> bool:
	return e()["obras"].has(id) and float(e()["obras"][id]["resta"]) <= 0.0


## As construções aparecem uma de cada vez: a próxima só depois da anterior de pé.
static func sala_aparece(id: String) -> bool:
	if sala(id) >= 1 and id != "salao":
		return true
	if vitorias() < 1:
		return false
	var i := Dados.ORD_SALA.find(id)
	return Dados.ORD_SALA.slice(0, i).all(func(x): return sala(x) >= 1)


## Por que não dá para começar ("" = dá).
static func trava_obra(id: String) -> String:
	if e()["obras"].has(id):
		return "Já está em obra."
	if sala(id) >= Dados.NIVEL_SALA:
		return "No nível máximo."
	if sala(id) >= teto_sala():
		return str(TranslationServer.translate("O próximo nível abre na fase %d da campanha.")) % AT_SALA[mini(9, sala(id))]
	if e()["obras"].size() >= vagas_obra():
		return "Uma obra por vez. Termine a outra primeiro." if vagas_obra() == 1 else "Duas obras por vez. Termine uma primeiro."
	for k in custo_sala(id):
		if tem_mat(k) < int(custo_sala(id)[k]):
			return str(TranslationServer.translate("Falta: %s.")) % TranslationServer.translate(MAT[k][0])
	return ""


static func comeca_obra(id: String) -> bool:
	if trava_obra(id) != "":
		return false
	acerta()
	var s := seg_obra(id)
	paga(custo_sala(id))
	e()["obras"][id] = {"tot": s, "resta": float(s), "t": agora()}
	salva()
	return true


## Quem ajuda: cada pessoa soma 50% de velocidade; Tank soma 100%.
static func ajudantes() -> Array:
	return todos().filter(func(x): return str(h(x)["tar"]) == "obra" and trabalha(x))


static func vel_obra() -> float:
	var v := 1.0
	var aj := ajudantes()
	for x in aj:
		v += 1.0 if HEROIS[x]["papel"] == "tank" else 0.5
	if "dorn" in aj and aj.size() > 1 and sabe("dorn", 2):
		v += 0.5
	return v


static func falta_obra(id: String) -> int:
	return int(ceil(float(e()["obras"].get(id, {"resta": 0})["resta"]) / vel_obra()))


static func _anda_obras(ag: int) -> void:
	var v := vel_obra() - 1.0
	for id in em_obra():
		var o: Dictionary = e()["obras"][id]
		var dt := maxf(0.0, ag - int(o["t"]))
		# quem ainda descansava só ajudou depois de acordar
		var aj := ajudantes()
		var dorm := 0.0
		for x in aj:
			dorm = maxf(dorm, float(int(h(x)["t0"]) - int(o["t"])))
		o["resta"] = maxf(0.0, float(o["resta"]) - dt - v * maxf(0.0, dt - maxf(0.0, dorm)))
		o["t"] = ag


static func _adianta(id: String, s: int) -> void:
	if e()["obras"].has(id):
		e()["obras"][id]["resta"] = maxf(0.0, float(e()["obras"][id]["resta"]) - s)
		salva()


## A fita é cortada: o nível passa a valer.
static func inaugura(id: String) -> void:
	acerta()
	e()["obras"].erase(id)
	e()["salas"][id] = sala(id) + 1
	if em_obra().is_empty():      # quem estava na obra volta ao ofício
		for x in todos():
			if str(h(x)["tar"]) == "obra":
				h(x)["tar"] = tarefa_padrao(x)
				h(x)["t0"] = maxi(agora(), int(h(x)["t0"]))
	salva()


static func tarefa_padrao(x: String) -> String:
	for t in PROF[HEROIS[x]["prof"]]["faz"]:
		if t in tarefas():
			return t
	return "erva" if HEROIS[x]["prof"] in ["alquimista", "cozinheiro"] else "minerio"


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


## Desenho da construção no nível de agora (0 = ruína).
static func fase_arte(id: String) -> int:
	var n := sala(id)
	var mx := int(SALAS[id]["looks"])
	return 0 if n == 0 else (clampi(1 + (n - 1) / 2, 1, mx) if mx > 2 else (1 if n < 4 else 2))


## Capricho do interior: 1 a 3.
static func capricho(id: String) -> int:
	return 1 if sala(id) < 3 else (2 if sala(id) < 6 else 3)


static func erguido() -> float:
	var n := 0
	for q in SALAS:
		n += mini(4, sala(q))
	return n / 24.0


## Descanso: 60% do tempo da missão, e menos com o Alojamento melhor. Quem dorme descansa em metade disso.
static func seg_descanso(m: String, x := "") -> int:
	var s := clampf(dura(m) * 0.6, 300.0, 12960.0) * (1.0 - 0.06 * sala("aloj"))
	if x == "toras" and sabe(x, 2):
		s *= 0.5
	return int(s)


# ---------------- material raro: liga cada missão às obras ----------------

## Em que missão ele cai.
static func onde_cai(k: String) -> String:
	for m in LISTA:
		if MISSOES[m]["raro"] == k:
			return m
	return ""


## Chance (%) de cair na próxima vitória. A primeira é certa, e depois de uma vez sem cair também.
static func chance_raro(m: String) -> int:
	return 100 if int(feita(m)["v"]) == 0 or e()["sem"].has(m) else 45 + 15 * estrelas(m)


## Obras que já podem começar e pedem este material: [[construção, tem, precisa]].
static func serve_para(k: String) -> Array:
	var out := []
	for id in Dados.ORD_SALA:
		if sala_aparece(id) and sala(id) < teto_sala() and not e()["obras"].has(id) and custo_sala(id).has(k):
			out.append([id, tem_mat(k), int(custo_sala(id)[k])])
	return out


## O que tem não chega para tudo o que as obras de agora pedem?
static func procura(m: String) -> bool:
	var k: String = MISSOES[m]["raro"]
	return tem_mat(k) < serve_para(k).reduce(func(a, q): return a + q[2], 0)


# ---------------- missões ----------------

static func feita(m: String) -> Dictionary:
	var f: Dictionary = e()["feitas"]
	if not f.has(m):
		f[m] = {"v": 0, "est": [false, false, false]}
	return f[m]


static func estrelas(m: String) -> int:
	return feita(m)["est"].filter(func(x): return bool(x)).size()


## Aberta: a campanha já passou por lá e a missão anterior foi vencida (uma novidade de cada vez).
static func aberta(m: String) -> bool:
	var i := LISTA.find(m)
	return int(feita(m)["v"]) > 0 or (fase() >= int(MISSOES[m]["at"]) and (i == 0 or int(feita(LISTA[i - 1])["v"]) > 0))


## A próxima que ainda não abriu ("" = todas abertas).
static func proxima() -> String:
	for m in LISTA:
		if not aberta(m):
			return m
	return ""


static func equipes() -> int:
	return 2 if sala("salao") >= 3 else 1


static func salario(m: String, equipe: Array) -> int:
	return int(MISSOES[m]["salario"]) / (2 if "kaia" in equipe and sabe("kaia", 2) else 1)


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
		return "Só uma equipe por vez. O Salão no nível 3 libera a segunda." if equipes() == 1 else "Só duas equipes por vez."
	if equipe.size() < 3:
		return "Escolha 3 heróis."
	for x in equipe:
		if not livre(x):
			return str(TranslationServer.translate("%s ainda descansa.")) % TranslationServer.translate(HEROIS[x]["nome"])
	if int(e()["selo"]) < salario(m, equipe):
		return "Faltam selos para o pagamento."
	return ""


static func parte(m: String, equipe: Array, moch: Array = []) -> bool:
	if trava(m, equipe) != "":
		return false
	ganha("selo", -salario(m, equipe))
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
	var antes := LISTA.filter(aberta)
	var f := feita(m)
	var primeira := int(f["v"]) == 0
	var caiu := 2 if primeira else int(randi() % 100 < chance_raro(m))
	var r := {"itens": {}, "sobe": [], "oficio": [], "novas": 0, "primeira": primeira, "lacos": []}
	if primeira:
		est[1] = false        # "sem poderes" só conta depois da primeira vitória
	for i in 3:
		if bool(est[i]) and not bool(f["est"][i]):
			f["est"][i] = true
			r["novas"] += 1
	f["v"] = int(f["v"]) + 1
	r["itens"]["selo"] = int(d["paga"] * (1.0 + 0.04 * (sala("salao") - 1))) + 10 * int(r["novas"])
	for k in d["mat"]:
		r["itens"][k] = int(d["mat"][k])
	for k in r["itens"]:
		ganha(k, int(r["itens"][k]))
	if not primeira and caiu > 0 and bool(est[2]):
		caiu += 1             # desafio cumprido nesta luta: vem um a mais
	if caiu > 0:
		e()["sem"].erase(m)
		ganha(d["raro"], caiu)
	else:
		e()["sem"][m] = 1
	r["raro"] = [d["raro"], caiu]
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
	_cansa(equipe, m)
	fim_viagem(m)
	r["abriu"] = LISTA.filter(func(q): return aberta(q) and not antes.has(q))
	return r


static func _cansa(equipe: Array, m: String) -> void:
	var ninar: float = 0.75 if equipe.has("mirela") and sabe("mirela", 2) else 1.0
	for x in equipe:
		h(x)["cansa"] = agora() + int(seg_descanso(m, x) * ninar) / 2      # volta e já descansa (2x mais rápido)
		h(x)["dorme"] = true
		h(x)["t0"] = h(x)["cansa"]


## Voltaram sem vencer: descansam, ninguém morre e nada se perde além do pagamento.
static func volta_sem(m: String, usados: Array = []) -> void:
	_guarda(m, usados)
	var v := viagem(m)
	_cansa(v.get("equipe", []), m)
	fim_viagem(m)


static func descansa_ja() -> void:
	for x in todos():
		h(x)["cansa"] = 0
		h(x)["t0"] = mini(int(h(x)["t0"]), agora())
	salva()


static func tempo(s: int) -> String:
	if s >= 3600:
		return str(TranslationServer.translate("%d h %02d min")) % [s / 3600, (s % 3600) / 60] if s % 3600 >= 60 else str(TranslationServer.translate("%d h")) % (s / 3600)
	if s >= 60:
		return str(TranslationServer.translate("%d min")) % int(ceil(s / 60.0))
	return str(TranslationServer.translate("%d s")) % s


# ---------------- novidades: o que ainda não foi conferido ----------------

## Chaves: "m_<missão>", "s_<construção>".
static func novidades() -> Array:
	var out := []
	if todos().is_empty():
		return out
	for m in LISTA:
		if aberta(m) and int(feita(m)["v"]) == 0 and not vistos("nv_m_" + m) and viagem(m).is_empty():
			out.append("m_" + m)
	for q in Dados.ORD_SALA:
		if sala_aparece(q) and not vistos("nv_s_" + q) and (sala(q) == 0 or q == "salao"):
			out.append("s_" + q)
	return out


static func conferiu(k: String) -> void:
	if not vistos("nv_" + k):
		e()["vistos"]["nv_" + k] = 1
		salva()


## Coisas prontas, esperando um toque: equipe que chegou, obra pronta, visita na porta, aprimoramento.
static func esperando() -> int:
	if todos().is_empty():
		return 0
	var n := LISTA.filter(func(m): return not viagem(m).is_empty() and falta(m) <= 0).size()
	acerta()
	n += e()["obras"].keys().filter(pronta).size()
	n += int(visita() != "")
	n += todos().filter(func(x): return not talentos_livres(x).is_empty()).size()
	return n


# ---------------- Ano-Novo ----------------

## De 1 a 3 de janeiro.
static func festa() -> bool:
	if GameData.args.has("festa"):
		return true
	var d := Time.get_date_dict_from_system()
	return int(d["month"]) == 1 and int(d["day"]) <= 3


## Quem entra na festa ganha as roupas brancas. Devolve true na primeira vez.
static func ganha_roupas() -> bool:
	if not festa() or GameData.skins.has("teo_ano"):
		return false
	for x in ["teo", "mirela"]:
		GameData.skins[x + "_ano"] = 1
		e()["veste"][x] = "ano"
	salva()
	return true
