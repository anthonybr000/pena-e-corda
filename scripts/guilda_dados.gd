extends RefCounted
## Dados e textos da guilda. As regras ficam em guilda.gd.

const PAPEL := {
	"dps": {"nome": "DPS", "diz": "Causa o dano da equipe", "cor": Color("ff8a78")},
	"tank": {"nome": "Tank", "diz": "Segura os golpes", "cor": Color("8fc0ff")},
	"suporte": {"nome": "Suporte", "diz": "Cura e limpa males", "cor": Color("93e39a")},
}
## peca = coluna no atlas (0 a 9 em peca_guilda, 10 em diante em peca_guilda2).
const HEROIS := {
	"kaia": {"nome": "Kaia", "titulo": "Duelista", "papel": "dps", "cor": Color("ff4b5c"), "peca": 0, "prof": "cacador",
		"p1": ["Corte Veloz", "Golpe rápido que corta até 4 teias."],
		"p2": ["Dança das Lâminas", "Muito dano num inimigo e corta todas as teias."],
		"chega": "Ouvi dizer que aqui pagam por trabalho bem-feito. Eu só faço desse tipo."},
	"toras": {"nome": "Toras", "titulo": "Guarda-Portão", "papel": "tank", "cor": Color("3f8cff"), "peca": 2, "prof": "minerador",
		"p1": ["Erguer Escudo", "Escudo para o grupo."],
		"p2": ["Comigo!", "Escudo grande e provoca: os 2 próximos golpes vão nele, pela metade e sem mal nenhum."],
		"chega": "Guardei este portão a vida toda. Ele caiu. Quero ajudar a pôr de pé."},
	"mirela": {"nome": "Mirela", "titulo": "Jardineira", "papel": "suporte", "cor": Color("4fcf5a"), "peca": 4, "prof": "alquimista",
		"p1": ["Orvalho", "Cura, acorda e limpa veneno e ferimentos."],
		"p2": ["Jardim Sereno", "Cura muito, limpa todos os males e protege contra novos por 3 jogadas."],
		"chega": "A terra queimada é a que mais precisa de flor. Posso ficar?"},
	"teo": {"nome": "Téo", "titulo": "Bardo", "papel": "suporte", "cor": Color("ff62b8"), "peca": 5, "prof": "cozinheiro",
		"p1": ["Canção Leve", "Cura um pouco, acorda, solta poderes travados e dá carga aos outros dois."],
		"p2": ["Hino da Guilda", "Todos causam +40% de dano por 3 jogadas e ganham muita carga."],
		"chega": "Uma guilda sem canção é só gente andando junta. E eu também cozinho!"},
	"dorn": {"nome": "Dorn", "titulo": "Ferreiro", "papel": "tank", "cor": Color("2fb9b4"), "peca": 3, "prof": "ferreiro",
		"p1": ["Martelada", "Dano que quebra couraças e dá um pouco de escudo."],
		"p2": ["Bigorna", "Atordoa: todos os inimigos perdem 2 jogadas. Também dá escudo."],
		"chega": "Porta boa não se joga fora. Esta virou meu escudo. Onde eu bato?"},
	"pim": {"nome": "Pim", "titulo": "Foguetista", "papel": "dps", "cor": Color("ff8a1f"), "peca": 1, "prof": "herborista",
		"p1": ["Estopim", "Dano em todos os inimigos."],
		"p2": ["Kabum!", "Muito dano em todos e solta teias, pedras e gelo do tabuleiro."],
		"chega": "Goblin entra? Prometo só explodir o que vocês mandarem!"},
}

const PROF := {
	"cacador": {"nome": "Caçadora", "faz": ["carne"], "diz": "Traz carne na metade do tempo."},
	"minerador": {"nome": "Minerador", "faz": ["minerio"], "diz": "Traz minério na metade do tempo."},
	"herborista": {"nome": "Herborista", "faz": ["erva"], "diz": "Traz ervas na metade do tempo."},
	"cozinheiro": {"nome": "Cozinheiro", "faz": ["sopa"], "diz": "Faz sopa na metade do tempo."},
	"alquimista": {"nome": "Alquimista", "faz": ["antidoto", "oleo"], "diz": "Faz antídoto e óleo na metade do tempo."},
	"ferreiro": {"nome": "Ferreiro", "faz": ["amolar", "broquel"], "diz": "Faz pedra de amolar e broquel na metade do tempo."},
}
const MAT := {"carne": ["Carne", "it_g_carne"], "erva": ["Erva", "it_erva_lua"], "minerio": ["Minério", "it_ferro"], "selo": ["Selos", "it_selo"],
	"sopa": ["Sopa", "it_g_sopa"], "antidoto": ["Antídoto", "it_g_antidoto"], "amolar": ["Pedra de amolar", "it_g_amolar"], "oleo": ["Óleo", "it_g_oleo"], "broquel": ["Broquel", "it_g_broquel"],
	"la": ["Lã do Vale", "it_r_la"], "seda": ["Fio de seda", "it_r_seda"], "prego": ["Ferragens", "it_r_prego"], "viga": ["Viga reforçada", "it_r_viga"], "vidro": ["Vidro do farol", "it_r_vidro"], "eco": ["Cristal sonoro", "it_r_eco"], "cera": ["Cera de abelha", "it_r_cera"], "gelo": ["Gelo eterno", "it_r_gelo"], "brasa": ["Brasa viva", "it_r_brasa"], "corrente": ["Corrente das celas", "it_r_corrente"], "esporo": ["Cogumelo dourado", "it_r_esporo"]}
## Materiais raros: cada um só cai em uma missão, e as obras pedem (MISSOES[m]["raro"], SALAS[id]["raros"]).
const RAROS := ["la", "seda", "prego", "viga", "vidro", "eco", "cera", "gelo", "brasa", "corrente", "esporo"]
## Itens da mochila: o que fazem, o custo, e em que nível da Oficina aparecem (sopa e antídoto são da Cozinha).
const ITEM := {
	"sopa": {"diz": "Cura %d do grupo.", "n": 34, "custo": {"carne": 1, "erva": 1}, "vale": 7, "onde": "cozinha", "nv": 1},
	"antidoto": {"diz": "Limpa veneno e ferimentos, acorda e cura %d.", "n": 12, "custo": {"erva": 2}, "vale": 7, "onde": "cozinha", "nv": 1},
	"amolar": {"diz": "+%d%% de dano por 4 jogadas.", "n": 25, "custo": {"minerio": 2}, "vale": 9, "onde": "oficina", "nv": 1},
	"oleo": {"diz": "Solta teias, pedras e gelo e atrasa os inimigos em 1 jogada.", "n": 0, "custo": {"erva": 1, "minerio": 1}, "vale": 9, "onde": "oficina", "nv": 2},
	"broquel": {"diz": "Escudo de %d para o grupo.", "n": 45, "custo": {"minerio": 2, "carne": 1}, "vale": 11, "onde": "oficina", "nv": 3},
}
const ITENS := ["sopa", "antidoto", "amolar", "oleo", "broquel"]
const COLETA := ["carne", "erva", "minerio"]
const VALE := {"carne": 2, "erva": 2, "minerio": 3}
const NOME_TAREFA := {"carne": "Caçar", "erva": "Colher ervas", "minerio": "Minerar", "obra": "Ajudar na obra", "treina": "Treinar", "sopa": "Fazer sopa", "antidoto": "Fazer antídoto", "amolar": "Fazer pedra de amolar", "oleo": "Fazer óleo", "broquel": "Fazer broquel"}

## Perigos: o que fazem e as respostas.
const PERIGO := {
	"golpe": {"nome": "Golpe", "art": "ui_fisico", "diz": "Golpe simples.", "papel": "tank", "resp": "Escudo segura."},
	"bote": {"nome": "Bote", "art": "ui_fisico", "diz": "Golpe muito forte, avisado antes.", "papel": "tank", "resp": "Tank segura. Junte escudo antes, ou use um broquel."},
	"veneno": {"nome": "Veneno", "art": "ic_veneno", "diz": "Envenena um herói: o grupo perde saúde a cada jogada.", "papel": "suporte", "resp": "Suporte limpa. Antídoto na mochila também."},
	"teia": {"nome": "Teia", "art": "pg_teia", "diz": "Prende peças do tabuleiro.", "papel": "dps", "resp": "DPS corta. Conjuntos ao lado e óleo também soltam."},
	"furto": {"nome": "Furto", "art": "ui_bolsa", "diz": "Rouba a carga do herói mais carregado.", "papel": "tank", "resp": "Gaste o poder antes, ou provoque com o Tank."},
	"mira": {"nome": "Flecha certeira", "art": "ui_espada", "diz": "Mira o mais fraco e fere: a peça dele para de funcionar por 3 jogadas.", "papel": "suporte", "resp": "Escudo cheio segura a flecha. Suporte cura o ferido."},
	"pedra": {"nome": "Pedrada", "art": "pedra", "diz": "Joga pedras no tabuleiro. Elas ocupam o lugar das peças.", "papel": "dps", "resp": "Conjuntos ao lado quebram a pedra. Óleo e os poderes de Pim também."},
	"sono": {"nome": "Canto de ninar", "art": "ic_sono", "diz": "Um herói dorme por 3 jogadas: a peça e os poderes dele param.", "papel": "suporte", "resp": "Suporte acorda. O Tank provocando também evita."},
	"dreno": {"nome": "Mordida que cura", "art": "ui_saude", "diz": "O que passar pelo escudo vira saúde para o inimigo, em dobro.", "papel": "tank", "resp": "Com escudo cheio, a mordida não cura nada."},
	"gelo": {"nome": "Sopro gelado", "art": "ui_gelo", "diz": "Congela peças do tabuleiro.", "papel": "dps", "resp": "Conjuntos ao lado quebram o gelo. A fogueira derrete tudo."},
	"brasa": {"nome": "Brasas", "art": "ic_fogo", "diz": "O grupo pega fogo: perde saúde a cada jogada até apagar.", "papel": "suporte", "resp": "Baldes apagam. Qualquer cura de poder também."},
	"couro": {"nome": "Couro grosso", "art": "eq_escudo", "diz": "As peças causam metade do dano até o couro abrir.", "papel": "dps", "resp": "Qualquer poder de dano abre o couro."},
	"rugido": {"nome": "Rugido", "art": "ui_cadeado", "diz": "Trava os poderes de todos por 2 jogadas.", "papel": "suporte", "resp": "Téo solta na hora. Ou use os poderes antes."},
}

## Missões, na ordem em que aparecem. at = fase da campanha que libera; seg = viagem; grau = tamanho do desafio.
## seq = o que cada inimigo faz: [perigo, jogadas até fazer, dano].
const LISTA := ["celeiro", "ninho", "estrada", "ponte", "farol", "cristal", "urso", "cume", "cinzas", "celas", "mina"]
const MISSOES := {
	"celeiro": {"at": 26, "nome": "Barulho no celeiro", "lugar": "Fazenda do Vale", "seg": 300, "seg1": 45, "regiao": 4, "peca": 10, "pg": "ovelha", "cor": Color("dfe8ff"), "obj": "Ovelhas", "obj_n": 11,
		"pedido": "Um lobo ronda o celeiro e as ovelhas fugiram. Ninguém dorme aqui faz três noites.",
		"obj_diz": "Junte ovelhas: a cada 11, uma volta para o curral e anima o grupo, que recupera saúde.",
		"obj_ok": "Ovelha salva! (%d de 3)", "desafio": "Salvar as 3 ovelhas", "salario": 0, "paga": 34, "mat": {"erva": 4}, "raro": "la", "xp": 40,
		"inimigos": [{"nome": "Lobo faminto", "look": "lobo", "big": 1.15, "hp": 430, "seq": [["golpe", 2, 18], ["golpe", 2, 22], ["bote", 3, 58]]}],
		"perigos": ["bote"], "final": "O lobo foi embora com um osso na boca. As ovelhas contaram o resto da noite em voz alta."},
	"ninho": {"at": 31, "nome": "O ninho da Tecelã", "lugar": "Grutas do bosque", "seg": 600, "seg1": 240, "regiao": 10, "peca": 6, "pg": "casulo", "cor": Color("b79af2"), "obj": "Aldeões", "obj_n": 11,
		"pedido": "Três aldeões sumiram perto das grutas. Só voltaram os fios de seda.",
		"obj_diz": "Junte casulos: a cada 11, um aldeão se solta, cura o grupo e joga uma pedra na aranha.",
		"obj_ok": "Aldeão solto! (%d de 3)", "desafio": "Soltar os 3 aldeões", "salario": 10, "paga": 40, "mat": {"minerio": 4}, "raro": "seda", "xp": 50,
		"inimigos": [{"nome": "Tecelã", "look": "aranha", "big": 1.55, "hp": 900, "seq": [["veneno", 2, 24], ["teia", 2, 20], ["bote", 3, 112]]}],
		"perigos": ["veneno", "teia", "bote"], "final": "Os três voltaram para casa enrolados em seda. Dizem que nunca dormiram tão bem."},
	"estrada": {"at": 36, "nome": "Emboscada na estrada", "lugar": "Estrada de Alcor", "seg": 1200, "seg1": 480, "regiao": 4, "peca": 7, "pg": "caixa", "cor": Color("e0a35c"), "obj": "Cargas", "obj_n": 11,
		"pedido": "Dois ladrões param toda carroça que vem de Alcor. A comida da vila está com eles.",
		"obj_diz": "Junte caixas: a cada 11, uma carga volta para vocês e vira escudo.",
		"obj_ok": "Carga recuperada! (%d de 3)", "desafio": "Recuperar as 3 cargas", "salario": 12, "paga": 48, "mat": {"carne": 6}, "raro": "prego", "xp": 60,
		"inimigos": [
			{"nome": "Olho-Torto", "look": "batedor", "big": 1.0, "hp": 490, "seq": [["golpe", 2, 26], ["furto", 3, 18]]},
			{"nome": "Mira-Fina", "look": "arqueiro", "big": 1.0, "hp": 440, "seq": [["mira", 3, 42], ["golpe", 2, 24]]}],
		"perigos": ["furto", "mira"], "final": "Olho-Torto pediu emprego. Mira-Fina pediu desculpas. As carroças só pediram passagem."},
	"ponte": {"at": 41, "nome": "Pedágio de goblin", "lugar": "Ponte do Desfiladeiro", "seg": 1800, "seg1": 900, "regiao": 5, "peca": 11, "pg": "tabua", "cor": Color("e0a35c"), "obj": "Tábuas", "obj_n": 11,
		"pedido": "Dois goblins desmontaram a ponte e cobram pedágio pela falta dela.",
		"obj_diz": "Junte tábuas: a cada 11, um pedaço da ponte volta ao lugar, e cai na cabeça deles.",
		"obj_ok": "Ponte consertada! (%d de 3)", "desafio": "Consertar a ponte toda", "salario": 14, "paga": 56, "mat": {"minerio": 6}, "raro": "viga", "xp": 70,
		"inimigos": [
			{"nome": "Tranca-Ponte", "look": "goblin_guerreiro", "big": 1.0, "hp": 720, "seq": [["pedra", 2, 18], ["golpe", 2, 38]]},
			{"nome": "Conta-Moeda", "look": "goblin_xama", "big": 1.0, "hp": 590, "seq": [["veneno", 3, 24], ["furto", 3, 26]]}],
		"perigos": ["pedra", "furto", "veneno"], "final": "A ponte ficou melhor do que antes. Os goblins foram os primeiros a atravessar, de graça."},
	"farol": {"at": 51, "nome": "A voz da maré", "lugar": "Enseada do farol", "seg": 2700, "seg1": 1500, "regiao": 7, "peca": 12, "pg": "lampada", "cor": Color("ffd86a"), "obj": "Lampiões", "obj_n": 11,
		"pedido": "Toda noite uma voz canta no mar, e os pescadores acordam na água. Ajudem!",
		"obj_diz": "Junte lampiões: a cada 11, a luz acorda todo mundo e queima a névoa do espectro.",
		"obj_ok": "Mais uma luz! (%d de 3)", "desafio": "Acender as 3 luzes", "salario": 16, "paga": 64, "mat": {"carne": 8}, "raro": "vidro", "xp": 82,
		"inimigos": [{"nome": "Voz da Maré", "look": "espectro", "big": 1.25, "hp": 1900, "seq": [["sono", 2, 26], ["golpe", 2, 48], ["bote", 3, 150]]}],
		"perigos": ["sono", "bote"], "final": "A voz só queria companhia. Agora canta baixinho, e a vila inteira dorme embalada."},
	"cristal": {"at": 66, "nome": "Asas no escuro", "lugar": "Mina de cristal", "seg": 3600, "seg1": 2400, "regiao": 10, "peca": 13, "pg": "cristal", "cor": Color("c07aff"), "obj": "Cristais", "obj_n": 11,
		"pedido": "Os cristais acenderam e acordaram dois morcegos do tamanho de uma mesa.",
		"obj_diz": "Junte cristais: a cada 11, a luz deles dá carga aos três heróis.",
		"obj_ok": "Cristal aceso! (%d de 3)", "desafio": "Acender os 3 cristais", "salario": 18, "paga": 74, "mat": {"minerio": 9}, "raro": "eco", "xp": 94,
		"inimigos": [
			{"nome": "Asa-Rota", "look": "morcego", "big": 1.25, "hp": 900, "seq": [["dreno", 2, 34], ["golpe", 2, 38]]},
			{"nome": "Meia-Noite", "look": "morcego", "big": 1.4, "hp": 1000, "seq": [["dreno", 3, 48], ["mira", 3, 56]]}],
		"perigos": ["dreno", "mira"], "final": "Os morcegos ganharam uma gruta escura só deles. Pim deixou um cobertor na entrada."},
	"urso": {"at": 86, "nome": "O urso da caverna", "lugar": "Encosta fria", "seg": 5400, "seg1": 3600, "regiao": 11, "peca": 8, "pg": "mel", "cor": Color("ffb52e"), "obj": "Mel", "obj_n": 11,
		"pedido": "Um urso enorme tomou a mina de ferro. Não queremos machucá-lo. Só mandar embora.",
		"obj_diz": "Junte mel: a cada 11, o urso para e come. Ele perde 2 jogadas.",
		"obj_ok": "Pausa para o mel! (%d de 3)", "desafio": "Meia saúde no fim", "salario": 20, "paga": 86, "mat": {"erva": 10}, "raro": "cera", "xp": 106,
		"inimigos": [{"nome": "Rochedo", "look": "urso_caverna", "big": 1.2, "hp": 2900, "seq": [["couro", 1, 0], ["golpe", 2, 74], ["rugido", 2, 50], ["bote", 3, 200]]}],
		"perigos": ["couro", "rugido", "bote"], "final": "Rochedo desceu a encosta com dois potes de mel e sem olhar para trás."},
	"cume": {"at": 101, "nome": "O guardião esquecido", "lugar": "Trilha dos Vigias", "seg": 7200, "seg1": 5400, "regiao": 17, "peca": 14, "pg": "lenha", "cor": Color("ff9a3a"), "obj": "Fogueiras", "obj_n": 11,
		"pedido": "O inverno acabou, mas um guardião de gelo não ficou sabendo. A trilha segue fechada.",
		"obj_diz": "Junte lenha: a cada 11, uma fogueira derrete todo o gelo do tabuleiro e aquece o grupo.",
		"obj_ok": "Fogueira acesa! (%d de 3)", "desafio": "Acender as 3 fogueiras", "salario": 22, "paga": 98, "mat": {"carne": 11}, "raro": "gelo", "xp": 118,
		"inimigos": [{"nome": "Último Inverno", "look": "guardiao_gelo", "big": 1.15, "hp": 2700, "seq": [["gelo", 2, 34], ["golpe", 2, 60], ["rugido", 2, 42], ["bote", 3, 165]]}],
		"perigos": ["gelo", "rugido", "bote"], "final": "Quando o gelo rachou, havia uma pena cinzenta lá dentro. Toras guardou no salão."},
	"cinzas": {"at": 111, "nome": "Fagulha", "lugar": "Pasto em cinzas", "seg": 10800, "seg1": 7200, "regiao": 19, "peca": 15, "pg": "balde", "cor": Color("6ab4f0"), "obj": "Baldes", "obj_n": 11,
		"pedido": "Um auroque corre em chamas pelo pasto. Não é maldade: ele está com medo.",
		"obj_diz": "Junte baldes: a cada 11, a água apaga o fogo do grupo e esfria o bicho.",
		"obj_ok": "Água nele! (%d de 3)", "desafio": "Usar os 3 baldes", "salario": 24, "paga": 112, "mat": {"erva": 12}, "raro": "brasa", "xp": 130,
		"inimigos": [{"nome": "Fagulha", "look": "auroque_brasa", "big": 1.15, "hp": 3700, "seq": [["brasa", 2, 34], ["golpe", 2, 72], ["brasa", 2, 40], ["bote", 3, 195]]}],
		"perigos": ["brasa", "bote"], "final": "Sem as chamas, Fagulha era só um bezerro grande e assustado. Agora mora na fazenda."},
	"celas": {"at": 131, "nome": "A última cela", "lugar": "Toca dos goblins", "seg": 14400, "seg1": 10800, "regiao": 22, "peca": 16, "pg": "chave", "cor": Color("ffd05a"), "obj": "Chaves", "obj_n": 11,
		"pedido": "O velho rei caiu, mas os carcereiros não largaram as chaves. Ainda tem gente lá dentro.",
		"obj_diz": "Junte chaves: a cada 11, uma cela se abre e o preso ajuda na luta.",
		"obj_ok": "Cela aberta! (%d de 3)", "desafio": "Abrir as 3 celas", "salario": 26, "paga": 128, "mat": {"minerio": 13}, "raro": "corrente", "xp": 142,
		"inimigos": [
			{"nome": "Tranca", "look": "goblin_guerreiro", "big": 1.15, "hp": 1900, "seq": [["pedra", 2, 26], ["bote", 3, 105]]},
			{"nome": "Cochicho", "look": "goblin_xama", "big": 1.1, "hp": 1600, "seq": [["sono", 3, 26], ["furto", 2, 26], ["veneno", 3, 26]]}],
		"perigos": ["pedra", "sono", "furto", "veneno"], "final": "Eram três presos e um gato. O gato já tinha a chave o tempo todo."},
	"mina": {"at": 147, "nome": "O que cresce no fundo", "lugar": "Mina Velha", "seg": 21600, "seg1": 14400, "regiao": 25, "peca": 12, "pg": "lampada", "cor": Color("ffd86a"), "obj": "Lampiões", "obj_n": 11,
		"pedido": "Dois ladrões ficaram para trás na mina, e os fungos tomaram conta deles. Tragam os dois de volta.",
		"obj_diz": "Junte lampiões: a cada 11, a luz limpa todos os males e queima os fungos.",
		"obj_ok": "Mais uma luz! (%d de 3)", "desafio": "Acender as 3 luzes", "salario": 28, "paga": 146, "mat": {"erva": 14}, "raro": "esporo", "xp": 156,
		"inimigos": [
			{"nome": "Barba-de-Fungo", "look": "brutamontes_fungo", "big": 1.1, "hp": 2150, "seq": [["couro", 2, 0], ["golpe", 2, 50], ["bote", 3, 110]]},
			{"nome": "Olho-Roxo", "look": "arqueiro_fungo", "big": 1.0, "hp": 1800, "seq": [["veneno", 2, 28], ["mira", 3, 56], ["teia", 3, 28]]}],
		"perigos": ["couro", "veneno", "mira", "teia"], "final": "Lavados, os dois eram bem mais simpáticos. Um deles sabe fazer pão."},
}

## Construções. at = quem precisa estar de pé antes; cada nível dá um pouco, e os marcos dão algo novo.
const ORD_SALA := ["cozinha", "aloj", "portao", "patio", "oficina", "salao"]
const SALAS := {
	"salao": {"nome": "Salão dos Vigias", "art": "v_torre_", "looks": 2, "diz": "Aqui se decidem as missões e a ordem do dia.", "cada": "+4% de selos por missão", "marcos": {3: "Duas equipes na rua ao mesmo tempo", 6: "Duas obras ao mesmo tempo", 9: "Dano da equipe +10%"}, "mat": "minerio",
		"raros": [{}, {"seda": 2}, {"prego": 2}, {"viga": 3}, {"vidro": 3}, {"eco": 3, "vidro": 2}, {"cera": 3, "eco": 2}, {"gelo": 3, "vidro": 2}, {"brasa": 3, "cera": 2}, {"corrente": 3, "brasa": 2, "esporo": 2}]},
	"cozinha": {"nome": "Cozinha e Despensa", "art": "v_curral_", "looks": 2, "diz": "Aqui se guarda o que a guilda junta e se fazem sopa e antídoto.", "cada": "+3 lugares para carne, erva e minério", "marcos": {1: "Ordem do dia e mochila", 3: "Mochila abre com 8 peças", 6: "Mochila abre com 7 peças", 9: "Mochila abre com 6 peças"}, "mat": "erva",
		"raros": [{"la": 1}, {"la": 2}, {"prego": 2}, {"la": 3}, {"vidro": 2}, {"eco": 2, "la": 2}, {"cera": 3, "seda": 2}, {"gelo": 3, "la": 2}, {"brasa": 3, "cera": 2}, {"corrente": 3, "gelo": 2}]},
	"aloj": {"nome": "Alojamento", "art": "v_estalagem_", "looks": 2, "diz": "Quem volta de missão descansa aqui.", "cada": "Descanso 6% mais curto", "marcos": {4: "Conversar descansa o dobro", 8: "Saúde da equipe +10%"}, "mat": "erva",
		"raros": [{"la": 2}, {"seda": 2}, {"la": 3}, {"viga": 2}, {"vidro": 2}, {"eco": 2, "seda": 2}, {"cera": 3, "la": 2}, {"gelo": 2, "seda": 2}, {"brasa": 2, "la": 2}, {"corrente": 3, "cera": 2}]},
	"portao": {"nome": "Portão", "art": "v_portao_", "looks": 2, "diz": "Aqui chegam os vizinhos, o mercador e as visitas.", "cada": "Encomendas pagam 5% a mais", "marcos": {1: "Encomendas dos vizinhos", 2: "Mercador e visitas", 4: "Três encomendas por vez", 7: "Quatro encomendas por vez"}, "mat": "carne",
		"raros": [{"seda": 2}, {"la": 2}, {"prego": 2}, {"viga": 3}, {"viga": 3}, {"vidro": 3, "prego": 2}, {"eco": 3, "viga": 2}, {"gelo": 3, "prego": 2}, {"brasa": 2, "viga": 2}, {"corrente": 3, "eco": 2}]},
	"patio": {"nome": "Pátio de Treino", "art": "v_campo_", "looks": 3, "diz": "Aqui se treina. O Pátio também decide até onde os heróis podem subir de nível.", "cada": "Nível máximo dos heróis +1", "marcos": {1: "Treinar", 5: "Treino rende o dobro"}, "mat": "carne",
		"raros": [{"prego": 2}, {"seda": 2}, {"viga": 2}, {"prego": 3}, {"vidro": 2}, {"eco": 2, "viga": 2}, {"cera": 2, "prego": 2}, {"gelo": 3, "cera": 2}, {"brasa": 3, "gelo": 2}, {"esporo": 3, "brasa": 2}]},
	"oficina": {"nome": "Oficina", "art": "v_oficina_", "looks": 3, "diz": "Aqui se fazem os itens de ferro e óleo.", "cada": "Itens da mochila 5% mais fortes", "marcos": {1: "Pedra de amolar", 2: "Óleo", 3: "Broquel"}, "mat": "minerio",
		"raros": [{"viga": 2}, {"prego": 2}, {"seda": 3}, {"viga": 2}, {"vidro": 3}, {"eco": 3, "seda": 2}, {"cera": 2, "vidro": 2}, {"gelo": 2, "eco": 2}, {"brasa": 3, "eco": 2}, {"esporo": 3, "corrente": 2}]},
}
const NIVEL_SALA := 10
## Tempo de obra por nível: acompanha o tempo das missões da mesma altura do jogo.
## Nome curto, para caber ao lado dos números.
const CURTO := {"salao": "Salão", "cozinha": "Cozinha", "aloj": "Alojamento", "portao": "Portão", "patio": "Pátio", "oficina": "Oficina"}
const SEG_OBRA := [300, 900, 1800, 2700, 3600, 5400, 7200, 10800, 14400, 21600]

## Lugares do mapa da guilda. tipo "sala" se reergue; "campo" já está lá. bg: interior ou região do cenário.
## olhar: [x, y (0 a 1 da cena), título, texto].
const LUGARES := {
	"salao": {"tipo": "sala", "pos": Vector2(450, 520), "larg": 270.0, "bg": "salao", "ruina": "A torre dos Vigias ainda está de pé, por teimosia.",
		"olhar": [[0.50, 0.36, "A pena cinzenta", "O sinal dos Vigias. Eram seis. Subiram a Serra numa noite de inverno, e só um voltou."], [0.24, 0.60, "Seis cadeiras", "Alguém passou um pano nelas todo ano, por doze anos. Oren nunca contou que foi ele."]]},
	"cozinha": {"tipo": "sala", "pos": Vector2(185, 760), "larg": 210.0, "bg": "cozinha", "ruina": "O telhado caiu dentro da panela. Ainda sobe um cheiro de lenha.",
		"olhar": [[0.22, 0.56, "O caldeirão", "Tem um risco para cada inverno que ele esquentou. São vinte e nove."], [0.72, 0.42, "Potes na prateleira", "Um deles tem o rótulo: não abrir, Bram. Está vazio."]]},
	"aloj": {"tipo": "sala", "pos": Vector2(185, 520), "larg": 220.0, "bg": "aloj", "ruina": "Seis camas viradas, uma janela inteira. A lua entra por ela até hoje.",
		"olhar": [[0.50, 0.34, "A janela", "Daqui se vê a Serra Branca. Dizem que os Vigias escolhiam a cama pela vista."], [0.50, 0.63, "A vela", "Fica acesa enquanto alguém estiver na estrada. É regra da casa."]]},
	"portao": {"tipo": "sala", "pos": Vector2(450, 935), "larg": 220.0, "bg": 0, "ruina": "Do portão sobraram as dobradiças. E o Toras, parado bem no meio.",
		"olhar": [[0.18, 0.62, "Marcas na pedra", "Uma linha para cada criança da vila, com a altura e o ano. A mais baixa diz: Arch."], [0.82, 0.66, "O sino", "Uma batida, visita. Duas, festa. Três, ninguém nunca precisou bater."]]},
	"patio": {"tipo": "sala", "pos": Vector2(715, 545), "larg": 210.0, "bg": 1, "ruina": "Alvos podres e flechas velhas. Uma acertou bem no centro.",
		"olhar": [[0.20, 0.66, "O alvo mais antigo", "Só tem um furo, no meio. Ninguém tentou de novo, por respeito."], [0.80, 0.62, "Bétulas", "As folhas daqui são douradas o ano inteiro. Mirela jura que não fez nada."]]},
	"oficina": {"tipo": "sala", "pos": Vector2(720, 780), "larg": 210.0, "bg": "oficina", "ruina": "A forja está fria, mas a bigorna não saiu do lugar. Ninguém conseguiu levar.",
		"olhar": [[0.22, 0.52, "A forja", "Na pedra de cima está escrito: aqui se conserta o que quebra. Mais embaixo, com outra letra: menos o coração."], [0.78, 0.56, "Frascos coloridos", "O verde cura. O amarelo escorrega. O azul ninguém lembra para que serve."]]},
	"campina": {"tipo": "campo", "pos": Vector2(450, 1215), "larg": 0.0, "bg": 4, "nome": "Campina", "diz": "Ervas de todo tipo crescem até onde a vista alcança.",
		"olhar": [[0.80, 0.50, "O moinho", "Gira mesmo sem vento. O moleiro diz que é saudade."], [0.24, 0.72, "Lírio-da-lua", "Só abre para quem espera. Mirela já esperou uma tarde inteira."]]},
	"mata": {"tipo": "campo", "pos": Vector2(150, 1130), "larg": 0.0, "bg": 3, "nome": "Mata Velha", "diz": "Boa caça, pouca luz e muito silêncio.",
		"olhar": [[0.70, 0.58, "Pegadas", "Grandes, fundas e de quatro dedos. Vão até o riacho e voltam. Todo dia."], [0.28, 0.44, "O tronco marcado", "Um coração e duas iniciais. O musgo cobriu uma delas."]]},
	"pedreira": {"tipo": "campo", "pos": Vector2(760, 1130), "larg": 0.0, "bg": 5, "nome": "Pedreira", "diz": "Pedra vermelha com veios de ferro. É daqui que sai a guilda nova.",
		"olhar": [[0.24, 0.66, "Bloco sem dono", "Já está cortado para um degrau. Quem cortou não voltou para buscar."], [0.74, 0.62, "Eco", "Se você gritar o seu nome aqui, ele volta um pouco mais confiante."]]},
	"mirante": {"tipo": "campo", "pos": Vector2(450, 195), "larg": 0.0, "bg": 2, "nome": "Mirante", "diz": "De noite acendemos a fogueira aqui e conversamos.",
		"olhar": [[0.50, 0.30, "A lua", "Os Vigias marcavam encontro por ela. Quando sumia atrás da Serra, era hora de voltar."], [0.78, 0.60, "O banco torto", "Cabem dois. Se um levanta, o outro cai. Por isso ninguém sai primeiro."]]},
}
const ORD_LUGAR := ["mirante", "aloj", "salao", "patio", "cozinha", "oficina", "portao", "mata", "campina", "pedreira"]

## O que cada um diz quando você toca nele: trabalhando, cansado e à toa.
const FALAS := {
	"kaia": {"trabalha": ["Silêncio. Tem alguma coisa ali. ...Era você.", "Trabalho bem-feito não precisa de plateia. Mas pode ficar."], "cansado": ["Eu não estou cansada. Estou deitada de propósito.", "Cinco minutos. Aí eu levanto e venço você na corrida."], "livre": ["Se a porta ranger de novo, eu desmonto a porta.", "Você anda com o ombro caído. Alguém já te disse? Agora sim."]},
	"toras": {"trabalha": ["Um dia de cada vez, uma pedra de cada vez.", "Pode passar. Por aqui está tudo seguro."], "cansado": ["Fechei os olhos só para escutar melhor.", "Acorda a gente se o sino tocar, sim?"], "livre": ["Contei as janelas. Continuam doze. Bom sinal.", "Quer um conselho? Coma antes de decidir."]},
	"mirela": {"trabalha": ["Cuidado onde pisa! Esse aí é o Ricardo. Ele é uma muda.", "Dá para fazer remédio de quase tudo. Menos de pressa."], "cansado": ["Sonhei que as plantas me regavam. Foi ótimo.", "Hoje eu cuido de mim. Estou treinando."], "livre": ["Você já bebeu água hoje? Só perguntando.", "Tem uma florzinha nova perto do poço. Vai ver antes que a chuva veja."]},
	"teo": {"trabalha": ["Trabalhando e cantando, que é para o trabalho não perceber.", "Prova isto. Se fizer careta, eu digo que era de propósito."], "cansado": ["Até a viola está roncando.", "Shhh. Estou compondo de olhos fechados."], "livre": ["Preciso de uma palavra que rime com guilda. Não existe. É uma tragédia.", "Você entra e a sala muda de tom. Para melhor!"]},
	"dorn": {"trabalha": ["Segura aqui. ...Pronto. Obrigado.", "Barulho de martelo é barulho de futuro."], "cansado": ["O ferro também precisa esfriar.", "Hm."], "livre": ["Consertei a sua mochila. Estava com a alça triste.", "Porta que range está pedindo atenção. Gente também."]},
	"pim": {"trabalha": ["Não é pólvora! É tempero. É quase a mesma cor!", "Olha! Achei uma pedra que parece o Dorn!"], "cansado": ["Eu durmo em pé, para não perder nada.", "Zzz... fogo... não, esse não... zzz."], "livre": ["Posso explodir alguma coisa? Uma coisa pequena? Um biscoito?", "Fiz um mapa da guilda! Desenhei todo mundo. Você é o maior."]},
}

## Aprimoramentos: três escolhas por herói (níveis 3, 6 e 9), cada uma muda a luta e o que se vê.
## [nome, o que faz, o que muda para os olhos]
const TALENTO := {
	"kaia": {
		3: [["Lâmina de Gelo Azul", "Cada peça dela corta duas vezes. O segundo corte causa 35%.", "Capuz azul e corte duplo"], ["Lâmina em Brasa", "O corte deixa brasas: o inimigo perde saúde por 3 jogadas.", "Capuz cor de fogo e rastro em chamas"]],
		6: [["Rastro Vermelho", "Corte Veloz atravessa e acerta todos os inimigos.", "Um risco que cruza a tela"], ["Golpe Surdo", "Corte Veloz atrasa o próximo golpe do alvo em 1 jogada.", "Estrelas em volta do alvo"]],
		9: [["Último Passo", "Dança das Lâminas causa até o dobro em quem está quase caindo.", "A dança termina num salto dourado"], ["Dança sem Fim", "Depois da dança, ela já volta com o poder 1 pronto.", "Lâminas que continuam girando"]]},
	"toras": {
		3: [["Escudo de Espinhos", "Quem bate no escudo leva 40% de volta.", "Roupa verde e espinhos no escudo"], ["Muralha", "Todo escudo dele é 30% maior.", "Roupa violeta e um muro de luz"]],
		6: [["Guarda Alta", "Erguer Escudo também impede o próximo mal.", "Uma cúpula sobre o grupo"], ["Empurrão", "Erguer Escudo também bate no alvo.", "Ele avança com o escudo"]],
		9: [["Sino do Portão", "Cada golpe segurado por Comigo! dá carga aos outros dois.", "Um sino de luz toca a cada golpe"], ["Último de Pé", "Uma vez por luta, o grupo não cai: fica com 1 de saúde e escudo.", "Asas de luz quando ele segura"]]},
	"mirela": {
		3: [["Pólen Dourado", "A cura que sobrar vira escudo.", "Roupa dourada e pólen no ar"], ["Raízes", "A cada 12 peças dela, raízes atrasam um inimigo.", "Roupa de terra e raízes no chão"]],
		6: [["Orvalho da Manhã", "Orvalho continua curando por 3 jogadas.", "Gotas que ficam sobre o grupo"], ["Chá Forte", "Orvalho também dá carga aos outros dois.", "Vapor quente em volta deles"]],
		9: [["Estufa", "Durante o Jardim Sereno, todos causam +20% de dano.", "O chão floresce"], ["Semente Teimosa", "Uma vez por luta, se a saúde cair muito, o grupo recupera bastante.", "Um broto que cresce na hora"]]},
	"teo": {
		3: [["Compasso", "A cada 10 peças dele, os outros dois ganham carga.", "Roupa azul e notas que saltam"], ["Nota Grave", "As peças dele causam o triplo de dano.", "Roupa roxa e ondas de som"]],
		6: [["Refrão", "Canção Leve cura em dobro se a saúde estiver abaixo da metade.", "O refrão volta em coro"], ["Nota Aguda", "Canção Leve também quebra teias, pedras e gelo.", "Um agudo que trinca o ar"]],
		9: [["Bis", "O Hino dura 5 jogadas.", "A pauta passa duas vezes"], ["Crescendo", "O Hino dá +70%, mas dura 2 jogadas.", "A pauta pega fogo"]]},
	"dorn": {
		3: [["Martelo Quente", "Cada conjunto dele esquenta a equipe: +3% de dano, até 18%.", "Roupa de brasa e faíscas"], ["Bate-Estaca", "As peças dele também quebram teia, pedra ou gelo.", "Roupa de aço e pancadas no chão"]],
		6: [["Rebite", "Depois da Martelada, o alvo leva +25% de dano por 3 jogadas.", "Um rebite brilhante no alvo"], ["Solda", "Metade do dano da Martelada vira escudo.", "Faíscas que viram escudo"]],
		9: [["Terremoto", "Bigorna causa o dobro de dano e limpa o tabuleiro.", "O chão racha"], ["Têmpera", "Bigorna também dá +25% de dano por 3 jogadas.", "As armas ficam em brasa"]]},
	"pim": {
		3: [["Faísca Azul", "As peças dele ricocheteiam e causam mais 40%.", "Colete azul e faíscas que quicam"], ["Pavio Longo", "As peças dele acendem um pavio no inimigo, que estoura a cada 3 jogadas.", "Colete vermelho e um pavio aceso"]],
		6: [["Duas Bombas", "Estopim solta uma segunda bomba, com 45% do dano.", "Uma bomba atrás da outra"], ["Fumaça", "Depois do Estopim, o próximo golpe inimigo causa 40% a menos.", "Uma nuvem cobre o inimigo"]],
		9: [["Chuva de Estrelas", "Kabum! deixa 3 peças especiais no tabuleiro.", "Estrelas caem no tabuleiro"], ["Grande Final", "Kabum! causa +35% e, com o Hino ativo, +70%.", "O último foguete é dourado"]]},
}

## Pedidos dos vizinhos.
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
## [quem, texto, [opção, custo, ganho, resposta] x2]. "obra" = minutos a menos na obra em andamento.
const VISITA := [
	["Família da estrada", "Perdemos o caminho e a noite chegou. Podemos dormir aqui?", ["Servir sopa", {"sopa": 1}, {"selo": 10, "obra": 30}, "Amanhã a gente ajuda a levantar parede. Todos nós!"], ["Oferecer um canto", {}, {"obra": 10}, "Obrigado. De manhã, damos uma mão na obra."]],
	["Vendedora de sementes", "Troco sementes raras por qualquer coisa quente ou brilhante.", ["Trocar minério", {"minerio": 2}, {"erva": 6}, "Brilha bonito! Leve estas aqui."], ["Comprar com selos", {"selo": 8}, {"erva": 4}, "Negócio fechado, freguês."]],
	["Soldado cansado", "Vim de Alcor a pé. Minha espada não corta nem pão.", ["Dar uma pedra de amolar", {"amolar": 1}, {"selo": 24}, "Alcor paga bem quem ajuda a guarda."], ["Consertar a dele", {"minerio": 1}, {"selo": 6}, "Aguenta até em casa. Obrigado!"]],
	["Menina com um balde", "Achei estas pedras no rio. São de comer?", ["Trocar por carne", {"carne": 2}, {"minerio": 4}, "Eba! Vou buscar mais no verão."], ["Explicar com calma", {}, {"minerio": 1}, "Ah! Então toma uma de presente."]],
	["Mestre de obras", "Vi vocês reerguendo a torre. Minha turma está sem serviço.", ["Contratar a turma", {"selo": 20}, {"obra": 60}, "Amanhã cedo estamos aqui, com martelo e tudo."], ["Pedir conselho", {}, {"obra": 10}, "Escora primeiro, parede depois. Já ajuda."]],
	["Curandeira de passagem", "Meus frascos quebraram na ponte. Tenho doentes me esperando.", ["Dar um antídoto", {"antidoto": 1}, {"selo": 16}, "Salvou o meu dia. E o de três pessoas."], ["Dar ervas", {"erva": 2}, {"selo": 6}, "Dá para o começo. Obrigada!"]],
]
