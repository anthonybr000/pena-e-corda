extends RefCounted
## Conversas na fogueira. Cada herói tem cinco, abertas uma por nível. Cada uma ensina algo sobre ele, e o que você
## aprende vale no jogo: 1 comida ou item favorito, 2 ofício, 3 vida, 4 amizade com outro herói, 5 segundo poder.
## Resposta: [o que você diz, o que ele responde, presente]. Presente: "xp" (experiência) ou "sono" (descansa mais).

const TIPOS := ["gosto", "oficio", "vida", "amigo", "poder"]
const GOSTO := {"kaia": "amolar", "toras": "broquel", "mirela": "antidoto", "teo": "sopa", "dorn": "oleo", "pim": "sopa"}
const AMIGO := {"kaia": "pim", "toras": "dorn", "mirela": "toras", "teo": "kaia", "dorn": "mirela", "pim": "teo"}

const CONVERSA := {
	"kaia": [
		{"nome": "O fio da lâmina", "fala": ["Está vendo esta marca na espada? Foi na minha primeira missão.", "Eu tinha dezesseis anos e achava que lâmina boa não precisava de cuidado.", "Ela travou na hora errada. Desde então, afio toda noite."],
			"ops": [["Quem te ensinou a afiar?", "Ninguém. Errei até acertar. Quer ver? Me passa a pedra.", "xp"], ["Hoje eu afio para você.", "Hm. Ninguém nunca ofereceu isso. Pode ser. Mas eu confiro depois.", "sono"]],
			"nota": "Adora uma pedra de amolar bem usada."},
		{"nome": "Trilha de caça", "fala": ["Minha avó caçava sem fazer barulho nenhum. Dizia que o mato conta tudo.", "Galho torto, folha virada, passarinho quieto.", "Eu caço para a panela. Nunca por esporte."],
			"ops": [["Me ensina um sinal.", "Passarinho quieto quer dizer que alguém passou. Agora, por exemplo. É o Pim.", "xp"], ["Sua avó teria orgulho.", "Ela diria que eu piso pesado. Mas diria sorrindo.", "sono"]],
			"nota": "Aprendeu a caçar com a avó: lê o mato como ninguém."},
		{"nome": "Contratos", "fala": ["Já trabalhei para gente que não pagava. Para gente que mentia.", "Saí de cinco guildas. Nesta aqui, ainda não arrumei a mochila.", "Não faz essa cara. É só um comentário."],
			"ops": [["Aqui a palavra vale.", "Eu sei. Por isso a mochila está debaixo da cama e não do lado da porta.", "sono"], ["Por que saiu das outras?", "Porque lá, quem caía ficava para trás. Eu não deixo ninguém para trás.", "xp"]],
			"nota": "Saiu de cinco guildas porque não deixa ninguém para trás."},
		{"nome": "O barulhento", "fala": ["O Pim solta foguete às seis da manhã. Seis. Da manhã.", "Ontem ele deixou um pavio na minha porta com um bilhete: para emergências.", "Eu guardei. Não conta para ele."],
			"ops": [["Você gosta dele!", "Eu tolero. Com muito carinho. É diferente.", "xp"], ["Seu segredo está seguro.", "Bom. Porque amanhã eu vou ensinar ele a pisar leve. Alguém precisa.", "sono"]],
			"nota": "Guarda com cuidado o pavio que o Pim deu."},
		{"nome": "Por que danço", "fala": ["Chamam de Dança das Lâminas. Sabe por quê?", "Minha mãe era dançarina. Eu queria ser também, mas a vila precisava de espada.", "Então juntei as duas coisas. Cada golpe é um passo que ela me ensinou."],
			"ops": [["Dança uma vez sem espada?", "Quando Pedravale ficar pronta. Na praça. Pode cobrar.", "sono"], ["Agora entendo a sua luta.", "Então presta atenção na próxima. Vou fazer o passo final inteiro.", "xp"]],
			"nota": "A Dança das Lâminas vem dos passos da mãe dela."}],
	"toras": [
		{"nome": "O portão", "fala": ["Vinte anos no portão de Pedravale. Eu sabia quem chegava só pelo passo.", "No dia do dragão, segurei a porta até a última pessoa sair.", "Um bom escudo é isso. Tempo para os outros."],
			"ops": [["Você salvou a vila.", "Salvei gente. A vila a gente faz de novo. Já começamos.", "sono"], ["Como aguentou?", "Contando. Um, mais um, mais um. Foram oitenta e três pessoas.", "xp"]],
			"nota": "Confia em um bom broquel mais do que em qualquer armadura."},
		{"nome": "Pedra boa", "fala": ["Escuta esta pedra. Toc. Ouviu? Oca. Não presta para muro.", "Agora esta. Tum. Essa segura uma casa.", "Meu pai dizia que gente é igual. É só bater à porta e escutar."],
			"ops": [["E eu, que som faço?", "Tum. Senão eu não estava aqui.", "sono"], ["Me ensina a escutar a pedra?", "Encosta a mão e bate devagar. Isso. Você tem jeito.", "xp"]],
			"nota": "Reconhece minério bom só pelo som."},
		{"nome": "O sono do vigia", "fala": ["Vigia dorme com um olho aberto. Depois do portão, eu continuei assim.", "Ontem dormi a noite inteira. A noite inteira!", "Acordei assustado, achando que tinha faltado ao serviço."],
			"ops": [["Aqui a gente reveza.", "É isso que eu ainda estou aprendendo. Revezar.", "sono"], ["O que mudou?", "Tem mais gente acordada. Antes era só eu.", "xp"]],
			"nota": "Voltou a dormir bem, e por isso aguenta mais."},
		{"nome": "O escudo do Dorn", "fala": ["Sabe a porta que o Dorn usa de escudo? É a porta do meu portão.", "Ele achou nas cinzas e não sabia de quem era.", "Quando contei, quis devolver. Eu disse: ela está no lugar certo."],
			"ops": [["Foi um gesto bonito.", "Porta não é para ficar guardada. É para guardar alguém.", "sono"], ["Você sente falta dela?", "Eu vejo ela todo dia. E ela continua fazendo o serviço dela.", "xp"]],
			"nota": "O escudo do Dorn era a porta do portão dele."},
		{"nome": "Comigo!", "fala": ["Quando eu grito Comigo!, não é para o inimigo.", "É para vocês. É para saberem que tem alguém na frente.", "Naquele dia eu gritei sozinho. Hoje, alguém sempre responde."],
			"ops": [["Conte com a minha resposta.", "Já conto. Faz tempo.", "sono"], ["Grita comigo, agora!", "COMIGO! ...Acordamos a Mirela. Corre.", "xp"]],
			"nota": "O grito dele é para os amigos, não para o inimigo."}],
	"mirela": [
		{"nome": "A semente", "fala": ["No dia em que cheguei, plantei uma semente onde era a cozinha.", "Todo mundo disse que nada nasce na cinza. É o contrário. Cinza é comida de planta.", "Já tem duas folhinhas. Quer dar um nome para ela?"],
			"ops": [["Esperança.", "Esperança. Vou fazer uma plaquinha bem pequena.", "sono"], ["Você escolhe, foi você que plantou.", "Então vai ser Teimosa. Combina com a gente.", "xp"]],
			"nota": "Faz os próprios antídotos e adora o cheiro deles."},
		{"nome": "Frascos", "fala": ["Este é para tosse. Este, para veneno. Este aqui é só limonada.", "Uma vez troquei os dois. O paciente sarou do veneno e pediu mais limonada.", "Desde então, eu coloco etiqueta."],
			"ops": [["Posso ajudar com as etiquetas?", "Pode! Só não deixa o Pim perto. Ele escreveu BUM em três.", "xp"], ["Me vê uma limonada.", "Com hortelã? Senta. Remédio de verdade é parar um pouquinho.", "sono"]],
			"nota": "Agora etiqueta todos os frascos e trabalha bem mais rápido."},
		{"nome": "Quem cuida de quem cuida", "fala": ["Todo mundo me pergunta se está bem. Ninguém pergunta se eu estou.", "Não é reclamação. É que eu fiquei boa em esconder.", "Hoje eu estou cansada. Pronto, falei."],
			"ops": [["Obrigado por contar. Senta aqui.", "Obrigada por não tentar consertar. Só sentar já ajuda.", "sono"], ["O que faria bem para você?", "Água no rosto, pão quente e dez minutos de silêncio. Vou pedir isso mais vezes.", "xp"]],
			"nota": "Aprendeu a dizer quando está cansada."},
		{"nome": "O jardim do gigante", "fala": ["O Toras rega as minhas plantas de madrugada. Ele acha que eu não sei.", "Ele usa o capacete como regador.", "Eu comecei a deixar um bolinho do lado da cerca. Ele acha que é da coruja."],
			"ops": [["Não vou contar nada!", "Jura? Então amanhã tem um bolinho para você também.", "sono"], ["Vocês dois são ótimos.", "Quem protege gosta de ver as coisas crescerem. Por isso ele rega.", "xp"]],
			"nota": "Deixa bolinhos para o Toras, que rega as plantas escondido."},
		{"nome": "O Jardim Sereno", "fala": ["Quando uso o meu poder maior, eu penso em um lugar.", "É a horta da minha tia. Tinha abelha, tinha sombra e ninguém tinha pressa.", "Eu não curo as pessoas. Eu levo elas para lá um instante."],
			"ops": [["Da próxima vez, vou reparar.", "Fecha os olhos. Você vai sentir cheiro de manjericão.", "xp"], ["Vamos fazer essa horta aqui.", "Aqui? Com abelha e tudo? ...Vou chorar só um pouquinho.", "sono"]],
			"nota": "O Jardim Sereno é a lembrança da horta da tia."}],
	"teo": [
		{"nome": "Panela e viola", "fala": ["Tem gente que canta para ganhar comida. Eu cozinho para poder cantar.", "Barriga cheia escuta melhor. É ciência!", "Minha sopa tem um ingrediente secreto. É mais sopa."],
			"ops": [["Conta o segredo de verdade.", "Tá. É uma folha de louro e uma mentira bem contada.", "xp"], ["Quero repetir.", "É a crítica mais linda que eu já recebi. Passa a cuia.", "sono"]],
			"nota": "Não vai a lugar nenhum sem a própria sopa."},
		{"nome": "Receitas de estrada", "fala": ["Em cada vila eu aprendi um prato. Em troca, deixei uma música.", "Se você passar por Alcor e ouvir alguém assobiando errado, a culpa é minha.", "Tenho quarenta e uma receitas. E uma só que eu não consigo fazer."],
			"ops": [["Qual?", "A do meu pai. Sempre falta alguma coisa. Acho que é ele reclamando do sal.", "sono"], ["Me ensina a mais fácil.", "Pão de frigideira! Farinha, água e coragem na hora de virar.", "xp"]],
			"nota": "Sabe quarenta e uma receitas e cozinha cada vez mais rápido."},
		{"nome": "O silêncio", "fala": ["Vou contar uma coisa sem rima.", "Depois do dragão, passei um mês sem cantar. A voz estava boa. Eu é que não estava.", "A primeira música que saiu foi aqui, na porta de vocês."],
			"ops": [["Que bom que saiu aqui.", "Aqui o eco é bom. E tem gente para escutar.", "sono"], ["Como ela era?", "Curtinha. Três notas. Mas eram as minhas três notas.", "xp"]],
			"nota": "Voltou a cantar na porta da guilda."},
		{"nome": "Plateia difícil", "fala": ["Eu já fiz rei gargalhar. Já fiz ganso dançar.", "A Kaia eu nunca fiz rir. Tentei tudo. Tentei peruca.", "Ontem ela soltou um arzinho pelo nariz. Eu anotei a data."],
			"ops": [["Ela riu, sim. Eu vi.", "VOCÊ VIU? Então é oficial. Vou compor sobre isso.", "xp"], ["Continua tentando.", "Claro! A melhor plateia é a que demora.", "sono"]],
			"nota": "Anotou o dia em que quase fez a Kaia rir."},
		{"nome": "O hino", "fala": ["O Hino da Guilda ainda não tem a última estrofe.", "Fala da espada, do portão, do jardim. Falta quem escolheu a gente.", "Eu não sei rimar o seu nome com nada. É um problema sério."],
			"ops": [["Rima com vocês.", "...Isso. Isso é bom. Não se mexe, vou escrever.", "xp"], ["Deixa sem rima mesmo.", "A estrofe sem rima. A que todo mundo lembra. Gostei.", "sono"]],
			"nota": "Terminou a última estrofe do Hino da Guilda."}],
	"dorn": [
		{"nome": "Mãos pretas", "fala": ["Desculpa a mão suja. Óleo não sai. Nem com sabão da Mirela.", "Meu mestre dizia que mão limpa é mão que não consertou nada hoje.", "Você está com uma dobradiça rangendo na porta. Já arrumei."],
			"ops": [["Nem percebi que rangia!", "Pois é. O conserto bom é o que ninguém percebe.", "sono"], ["O que mais precisa de óleo aqui?", "Tudo. Mas começa pela carroça. E pelo joelho do Toras.", "xp"]],
			"nota": "Anda sempre com um frasco de óleo no bolso."},
		{"nome": "O martelo pequeno", "fala": ["Este martelo pequeno era da minha irmã. Ela fazia brinquedo.", "O grande bate forte. Este aqui bate certo.", "Uso o pequeno para terminar. Sempre."],
			"ops": [["Posso ver um brinquedo?", "Tenho um. Uma galinha que anda. Anda torto, mas anda.", "sono"], ["Terminar bem é o mais difícil.", "Todo mundo começa bem. É no fim que se vê o ferreiro.", "xp"]],
			"nota": "Termina cada peça com o martelo pequeno da irmã."},
		{"nome": "Peso", "fala": ["Dizem que eu carrego muito peso. Porta, martelo, bigorna.", "Isso não pesa. Pesado era carregar sozinho.", "Quando a equipe entra na luta, eu até ando mais rápido. Repara."],
			"ops": [["Reparei. Você quase correu.", "Não espalha. Tenho uma fama de pedra para manter.", "xp"], ["Divide o peso com a gente.", "Está dividido. Você está segurando a lanterna, não está?", "sono"]],
			"nota": "Ficou mais leve desde que parou de carregar tudo sozinho."},
		{"nome": "A flor de ferro", "fala": ["Fiz uma flor de ferro para a Mirela. Não murcha.", "Ela regou. Regou o ferro.", "Enferrujou um pouco. Ela disse que ficou mais bonita. Ficou mesmo."],
			"ops": [["Faz um jardim inteiro.", "Já fiz sete. Estão escondidas atrás da forja. Não conta.", "xp"], ["Ela adorou, com certeza.", "Ela colocou na janela. Do lado da Teimosa, aquela planta que não desiste.", "sono"]],
			"nota": "Fez uma flor de ferro para a Mirela, e ela regou."},
		{"nome": "A bigorna", "fala": ["Sabe por que a minha pancada para todo mundo? Não é força.", "É hora certa. Ferro frio não dobra. Ferro quente demais quebra.", "Eu espero. Aí bato uma vez só."],
			"ops": [["Como sabe a hora?", "O ferro fica cor de laranja madura. Com gente é o olhar.", "xp"], ["Paciência é o seu poder.", "Então estou treinando há trinta anos. Pode anotar.", "sono"]],
			"nota": "A Bigorna funciona porque ele espera a hora certa."}],
	"pim": [
		{"nome": "Sopa quente", "fala": ["Posso falar uma coisa? A sopa daqui é QUENTE.", "Na minha toca a gente comia frio, para não acender fogo e ninguém achar a gente.", "Primeira vez que eu tomei sopa quente foi na semana passada. Eu tomei quatro."],
			"ops": [["Tem mais na panela.", "MAIS? Eu vou contar para todos os goblins. Não. Não vou. É minha.", "sono"], ["Aqui você pode acender fogo.", "Foi por isso que eu trouxe os foguetes!", "xp"]],
			"nota": "Descobriu a sopa quente e nunca mais quis outra coisa."},
		{"nome": "Plantinhas que estalam", "fala": ["Todo mundo acha que foguete é só pólvora. Errado!", "Tem casca de salgueiro, pó de lírio e uma ervinha que solta faísca azul.", "Eu conheço todas as ervas. Só aprendi porque algumas explodem."],
			"ops": [["Qual é a sua preferida?", "A que faz fiuuu e depois não faz nada. Todo mundo se assusta à toa!", "xp"], ["A Mirela sabe disso?", "Sabe. Agora ela fecha a estufa com chave. A gente troca mudas no portão.", "sono"]],
			"nota": "Conhece todas as ervas, principalmente as que estalam."},
		{"nome": "Goblin entra?", "fala": ["No primeiro dia eu perguntei se goblin entrava. Você lembra?", "Eu tinha ensaiado três respostas para quando você dissesse não.", "Você disse sim e eu fiquei sem fala. Eu! Sem fala!"],
			"ops": [["Quais eram as três?", "Tudo bem. Já estou acostumado. E um foguete. Não precisei de nenhuma.", "sono"], ["A resposta seria sim de novo.", "...Entrou fumaça no meu olho. É da profissão.", "xp"]],
			"nota": "Tinha ensaiado três respostas para um não que nunca veio."},
		{"nome": "O show", "fala": ["Eu e o Téo vamos fazer um show! Ele canta, eu explodo.", "Ele pediu fogos na hora do refrão. Eu perguntei: qual refrão?", "Ele disse: todos. Esse homem me entende."],
			"ops": [["Quero sentar na frente.", "Na frente não! Quer dizer, pode. Mas com capacete.", "xp"], ["Avisem a Kaia antes.", "A gente avisou. Ela disse não. A gente vai fazer baixinho.", "sono"]],
			"nota": "Está montando um show de fogos com o Téo."},
		{"nome": "O grande Kabum", "fala": ["Quer saber por que eu gosto de explosão?", "Porque dura pouquinho, todo mundo olha para cima e ninguém está brigando.", "Uma vez eu soltei um foguete no meio de uma guerra de goblins. Pararam. Olharam. Foram jantar."],
			"ops": [["Você acabou com uma guerra.", "Eu acabei com o estoque inteiro! Mas valeu a pena.", "xp"], ["Guarda o maior para a festa.", "Já está guardado. Tem o nome de todo mundo nele. O seu fica no topo.", "sono"]],
			"nota": "Já parou uma guerra com um foguete bem colocado."}],
}

## O que cada descoberta muda.
static func efeito(id: String, i: int, nomes: Callable) -> String:
	match TIPOS[i]:
		"gosto": return "Com %s na mochila, começa a luta com meio poder 1 cheio." % nomes.call("item", GOSTO[id])
		"oficio": return "Trabalha 20% mais rápido no ofício."
		"vida": return "+6% de vida para a equipe em que estiver."
		"amigo": return "+1 de laço com %s." % nomes.call("heroi", AMIGO[id])
	return "O segundo poder fica 10% mais forte."
