extends RefCounted
## História de Pena & Corda. Chaves: "m<N>" = antes da fase N; "w<N>" = logo depois da primeira vitória nela;
## "x50" = no meio da luta com a Sombra; "c<N>" = conversas de Alcor.
## Falantes reconhecidos: ver CAST em dialog.gd. Bíblia: shared/biblia_mundo.md.
## Regra: poucas falas por marco, 1-2 frases cada; no máximo uma dica de jogo e uma pista do mistério.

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
	"m18": [
		["Narrador", "No alto da colina, as pedras da velha Torre dos Vigias dormem cobertas de musgo."],
		["Arch", "Tem uma pena cinzenta presa nas pedras... quebrada."],
		["Mestre Oren", "É minha. Seis Vigias subiram a Serra no Inverno Sem Fim. Só eu desci."],
		["Arch", "Meu pai estava entre eles, não estava?"],
		["Mestre Oren", "...Hoje não, Arch. Primeiro, o rebanho."],
	],
	"m19": [
		["Narrador", "Naquela noite, os uivos desceram da colina até a porta do curral."],
		["Tomé, o pastor", "Três lobos rondando o rebanho! A Bolinha nem come mais, de tanto medo!"],
		["Arch", "Então vou acabar com essa matilha de uma vez!"],
		["Mestre Oren", "Não. Um Vigia guarda, não caça. Espante-os, e guarde a raiva para a mira."],
	],
	"m20": [
		["Tomé, o pastor", "O Lobo Alfa encurralou a Dona Lã no alto da colina! Ela é velhinha, Arch!"],
		["Lobo Alfa", "(rosnado grave, que faz o chão tremer)"],
		["Mestre Oren", "Olhe o flanco dele. Gelo. Ele não desceu por maldade."],
		["Arch", "Corda tensa, mão calma. Não vou matá-lo... vou fazer ele ir embora."],
	],
	"w20": [
		["Narrador", "O Lobo Alfa recua, mancando do flanco gelado, e some rumo à Serra Branca."],
		["Filhote", "(ganido baixinho, atrás de uma pedra)"],
		["Arch", "Ei, pequeno... ficou pra trás? A sua pata está congelada!"],
		["Arch", "Mestre... o Alfa não estava caçando. Estava fugindo."],
		["Mestre Oren", "Ferida de gelo não fecha com chá. Só conheço uma pessoa que cura isso: Malva, na cidade de Alcor."],
		["Mestre Oren", "Você afastou sem matar. Amarre esta pena na sua corda, Vigia. E traga o pequeno."],
	],
	"m21": [
		["Mestre Oren", "Arch, escrevi ao rei Aldemar sobre o gelo. Lacrei com cera de lavanda: só ele pode abrir."],
		["Arch", "Eu levo. E o pequeno vai na minha mochila, direto para a Malva."],
		["Narrador", "Duas entregas, um caminho só. Pela primeira vez, Arch cruza o vau e deixa Pedravale para trás."],
	],
	"m22": [
		["Batedor", "Calma, garoto. Ninguém precisa sangrar hoje. A gente só quer a carta."],
		["Arch", "Ela tem dono. E não é você."],
		["Batedor", "Tudo tem dono até ter outro. Pega ele, rapaziada!"],
	],
	"w22": [
		["Narrador", "Enquanto Arch segurava dois, um terceiro levou a carta e sumiu na mata."],
		["Filhote", "(fareja o chão e puxa a capa de Arch)"],
		["Arch", "A cera de lavanda! Você sente o cheiro, pequeno? Então mostra o caminho."],
	],
	"m25": [
		["Arch", "Tem mel derramado na trilha inteira... Isso não caiu sozinho."],
		["Narrador", "Um rugido. Os ladrões chamaram um urso para fechar o caminho."],
		["Arch", "Enganaram você também, grandão. Eu só quero passar."],
	],
	"m26": [
		["Nico", "Parado aí! Eu acerto um pardal a trinta passos!"],
		["Arch", "E quando foi a última vez que você comeu?"],
		["Nico", "...Isso não é da sua conta!"],
	],
	"w26": [
		["Nico", "Tá bom, tá bom! Eles pagam em pão. Eu só vigio a trilha."],
		["Nico", "Quem manda é o Cardo. Mas quem paga é um homem de capa cinza e anel de selo. Ele compra toda carta que vai para o rei."],
		["Arch", "Toda carta? ...Come este queijo, Nico. E volta para casa."],
		["Nico", "O acampamento fica depois do portão de troncos. Boa sorte, arqueiro."],
	],
	"m28": [
		["Narrador", "O portão é de toras. E o porteiro usa uma porta de celeiro como escudo."],
		["Arch", "Madeira grossa... O Disparo Certeiro atravessa."],
	],
	"m30": [
		["Cardo", "Então é você o pastorzinho que anda espantando os meus homens."],
		["Arch", "A carta do rei. Agora."],
		["Cardo", "Cardo, o Rei da Mata Funda, não devolve nada. Vem buscar!"],
	],
	"w30": [
		["Cardo", "Chega! Leva a tua carta... Isso não acaba aqui, arqueirozinho!"],
		["Cardo", "O homem de cinza paga mais do que a tua vila inteira vale!"],
		["Arch", "O lacre está inteiro. Ele nem teve tempo de abrir."],
		["Filhote", "(treme de frio, encolhido na mochila)"],
		["Arch", "Aguenta, pequeno. Alcor fica logo depois dos campos."],
	],
	"m33": [
		["Batedor", "Pedágio do rei! Dez moedas por cabeça!"],
		["Arch", "Desde quando o rei cobra pedágio de máscara?"],
	],
	"m35": [
		["Guarda", "Alto! Ninguém entra em Alcor com arco na mão."],
		["Arch", "Trago uma carta para o rei. Em mãos."],
		["Capitã Íris", "Todo impostor diz isso. Mostre que atira como um Vigia, e eu mesma abro o portão."],
	],
	"w35": [
		["Capitã Íris", "Basta! Só vi essa mira uma vez, há doze anos. Abram o portão!"],
		["Narrador", "Alcor, a cidade branca. O rei quebra o lacre de lavanda e lê em silêncio."],
		["Rei Aldemar", "“O gelo voltou a andar. O Dente-Frio acordou.” Oren não escreve à toa."],
		["Arch", "Majestade... o que é o Dente-Frio?"],
		["Rei Aldemar", "O inverno que levou os Vigias. Só uma pessoa sabe como ele dormiu da outra vez: Celeste, a guardiã do farol."],
		["Rei Aldemar", "Faz três luas que ela não responde. Vá até o litoral, encontre Celeste e traga-a até mim."],
		["Rei Aldemar", "Antes, treine com a minha capitã. E leve o pequeno à Malva. Alcor também é a sua casa."],
	],
	"m36": [
		["Malva", "A ferida dele é de gelo velho. Preciso de ervas-lua, e elas só abrem perto de tochas acesas."],
		["Arch", "Então eu acendo as tochas. Cuida dele até eu voltar?"],
		["Malva", "Já arrumei a caminha. Oito ervas-lua e quatro potes de mel, menino. Vai!"],
	],
	"m38": [
		["Narrador", "Fogueiras na encosta. Vozes que não são de gente."],
		["Goblin", "Erva brilha! Erva é NOSSA!"],
	],
	"m40": [
		["Grumo", "PONTE do Grumo! Quem passa, paga. Quem não paga, CAI!"],
		["Arch", "E quanto custa?"],
		["Grumo", "Tudo!"],
	],
	"w40": [
		["Grumo", "Grumo cansou... Passa, passa! Do outro lado é pior mesmo."],
		["Narrador", "A ponte marca o fim do condado. Ninguém de Pedravale jamais pisou do outro lado."],
		["Arch", "Corda tensa, mão calma. Um passo de cada vez."],
	],
	"m41": [
		["Arch", "O mapa do rei acaba aqui. Daqui em diante só tem escrito “brejo” e o desenho de um sapo."],
		["Arch", "E estes cipós estão... crescendo? Se eu não cortar, eles se espalham!"],
	],
	"m44": [
		["Narrador", "Luzes azuis dançam na água. Quem as segue não volta."],
		["Arch", "Prefiro as minhas tochas."],
	],
	"m46": [
		["Arch", "Esse cheiro... é sal?"],
		["Narrador", "Atrás da última duna apareceu o mar, do tamanho do céu. Arch ficou um bom tempo sem dizer nada."],
	],
	"m48": [
		["Pirata", "Achado não é roubado! O que o mar cospe na praia é nosso!"],
		["Arch", "Só procuro a guardiã do farol."],
		["Pirata", "Então procura um fantasma. Aquele farol não acende faz três luas."],
	],
	"m49": [
		["Arch", "A porta está aberta. E tem geada na escada... aqui, na praia?"],
	],
	"m50": [
		["Narrador", "No alto do farol, Celeste está sentada diante da lâmpada apagada. Arch chegou tarde demais."],
		["Arch", "Não... Ela escreveu na parede: “Ele usa a voz de quem perdemos.”"],
		["Narrador", "Um vulto se solta da sombra da escada."],
		["Arch", "Quem é você?!"],
	],
	"x50": [
		["A Sombra", "...Boa mira. A mesma mão. A mesma teimosia."],
		["Arch", "Essa voz... Eu conheço você?"],
		["A Sombra", "Um dia, talvez. Mas você ainda não está pronto, pequeno Vigia."],
	],
	"w50": [
		["Narrador", "Frio. Depois, silêncio."],
		["Malva", "Ele abriu os olhos! Fique deitado, menino."],
		["Capitã Íris", "Seu lobo arrastou você por três dias. Não deixou ninguém chegar perto até ver os portões de Alcor."],
		["Arch", "Tinha asas... e falava como quem me conhece."],
		["Rei Aldemar", "Então não é o Dente-Frio que devemos temer primeiro. É quem o acordou."],
		["Narrador", "Fim do beta. Obrigado por jogar até aqui! A história continua na próxima atualização."],
	],
}

## Fala trocada quando o lobo ainda não foi curado (ver story() em game_data.gd).
const W50_SEM_LOBO := ["Capitã Íris", "Um pescador achou você na areia e trouxe na carroça. Três dias sem abrir os olhos."]

# Bandeira de cada região (índice = GameData.region_of(n)).
const REGION_INTRO := [
	{"title": "Pedravale", "text": "Vila de pedra e pastores aos pés da Serra Branca. Os bichos do campo andam famintos demais."},
	{"title": "Bosque das Bétulas", "text": "Troncos brancos, riachos frios e um silêncio estranho. Algo fez os bichos fugirem da mata."},
	{"title": "Colina dos Uivos", "text": "Vento da Serra, ruínas dos Vigias e uivos toda noite. O Lobo Alfa espera no alto."},
	{"title": "Mata Funda", "text": "Árvores tão altas que o dia nunca chega ao chão. Aqui quem manda é o bando de Cardo."},
	{"title": "Campos Reais", "text": "Trigo até onde a vista alcança e, no fim da estrada, as torres azuis de Alcor."},
	{"title": "Desfiladeiro da Ponte", "text": "Pedra vermelha, ervas que brilham e goblins. Uma ponte de corda é a única saída do condado."},
	{"title": "Brejo dos Sussurros", "text": "Água parada, cipós que crescem sozinhos e luzes que chamam pelo nome."},
	{"title": "Litoral do Farol", "text": "Areia, sal e um farol apagado. Alguém deveria estar lá em cima."},
]
