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
	"m3": [
		["Mestre Oren", "Esse alvo balança e tem uma tábua na frente. Flecha comum só arranha."],
		["Mestre Oren", "Junte Penas roxas até o arco brilhar e toque nele: o Disparo Certeiro atravessa a tábua."],
	],
	"m4": [
		["Tomé, o pastor", "Arch! Os coelhos estão comendo a horta inteira... e MORDERAM a Dona Lã!"],
		["Arch", "Coelho mordendo ovelha? Isso não é normal."],
		["Mestre Oren", "Bicho com fome revida. Junte Escudos para bloquear e Ervas para curar."],
		["Mestre Oren", "E quando ele saltar, erga o arco na hora certa: um toque quando o anel encostar segura parte do golpe."],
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
	"m37": [
		["Capitã Íris", "Esse urso investe de longe e derruba quem estiver na frente."],
		["Capitã Íris", "Lembra do pátio? Uma Flecha de Corda prende as patas dele. Troque o poder no mapa antes de entrar."],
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
		["Arch", "Não... Ela escreveu na parede: “Ele usa a voz de quem perdemos.”"],
		["Narrador", "Um vulto se solta da sombra da escada."],
		["Arch", "Quem é você?!"],
	],
	"x50": [
		["A Sombra", "...Boa mira. Pena que nenhuma encostou em mim."],
		["Arch", "Como assim? Eu vi você cair!"],
		["A Sombra", "Você viu o que eu quis. A mesma mão, a mesma teimosia... mas você ainda não está pronto, pequeno Vigia."],
	],
	"w50": [
		["Narrador", "Frio. Depois, silêncio."],
		["Malva", "Ele abriu os olhos! Fique deitado, menino."],
		["Capitã Íris", "Seu lobo arrastou você por três dias. Não deixou ninguém chegar perto até ver os portões de Alcor."],
		["Mestre Oren", "Vim de Pedravale assim que soube. Arch... nenhuma flecha encostou nela, não foi?"],
		["Arch", "Eu acertei, Mestre! A vida dela caía..."],
		["Mestre Oren", "Ela fingiu. Fez o mesmo conosco, há doze anos. Descanse. Amanhã eu conto o que nunca contei."],
	],
	# ---------------- Ato 2 ----------------
	"m51": [
		["Mestre Oren", "No Inverno Sem Fim, seis Vigias subimos a Serra Branca. A Sombra bebia a geada, e nenhuma flecha a tocava."],
		["Mestre Oren", "Teodor carregava o Amuleto do Sol. Perto dele, a flecha encostava. Foi assim que a vencemos."],
		["Mestre Oren", "Enterramos o amuleto no fundo da Caverna do Eco, além da Planície dos Ventos. Teodor ficou de guarda."],
		["Arch", "E o meu pai?"],
		["Mestre Oren", "Seu pai era meu filho, Arch. Eu sou o pai do seu pai. Devia ter dito antes."],
		["Arch", "...Vô."],
		["Arch", "Então eu vou buscar esse amuleto."],
		["Mestre Oren", "Siga o vento até a boca da caverna. E leve o lobo: no escuro, o faro dele vale mais que os seus olhos."],
	],
	"m54": [
		["Arch", "A terra está tremendo... É uma manada inteira!"],
	],
	"m55": [
		["Narrador", "Na boca da Caverna do Eco, um auroque branco como neve bufa e raspa o chão."],
		["Arch", "Ele não deixa ninguém passar. Nem bicho, nem gente."],
	],
	"m56": [
		["Arch", "Pedra caída no meio do caminho... Duas jogadas do lado e ela racha."],
		["Narrador", "Da boca da caverna ainda entra luz. Morcegos dormem pendurados no teto."],
	],
	"m60": [
		["Arch", "Esse ronco... Tem um urso hibernando aqui dentro. E eu acabei de acordá-lo."],
	],
	"m61": [
		["Narrador", "Mais para dentro, a luz quase não chega."],
		["Arch", "Não enxergo as peças. Um conjunto ao lado ilumina. E o faro do lobo clareia tudo."],
	],
	"m65": [
		["Arch", "“A caverna ensina quem escuta. — T.” É o Teodor! Ele passou por aqui."],
		["Arch", "Três desenhos: uma flecha na brasa, uma no gelo e uma no cristal. Quero ver de perto, mas tem bicho na frente."],
	],
	"w65": [
		["Arch", "“A flecha pega emprestado o que a caverna tem. Cada tiro deixa uma marca. O tiro mais forte cobra todas de uma vez.”"],
		["Arch", "Entendi! As Flechas deixam brasa, geada ou faísca no inimigo. E o poder do arco solta tudo junto!"],
		["Narrador", "Arch aprendeu as Flechas Elementais. Oren espera em Alcor, ao pé da Árvore, para treinar com ele."],
	],
	"m66": [
		["Narrador", "No fundo da caverna, os bichos nunca viram o sol. São cegos e claros como leite."],
		["Arch", "Esses aqui não gostam de fogo. Hora de testar a parede do Teodor."],
	],
	"m70": [
		["Narrador", "Num salão de gelo, um Vigia de armadura antiga guarda um baú. Os olhos dele brilham azuis."],
		["Teodor", "Nin... guém... leva... o sol."],
		["Arch", "Teodor! Meu avô mandou lembranças. O Oren!"],
		["Teodor", "Oren... morreu... na Serra. Todos... morreram. Vá embora."],
	],
	"w70": [
		["Teodor", "Essa mira... Você tem a mão do menino do Oren."],
		["Teodor", "Doze anos guardando. O frio entrou em mim e eu esqueci por quê. Leve o amuleto. Eu quero descansar."],
		["Narrador", "O Amuleto do Sol esquenta na mão de Arch. Poder novo: Flecha Solar. Contra sombras e espectros, ela acerta de verdade."],
		["Arch", "Descanse, Vigia. Eu termino o que vocês começaram."],
	],
	"m71": [
		["Narrador", "Lá fora, o dia vai embora. E o capim da planície amanheceu com geada."],
		["Arch", "Eles sabem do amuleto. Estão vindo atrás de mim."],
	],
	"m72": [
		["Arch", "Esse vulto não pisa no chão. Flecha comum passa pela metade... A Flecha Solar, inteira."],
	],
	"m75": [
		["Narrador", "Nos portões de Alcor, um homem de capa cinzenta espera, com um anel de selo no dedo."],
		["Capa Cinzenta", "Então é você que carrega o sol. Mostre que aguenta o peso."],
		["Arch", "O anel... O Nico viu esse anel na mata! Foi você que pagou o Cardo!"],
	],
	"w75": [
		["Bram", "Chega. Você aguenta."],
		["Bram", "Meu nome é Bram. Seu pai era meu irmão. Paguei o Cardo para a carta nunca chegar ao rei."],
		["Arch", "Por quê?!"],
		["Bram", "Porque o rei ia mandar um menino atrás da Sombra. Errei o jeito, não o motivo. Agora eu vou junto."],
	],
	"m76": [
		["Bram", "Celeste escondia páginas do diário pelo litoral. Ela sabia que alguém viria."],
		["Arch", "Então vamos achar todas."],
	],
	"m77": [
		["Diário de Celeste", "“A geada desce da Serra à noite. Ele procura alguma coisa na praia.”"],
	],
	"m78": [
		["Diário de Celeste", "“Ele sobe sempre pelo mesmo caminho: a Trilha dos Vigias, até o Trono de Gelo, no cume.”"],
	],
	"m79": [
		["Diário de Celeste", "“Ontem ele me chamou com a voz da minha mãe. Ela morreu faz vinte anos.”"],
		["Bram", "“Ele usa a voz de quem perdemos.” Por isso ela escreveu na parede."],
	],
	"m80": [
		["Arch", "A última página está na gruta embaixo do farol. Alagada."],
		["Bram", "E alguma coisa grande mexe lá dentro. Oito braços, pelo jeito."],
	],
	"w80": [
		["Diário de Celeste", "“Se alguém ler isto: não escute a voz. Mire no frio.”"],
		["Arch", "Mire no frio... Vamos subir, tio."],
		["Bram", "Tio. Faz tempo que ninguém me chama assim."],
	],
	"m81": [
		["Bram", "Vinte trilhas até o cume. Os Vigias faziam em três dias."],
		["Arch", "Os bichos da serra não descem desde o Inverno Sem Fim. Vão estranhar a gente."],
	],
	"m86": [
		["Narrador", "Acima dos pinheiros, só capim baixo, pedra e vento. Lá de cima, águias vigiam tudo."],
		["Arch", "A neve aqui gruda nas peças. Precisa de duas jogadas para soltar."],
	],
	"m90": [
		["Narrador", "No ninho mais alto da Serra, uma águia enorme abre as asas cobertas de gelo."],
		["Bram", "A Águia-Real das Neves. Ela mergulha direto no escudo. Cuidado com a guarda."],
	],
	"m91": [
		["Narrador", "Pedra solta, encosta íngreme. Um passo errado e tudo desce."],
	],
	"m95": [
		["Narrador", "Pegadas de gelo do tamanho de rodas de carroça."],
		["Arch", "“O Dente-Frio acordou.” A carta do rei... é ele!"],
		["Bram", "Um gato do tamanho de um urso, com presas de gelo. Fogo, Arch. Fogo."],
	],
	"w95": [
		["Bram", "O frio dele era da Sombra. Olha: a geada está subindo de volta para o cume."],
	],
	"m96": [
		["Narrador", "A geleira. O vento corta e a neve congela as peças a cada golpe do inimigo."],
		["Bram", "Daqui para cima não vive nada. O que se mexe é a Sombra vestindo a forma de quem já morreu."],
	],
	"m97": [
		["Eco da Sombra", "Arch... filho... vem pra casa..."],
		["Bram", "Não escuta! É ela. Mire no frio!"],
	],
	"m98": [
		["Narrador", "Um Vigia feito de geada se levanta do gelo e fecha a passagem. Dentro da armadura, só frio."],
		["Bram", "Era um dos nossos. Agora é só o que a Sombra guardou. Fogo e tochas racham essa couraça!"],
	],
	"m99": [
		["Narrador", "Diante do Trono de Gelo, o vento para de soprar. Três vultos se levantam da neve."],
		["Arch", "Cardo... Grumo... Teodor?"],
		["Bram", "Não são eles. É só o que a Sombra guardou de cada um."],
	],
	"w99": [
		["Narrador", "O Amuleto do Sol brilha mais forte. Arch ganhou mais um ponto de habilidade."],
		["Bram", "É agora. Juntos."],
	],
	"m100": [
		["A Sombra", "O menino e o irmão covarde. Vieram morrer onde os Vigias morreram."],
		["Bram", "Os Vigias venceram você aqui. E hoje o menino tem o sol."],
		["Arch", "Corda tensa, mão calma."],
	],
	"x100": [
		["A Sombra", "Chega de brincar. Ninguém se defende do inverno inteiro."],
	],
	"y100": [
		["Bram", "Arch... corda tensa... mão calma..."],
		["Arch", "TIO!"],
	],
	"w100": [
		["A Sombra", "Você cresceu, Arch..."],
		["Arch", "Essa voz... Pai?"],
		["Narrador", "A Sombra se desfez em neve. O vento voltou a soprar, morno, pela primeira vez em doze anos."],
		["Narrador", "Em Alcor, uma pena cinzenta foi posta sobre a capa de Bram. E outra, nova, foi presa no capuz de Arch."],
		["Mestre Oren", "Pena se ganha, não se pede. Você ganhou a sua, Vigia."],
		["Mestre Oren", "Aquela luz que tomou seu corpo tem nome: Despertar. Venha à árvore, em Alcor, e eu ensino a chamá-la."],
	],
	# depois de aprender o Despertar, em Alcor
	"fim2": [
		["Mestre Oren", "Está vendo? A luz sempre foi sua. Agora você sabe chamar."],
		["Arch", "Eu ouvi a voz do meu pai, vô. Eu vou descobrir por quê."],
		["Narrador", "Fim do Ato 2. Obrigado por jogar até aqui! A história continua."],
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
	{"title": "Planície dos Ventos", "text": "Capim até o horizonte, lebres, gaviões e manadas de auroques. No fim, a boca da Caverna do Eco."},
	{"title": "Caverna do Eco", "text": "Ainda entra luz pela boca. Morcegos no teto, pedras caídas no chão."},
	{"title": "A Penumbra", "text": "A luz quase não chega. Grilos saltam no escuro e o veneno anda em mil pés."},
	{"title": "Fundo da Caverna", "text": "Escuridão total, água negra e bichos cegos. Em algum lugar, Teodor guarda o sol."},
	{"title": "O Caminho de Volta", "text": "A planície ao entardecer, com geada no capim. Os servos da Sombra querem o amuleto."},
	{"title": "De Volta ao Farol", "text": "As páginas do diário de Celeste estão escondidas entre as pedras da maré."},
	{"title": "Serra Branca: Pinheiros", "text": "A Trilha dos Vigias começa entre pinheiros nevados. Linces e cervos estranham visitas."},
	{"title": "Campos de Altitude", "text": "Acima das árvores: capim baixo, cabras, marmotas e águias no céu."},
	{"title": "Encosta de Pedra Solta", "text": "Pedra que rola, abutres e um gato das neves que ninguém vê chegar."},
	{"title": "Geleira e Cume", "text": "Nevasca, ecos com voz de gente e, no alto, o Trono de Gelo."},
]
