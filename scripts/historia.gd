extends RefCounted
## História de Pena & Corda. Chaves: "m<N>" = antes da fase N; "w<N>" = logo depois da primeira vitória nela;
## "x50" = no meio da luta com a Sombra; "c<N>" = conversas de Alcor.
## Falantes reconhecidos: ver CAST em dialog.gd. Bíblia: shared/biblia_mundo.md.
## Cada fala é [falante, texto, emoção]; a emoção é opcional ("bravo", "triste", "surpreso", "serio", "feliz",
## "medo", "dor") e escolhe o rosto do retrato (dialog.gd). Sem ela, vale o rosto de repouso de cada um.
## Regra: poucas falas por marco, 1-2 frases cada; no máximo uma dica de jogo e uma pista do mistério.

const STORY := {
	"m1": [
		["Narrador", "Pedravale, fim de outono. Aos pés da Serra Branca, a vila dorme tranquila... por enquanto."],
		["Mestre Oren", "Corda tensa, mão calma, Arch. Comece pelos alvos de palha.", "serio"],
		["Arch", "Meu pai era Vigia. Um dia eu também vou ganhar a minha pena cinzenta!", "feliz"],
		["Mestre Oren", "Pena se ganha, não se pede. Junte três flechas em linha. Com quatro ou cinco, o disparo fica mais forte.", "feliz"],
	],
	"m3": [
		["Mestre Oren", "Esse alvo balança e tem uma tábua na frente. Flecha comum só arranha.", "serio"],
		["Mestre Oren", "Junte Penas roxas até o arco brilhar e toque nele: o Disparo Certeiro atravessa a tábua.", "serio"],
	],
	"m4": [
		["Tomé, o pastor", "Arch! Os coelhos estão comendo a horta inteira... e MORDERAM a Dona Lã!", "medo"],
		["Arch", "Coelho mordendo ovelha? Isso não é normal.", "surpreso"],
		["Mestre Oren", "Bicho com fome revida. Junte Escudos para bloquear e Ervas para curar.", "serio"],
		["Mestre Oren", "E quando ele saltar, erga o arco na hora certa: um toque quando o anel encostar segura parte do golpe.", "serio"],
	],
	"m10": [
		["Tomé, o pastor", "É o Rasga-Raiz! O javali mais velho do bosque está revirando a plantação!", "medo"],
		["Mestre Oren", "Ele nunca sai da mata. Alguma coisa o espantou de lá.", "serio"],
		["Arch", "Seja o que for, ele não passa da cerca. Deixa comigo!", "bravo"],
		["Mestre Oren", "Contra ele você terá poucas jogadas. Respire. Cada flecha conta.", "serio"],
	],
	"m16": [
		["Narrador", "No Bosque das Bétulas, os pássaros pararam de cantar."],
		["Arch", "Mestre, pegada de lobo! E tem gelo dentro dela... em pleno outono.", "surpreso"],
		["Vó Ilda", "Minha avó dizia: quando a geada pisa antes da neve, o Dente-Frio acordou.", "medo"],
		["Mestre Oren", "Histórias de velha. Não encoste no gelo, Arch. Siga em frente.", "serio"],
	],
	"m18": [
		["Narrador", "No alto da colina, as pedras da velha Torre dos Vigias dormem cobertas de musgo."],
		["Arch", "Tem uma pena cinzenta presa nas pedras... quebrada.", "surpreso"],
		["Mestre Oren", "É minha. Seis Vigias subiram a Serra no Inverno Sem Fim. Só eu desci.", "triste"],
		["Arch", "Meu pai estava entre eles, não estava?", "triste"],
		["Mestre Oren", "...Hoje não, Arch. Primeiro, o rebanho.", "triste"],
	],
	"m19": [
		["Narrador", "Naquela noite, os uivos desceram da colina até a porta do curral."],
		["Tomé, o pastor", "Três lobos rondando o rebanho! A Bolinha nem come mais, de tanto medo!", "medo"],
		["Arch", "Então vou acabar com essa matilha de uma vez!", "bravo"],
		["Mestre Oren", "Não. Um Vigia guarda, não caça. Espante-os, e guarde a raiva para a mira.", "serio"],
	],
	"m20": [
		["Tomé, o pastor", "O Lobo Alfa encurralou a Dona Lã no alto da colina! Ela é velhinha, Arch!", "medo"],
		["Lobo Alfa", "(rosnado grave, que faz o chão tremer)", "bravo"],
		["Mestre Oren", "Olhe o flanco dele. Gelo. Ele não desceu por maldade.", "serio"],
		["Arch", "Corda tensa, mão calma. Não vou matá-lo... vou fazer ele ir embora.", "serio"],
	],
	"w20": [
		["Narrador", "O Lobo Alfa recua, mancando do flanco gelado, e some rumo à Serra Branca."],
		["Filhote", "(ganido baixinho, atrás de uma pedra)", "triste"],
		["Arch", "Ei, pequeno... ficou pra trás? A sua pata está congelada!", "surpreso"],
		["Arch", "Mestre... o Alfa não estava caçando. Estava fugindo.", "triste"],
		["Mestre Oren", "Ferida de gelo não fecha com chá. Só conheço uma pessoa que cura isso: Malva, na cidade de Alcor.", "serio"],
		["Mestre Oren", "Você afastou sem matar. Amarre esta pena na sua corda, Vigia. E traga o pequeno.", "feliz"],
	],
	"m21": [
		["Mestre Oren", "Arch, escrevi ao rei Aldemar sobre o gelo. Lacrei com cera de lavanda: só ele pode abrir.", "serio"],
		["Arch", "Eu levo. E o pequeno vai na minha mochila, direto para a Malva.", "serio"],
		["Narrador", "Duas entregas, um caminho só. Pela primeira vez, Arch cruza o vau e deixa Pedravale para trás."],
	],
	"m22": [
		["Batedor", "Calma, garoto. Ninguém precisa sangrar hoje. A gente só quer a carta.", "bravo"],
		["Arch", "Ela tem dono. E não é você.", "serio"],
		["Batedor", "Tudo tem dono até ter outro. Pega ele, rapaziada!", "bravo"],
	],
	"w22": [
		["Narrador", "Enquanto Arch segurava dois, um terceiro levou a carta e sumiu na mata."],
		["Filhote", "(fareja o chão e puxa a capa de Arch)", "serio"],
		["Arch", "A cera de lavanda! Você sente o cheiro, pequeno? Então mostra o caminho.", "surpreso"],
	],
	"m25": [
		["Arch", "Tem mel derramado na trilha inteira... Isso não caiu sozinho.", "surpreso"],
		["Narrador", "Um rugido. Os ladrões chamaram um urso para fechar o caminho."],
		["Arch", "Enganaram você também, grandão. Eu só quero passar.", "serio"],
	],
	"m26": [
		["Nico", "Parado aí! Eu acerto um pardal a trinta passos!", "bravo"],
		["Arch", "E quando foi a última vez que você comeu?", "serio"],
		["Nico", "...Isso não é da sua conta!", "triste"],
	],
	"w26": [
		["Nico", "Tá bom, tá bom! Eles pagam em pão. Eu só vigio a trilha.", "triste"],
		["Nico", "Quem manda é o Cardo. Mas quem paga é um homem de capa cinza e anel de selo. Ele compra toda carta que vai para o rei.", "serio"],
		["Arch", "Toda carta? ...Come este queijo, Nico. E volta para casa.", "surpreso"],
		["Nico", "O acampamento fica depois do portão de troncos. Boa sorte, arqueiro.", "feliz"],
	],
	"m28": [
		["Narrador", "O portão é de toras. E o porteiro usa uma porta de celeiro como escudo."],
		["Arch", "Madeira grossa... O Disparo Certeiro atravessa.", "serio"],
	],
	"m30": [
		["Cardo", "Então é você o pastorzinho que anda espantando os meus homens.", "bravo"],
		["Arch", "A carta do rei. Agora.", "bravo"],
		["Cardo", "Cardo, o Rei da Mata Funda, não devolve nada. Vem buscar!", "bravo"],
	],
	"w30": [
		["Cardo", "Chega! Leva a tua carta... Isso não acaba aqui, arqueirozinho!", "bravo"],
		["Cardo", "O homem de cinza paga mais do que a tua vila inteira vale!", "bravo"],
		["Arch", "O lacre está inteiro. Ele nem teve tempo de abrir.", "feliz"],
		["Filhote", "(treme de frio, encolhido na mochila)", "triste"],
		["Arch", "Aguenta, pequeno. Alcor fica logo depois dos campos.", "triste"],
	],
	"m33": [
		["Batedor", "Pedágio do rei! Dez moedas por cabeça!", "bravo"],
		["Arch", "Desde quando o rei cobra pedágio de máscara?", "serio"],
	],
	"m35": [
		["Guarda", "Alto! Ninguém entra em Alcor com arco na mão.", "bravo"],
		["Arch", "Trago uma carta para o rei. Em mãos.", "serio"],
		["Capitã Íris", "Todo impostor diz isso. Mostre que atira como um Vigia, e eu mesma abro o portão.", "serio"],
	],
	"w35": [
		["Capitã Íris", "Basta! Só vi essa mira uma vez, há doze anos. Abram o portão!", "surpreso"],
		["Narrador", "Alcor, a cidade branca. O rei quebra o lacre de lavanda e lê em silêncio."],
		["Rei Aldemar", "“O gelo voltou a andar. O Dente-Frio acordou.” Oren não escreve à toa.", "serio"],
		["Arch", "Majestade... o que é o Dente-Frio?", "surpreso"],
		["Rei Aldemar", "O inverno que levou os Vigias. Só uma pessoa sabe como ele dormiu da outra vez: Celeste, a guardiã do farol.", "triste"],
		["Rei Aldemar", "Faz três luas que ela não responde. Vá até o litoral, encontre Celeste e traga-a até mim.", "serio"],
		["Rei Aldemar", "Antes, treine com a minha capitã. E leve o pequeno à Malva. Alcor também é a sua casa.", "feliz"],
	],
	"m36": [
		["Malva", "A ferida dele é de gelo velho. Preciso de ervas-lua, e elas só abrem perto de tochas acesas.", "triste"],
		["Arch", "Então eu acendo as tochas. Cuida dele até eu voltar?", "triste"],
		["Malva", "Já arrumei a caminha. Oito ervas-lua e quatro potes de mel, menino. Vai!", "feliz"],
	],
	"m37": [
		["Capitã Íris", "Esse urso investe de longe e derruba quem estiver na frente.", "serio"],
		["Capitã Íris", "Lembra do pátio? Uma Flecha de Corda prende as patas dele. Troque o poder no mapa antes de entrar.", "serio"],
	],
	"m38": [
		["Narrador", "Fogueiras na encosta. Vozes que não são de gente."],
		["Goblin", "Erva brilha! Erva é NOSSA!", "bravo"],
	],
	"m40": [
		["Grumo", "PONTE do Grumo! Quem passa, paga. Quem não paga, CAI!", "bravo"],
		["Arch", "E quanto custa?", "serio"],
		["Grumo", "Tudo!", "bravo"],
	],
	"w40": [
		["Grumo", "Grumo cansou... Passa, passa! Do outro lado é pior mesmo.", "triste"],
		["Narrador", "A ponte marca o fim do condado. Ninguém de Pedravale jamais pisou do outro lado."],
		["Arch", "Corda tensa, mão calma. Um passo de cada vez.", "serio"],
	],
	"m41": [
		["Arch", "O mapa do rei acaba aqui. Daqui em diante só tem escrito “brejo” e o desenho de um sapo.", "serio"],
		["Arch", "E estes cipós estão... crescendo? Se eu não cortar, eles se espalham!", "surpreso"],
	],
	"m44": [
		["Narrador", "Luzes azuis dançam na água. Quem as segue não volta."],
		["Arch", "Prefiro as minhas tochas.", "serio"],
	],
	"m46": [
		["Arch", "Esse cheiro... é sal?", "surpreso"],
		["Narrador", "Atrás da última duna apareceu o mar, do tamanho do céu. Arch ficou um bom tempo sem dizer nada."],
	],
	"m48": [
		["Pirata", "Achado não é roubado! O que o mar cospe na praia é nosso!", "bravo"],
		["Arch", "Só procuro a guardiã do farol.", "serio"],
		["Pirata", "Então procura um fantasma. Aquele farol não acende faz três luas.", "serio"],
	],
	"m49": [
		["Arch", "A porta está aberta. E tem geada na escada... aqui, na praia?", "medo"],
	],
	"m50": [
		["Arch", "Não... Ela escreveu na parede: “Ele usa a voz de quem perdemos.”", "medo"],
		["Narrador", "Um vulto se solta da sombra da escada."],
		["Arch", "Quem é você?!", "bravo"],
	],
	"x50": [
		["A Sombra", "...Boa mira. Pena que nenhuma encostou em mim.", "bravo"],
		["Arch", "Como assim? Eu vi você cair!", "surpreso"],
		["A Sombra", "Você viu o que eu quis. A mesma mão, a mesma teimosia... mas você ainda não está pronto, pequeno Vigia.", "bravo"],
	],
	"w50": [
		["Narrador", "Frio. Depois, silêncio."],
		["Malva", "Ele abriu os olhos! Fique deitado, menino.", "feliz"],
		["Capitã Íris", "Seu lobo arrastou você por três dias. Não deixou ninguém chegar perto até ver os portões de Alcor.", "serio"],
		["Mestre Oren", "Vim de Pedravale assim que soube. Arch... nenhuma flecha encostou nela, não foi?", "triste"],
		["Arch", "Eu acertei, Mestre! A vida dela caía...", "triste"],
		["Mestre Oren", "Ela fingiu. Fez o mesmo conosco, há doze anos. Descanse. Amanhã eu conto o que nunca contei.", "triste"],
	],
	# ---------------- Ato 2 ----------------
	"m51": [
		["Mestre Oren", "No Inverno Sem Fim, seis Vigias subimos a Serra Branca. A Sombra bebia a geada, e nenhuma flecha a tocava.", "serio"],
		["Mestre Oren", "Teodor carregava o Amuleto do Sol. Perto dele, a flecha encostava. Foi assim que a vencemos.", "serio"],
		["Mestre Oren", "Enterramos o amuleto no fundo da Caverna do Eco, além da Planície dos Ventos. Teodor ficou de guarda.", "serio"],
		["Arch", "E o meu pai?", "triste"],
		["Mestre Oren", "Seu pai era meu filho, Arch. Eu sou o pai do seu pai. Devia ter dito antes.", "triste"],
		["Arch", "...Vô.", "surpreso"],
		["Arch", "Então eu vou buscar esse amuleto.", "serio"],
		["Mestre Oren", "Siga o vento até a boca da caverna. E leve o lobo: no escuro, o faro dele vale mais que os seus olhos.", "serio"],
	],
	"m54": [
		["Arch", "A terra está tremendo... É uma manada inteira!", "surpreso"],
	],
	"m55": [
		["Narrador", "Na boca da Caverna do Eco, um auroque branco como neve bufa e raspa o chão."],
		["Arch", "Ele não deixa ninguém passar. Nem bicho, nem gente.", "serio"],
	],
	"m56": [
		["Arch", "Pedra caída no meio do caminho... Duas jogadas do lado e ela racha.", "serio"],
		["Narrador", "Da boca da caverna ainda entra luz. Morcegos dormem pendurados no teto."],
	],
	"m60": [
		["Arch", "Esse ronco... Tem um urso hibernando aqui dentro. E eu acabei de acordá-lo.", "medo"],
	],
	"m61": [
		["Narrador", "Mais para dentro, a luz quase não chega."],
		["Arch", "Não enxergo as peças. Um conjunto ao lado ilumina. E o faro do lobo clareia tudo.", "serio"],
	],
	"m65": [
		["Arch", "“A caverna ensina quem escuta. — T.” É o Teodor! Ele passou por aqui.", "surpreso"],
		["Arch", "Três desenhos: uma flecha na brasa, uma no gelo e uma no cristal. Quero ver de perto, mas tem bicho na frente.", "serio"],
	],
	"w65": [
		["Arch", "“A flecha pega emprestado o que a caverna tem. Cada tiro deixa uma marca. O tiro mais forte cobra todas de uma vez.”", "serio"],
		["Arch", "Entendi! As Flechas deixam brasa, geada ou faísca no inimigo. E o poder do arco solta tudo junto!", "feliz"],
		["Narrador", "Arch aprendeu as Flechas Elementais. Oren espera em Alcor, ao pé da Árvore, para treinar com ele."],
	],
	"m66": [
		["Narrador", "No fundo da caverna, os bichos nunca viram o sol. São cegos e claros como leite."],
		["Arch", "Esses aqui não gostam de fogo. Hora de testar a parede do Teodor.", "serio"],
	],
	"m70": [
		["Narrador", "Num salão de gelo, um Vigia de armadura antiga guarda um baú. Os olhos dele brilham azuis."],
		["Teodor", "Nin... guém... leva... o sol.", "serio"],
		["Arch", "Teodor! Meu avô mandou lembranças. O Oren!", "feliz"],
		["Teodor", "Oren... morreu... na Serra. Todos... morreram. Vá embora.", "triste"],
	],
	"w70": [
		["Teodor", "Essa mira... Você tem a mão do menino do Oren.", "surpreso"],
		["Teodor", "Doze anos guardando. O frio entrou em mim e eu esqueci por quê. Leve o amuleto. Eu quero descansar.", "triste"],
		["Narrador", "O Amuleto do Sol esquenta na mão de Arch. Poder novo: Flecha Solar. Contra sombras e espectros, ela acerta de verdade."],
		["Arch", "Descanse, Vigia. Eu termino o que vocês começaram.", "triste"],
	],
	"m71": [
		["Narrador", "Lá fora, o dia vai embora. E o capim da planície amanheceu com geada."],
		["Arch", "Eles sabem do amuleto. Estão vindo atrás de mim.", "serio"],
	],
	"m72": [
		["Arch", "Esse vulto não pisa no chão. Flecha comum passa pela metade... A Flecha Solar, inteira.", "surpreso"],
	],
	"m75": [
		["Narrador", "Nos portões de Alcor, um homem de capa cinzenta espera, com um anel de selo no dedo."],
		["Capa Cinzenta", "Então é você que carrega o sol. Mostre que aguenta o peso.", "serio"],
		["Arch", "O anel... O Nico viu esse anel na mata! Foi você que pagou o Cardo!", "bravo"],
	],
	"w75": [
		["Bram", "Chega. Você aguenta.", "serio"],
		["Bram", "Meu nome é Bram. Seu pai era meu irmão. Paguei o Cardo para a carta nunca chegar ao rei.", "triste"],
		["Arch", "Por quê?!", "bravo"],
		["Bram", "Porque o rei ia mandar um menino atrás da Sombra. Errei o jeito, não o motivo. Agora eu vou junto.", "triste"],
	],
	"m76": [
		["Bram", "Celeste escondia páginas do diário pelo litoral. Ela sabia que alguém viria.", "serio"],
		["Arch", "Então vamos achar todas.", "serio"],
	],
	"m77": [
		["Diário de Celeste", "“A geada desce da Serra à noite. Ele procura alguma coisa na praia.”"],
	],
	"m78": [
		["Diário de Celeste", "“Ele sobe sempre pelo mesmo caminho: a Trilha dos Vigias, até o Trono de Gelo, no cume.”"],
	],
	"m79": [
		["Diário de Celeste", "“Ontem ele me chamou com a voz da minha mãe. Ela morreu faz vinte anos.”"],
		["Bram", "“Ele usa a voz de quem perdemos.” Por isso ela escreveu na parede.", "triste"],
	],
	"m80": [
		["Arch", "A última página está na gruta embaixo do farol. Alagada.", "serio"],
		["Bram", "E alguma coisa grande mexe lá dentro. Oito braços, pelo jeito.", "serio"],
	],
	"w80": [
		["Diário de Celeste", "“Se alguém ler isto: não escute a voz. Mire no frio.”"],
		["Arch", "Mire no frio... Vamos subir, tio.", "serio"],
		["Bram", "Tio. Faz tempo que ninguém me chama assim.", "feliz"],
	],
	"m81": [
		["Bram", "Vinte trilhas até o cume. Os Vigias faziam em três dias.", "serio"],
		["Arch", "Os bichos da serra não descem desde o Inverno Sem Fim. Vão estranhar a gente.", "serio"],
	],
	"m86": [
		["Narrador", "Acima dos pinheiros, só capim baixo, pedra e vento. Lá de cima, águias vigiam tudo."],
		["Arch", "A neve aqui gruda nas peças. Precisa de duas jogadas para soltar.", "serio"],
	],
	"m90": [
		["Narrador", "No ninho mais alto da Serra, uma águia enorme abre as asas cobertas de gelo."],
		["Bram", "A Águia-Real das Neves. Ela mergulha direto no escudo. Cuidado com a guarda.", "serio"],
	],
	"m91": [
		["Narrador", "Pedra solta, encosta íngreme. Um passo errado e tudo desce."],
	],
	"m95": [
		["Narrador", "Pegadas de gelo do tamanho de rodas de carroça."],
		["Arch", "“O Dente-Frio acordou.” A carta do rei... é ele!", "medo"],
		["Bram", "Um gato do tamanho de um urso, com presas de gelo. Fogo, Arch. Fogo.", "bravo"],
	],
	"w95": [
		["Bram", "O frio dele era da Sombra. Olha: a geada está subindo de volta para o cume.", "surpreso"],
	],
	"m96": [
		["Narrador", "A geleira. O vento corta e a neve congela as peças a cada golpe do inimigo."],
		["Bram", "Daqui para cima não vive nada. O que se mexe é a Sombra vestindo a forma de quem já morreu.", "serio"],
	],
	"m97": [
		["Eco da Sombra", "Arch... filho... vem pra casa...", "triste"],
		["Bram", "Não escuta! É ela. Mire no frio!", "bravo"],
	],
	"m98": [
		["Narrador", "Um Vigia feito de geada se levanta do gelo e fecha a passagem. Dentro da armadura, só frio."],
		["Bram", "Era um dos nossos. Agora é só o que a Sombra guardou. Fogo e tochas racham essa couraça!", "triste"],
	],
	"m99": [
		["Narrador", "Diante do Trono de Gelo, o vento para de soprar. Três vultos se levantam da neve."],
		["Arch", "Cardo... Grumo... Teodor?", "medo"],
		["Bram", "Não são eles. É só o que a Sombra guardou de cada um.", "serio"],
	],
	"w99": [
		["Narrador", "O Amuleto do Sol brilha mais forte. Arch ganhou mais um ponto de habilidade."],
		["Bram", "É agora. Juntos.", "serio"],
	],
	"m100": [
		["A Sombra", "O menino e o irmão covarde. Vieram morrer onde os Vigias morreram.", "bravo"],
		["Bram", "Os Vigias venceram você aqui. E hoje o menino tem o sol.", "bravo"],
		["Arch", "Corda tensa, mão calma.", "serio"],
	],
	"x100": [
		["A Sombra", "Chega de brincar. Ninguém se defende do inverno inteiro.", "bravo"],
	],
	"y100": [
		["Bram", "Arch... corda tensa... mão calma...", "dor"],
		["Arch", "TIO!", "dor"],
	],
	# a voz vem enquanto a Sombra se desfaz, antes da cinemática do amanhecer
	"z100": [
		["A Sombra", "Você cresceu, Arch...", "triste"],
		["Arch", "Essa voz... Pai?", "surpreso"],
	],
	"w100": [
		["Narrador", "A Sombra se desfez em neve. O vento voltou a soprar, morno, pela primeira vez em doze anos."],
		["Narrador", "Em Alcor, uma pena cinzenta foi posta sobre a capa de Bram. E outra, nova, foi presa no capuz de Arch."],
		["Mestre Oren", "Pena se ganha, não se pede. Você ganhou a sua, Vigia.", "feliz"],
		["Mestre Oren", "Aquela luz que tomou seu corpo tem nome: Despertar. Venha à árvore, em Alcor, e eu ensino a chamá-la.", "feliz"],
	],
	# depois de aprender o Despertar, em Alcor
	"fim2": [
		["Mestre Oren", "Está vendo? A luz sempre foi sua. Agora você sabe chamar.", "feliz"],
		["Arch", "Eu ouvi a voz do meu pai, vô. Eu vou descobrir por quê.", "triste"],
		["Narrador", "Fim do Ato 2. No castelo, Alcor prepara uma festa. E a estrada de casa espera."],
	],
	# ---------- Ato 3: o rastro do dragão (0.15) ----------
	"m101": [
		["Rei Aldemar", "Ao Vigia mais novo de Alcor! E ao mais velho, que ficou no cume.", "feliz"],
		["Arch", "Queria que o tio Bram ouvisse isso.", "triste"],
		["Mestre Oren", "Ele ouviu. Vou na frente, preparar a casa. Espero você em Pedravale com o fogo aceso.", "feliz"],
		["Arch", "Vô... a voz da Sombra era a do meu pai. Ainda não sei por quê.", "triste"],
	],
	"w101": [
		["Arch", "As lebres correram para o lado errado. Do que elas estão fugindo?", "surpreso"],
	],
	"m103": [
		["Arch", "O céu está vermelho para os lados de casa. E o sol já se pôs faz tempo.", "medo"],
	],
	"m104": [
		["Arch", "Vô! VÔ!", "medo"],
		["Mestre Oren", "Aqui, menino. Só chamusquei a barba.", "triste"],
		["Arch", "E a Vó Ilda? O Tomé? A Marta?", "medo"],
		["Mestre Oren", "Todos saíram. Toquei o sino quando vi a sombra no céu. Estão na estrada de Alcor, com o que deu para carregar.", "serio"],
		["Mestre Oren", "Foi um dragão, Arch. Faz duzentos anos que ninguém via um. O gelo da Sombra prendia mais coisa do que a gente sabia.", "serio"],
		["Arch", "Então fui eu que soltei ele.", "triste"],
		["Mestre Oren", "Você soltou a primavera. O resto a gente resolve. Corda tensa, mão calma.", "serio"],
	],
	"w104": [
		["Vó Ilda", "Alcor deu uma rua inteira para a gente, meu bem. Já tem panela no fogo!", "feliz"],
		["Mestre Oren", "Eu cuido deles. Você, siga o rastro. Bicho desse tamanho não se esconde.", "serio"],
		["Narrador", "As construções da Vila agora ficam em Alcor, no Bairro de Pedravale."],
	],
	"m107": [
		["Arch", "Nem um auroque no pasto. Só capim queimado, em linha reta.", "serio"],
	],
	"m110": [
		["Narrador", "Um auroque atravessou o fogo do dragão e saiu do outro lado em brasa."],
		["Arch", "Calma, grandão. Esse fogo não é seu.", "serio"],
	],
	"w110": [
		["Arch", "As marcas de garra vão para as colinas. Espera... tem alguém chorando?", "surpreso"],
	],
	"m111": [
		["Narrador", "Na beira da estrada, uma menina de uma sandália só soluça abraçada a uma cesta vazia."],
		["Lia", "Os verdinhos levaram minha mãe e meu pai!", "triste"],
		["Arch", "Goblins? Eu conheço o rei deles. A gente vai buscar os dois, Lia. Hoje.", "serio"],
		["Lia", "Não é o Grumo. É o pai dele. O rei VELHO voltou.", "triste"],
	],
	"w111": [
		["Arch", "Fica atrás do lobo. Ninguém passa por ele.", "serio"],
		["Lia", "Ele morde?", "triste"],
		["Arch", "Só quem merece.", "feliz"],
	],
	"m115": [
		["Goblin", "Rei Velho não gosta de visita! Rei Velho cobra estrada, cobra ponte e cobra GENTE!"],
		["Arch", "O Grumo só cobrava a ponte.", "serio"],
		["Goblin", "Grumo é mole! Grumo está de castigo!"],
	],
	"m120": [
		["Goblin", "O fogo do céu queimou a toca de cima! Rei Velho mandou pegar gente para cavar toca nova!"],
		["Arch", "Então o dragão passou por aqui também.", "surpreso"],
	],
	"w122": [
		["Lia", "Essa fita é da minha mãe! Ela deixou cair para eu achar!", "feliz"],
	],
	"m125": [
		["Mãe da Lia", "Lia? Filha, é você?"],
		["Lia", "Mãe! Eu trouxe um Vigia! E um lobo!", "feliz"],
		["Mãe da Lia", "A chave fica no cinto do rei. Cuidado com o martelo: primeiro ele ergue, depois ele desce."],
	],
	"m130": [
		["Grumaço", "Então é este. O menino que fez meu filho baixar a clava."],
		["Arch", "Solte essa gente e eu vou embora.", "serio"],
		["Grumaço", "O fogo do céu tomou a minha casa. Eu tomo os braços que eu quiser!"],
	],
	"w130": [
		["Grumaço", "Corram, verdes! Hoje você fez um inimigo para a vida toda, Vigia. Todo goblin vai saber o seu nome!"],
		["Lia", "Mãe! Pai!", "feliz"],
		["Mãe da Lia", "Obrigada, Vigia. Da pedreira a gente viu o dragão. Voava para o sul, sem parar para nada."],
		["Arch", "O que tem no sul?", "serio"],
		["Mãe da Lia", "Solstício. A cidade grande. Se você correr, talvez chegue antes dele."],
	],
	"m131": [
		["Arch", "Solstício. Sem muralha até lá, só estrada e cinza. Vamos, lobo.", "serio"],
	],
	"m134": [
		["Arch", "Botas na lama. Muitas. E cavalos carregados. Isso não é dragão. É ladrão.", "serio"],
	],
	"m135": [
		["Narrador", "No fim de um povoado, uma capela sem metade do telhado. Na porta, um homem de armadura não se mexe."],
		["Cavaleiro", "Parado. Se veio pelas joias, chegou tarde."],
		["Arch", "Vim pelo dragão. O que houve aqui?", "surpreso"],
		["Cavaleiro", "Ele levou o telhado. Os ladrões levaram o resto: as joias da igreja, enquanto o povo apagava o fogo."],
		["Arch", "Eu ajudo você a pegar os ladrões. E você me ajuda com o dragão.", "serio"],
		["Cavaleiro", "Jurei proteger este altar. Aceito o trato, Vigia. Eles ainda estão no pátio. Fique atrás do meu escudo."],
	],
	"w135": [
		["Arch", "Você não me disse o seu nome.", "feliz"],
		["Cavaleiro", "Cavaleiro serve. O arsenal da igreja ficou de pé. Use o que precisar."],
	],
	"m136": [
		["Cavaleiro", "Ferradura funda: cavalos carregados. O meu conhece o cheiro deles."],
		["Arch", "O seu cavalo é meio lobo?", "feliz"],
	],
	"m138": [
		["Cavaleiro", "Fogueira fria. Dormiram aqui faz dois dias. Estamos perto."],
	],
	"w139": [
		["Cavaleiro", "Esta trilha só leva a um lugar: a mina velha."],
		["Arch", "Não estava abandonada?", "surpreso"],
		["Cavaleiro", "Estava. Dizem que virou a toca deles."],
	],
	"m140": [
		["Batedor", "Dois contra dois, capa verde. Mais justo, impossível."],
		["Arch", "Três. Você esqueceu o lobo.", "feliz"],
		["Cavaleiro", "Escolha o seu alvo, Vigia. Eu seguro o que vier."],
	],
	"m141": [
		["Narrador", "A entrada da mina engole a luz. O cavalo passa na frente, com a lanterna no peito."],
		["Cavaleiro", "Ele nunca teve medo do escuro. Eu finjo bem."],
	],
	"m143": [
		["Arch", "Que pó roxo é esse nos trilhos?", "surpreso"],
		["Cavaleiro", "Cubra a boca. É esporo, e é novo. Este lugar foi tomado faz poucos dias."],
	],
	"m146": [
		["Batedor", "Não... não desce lá... a gente só queria um lugar para guardar o ouro..."],
		["Cavaleiro", "Os olhos dele estão roxos. O fungo manda neles agora."],
	],
	"m149": [
		["Arch", "Quanto mais fundo, mais esporo.", "medo"],
		["Cavaleiro", "Então o que solta os esporos está no fundo. Junto com o meu tesouro."],
	],
	"m150": [
		["Narrador", "Na última sala, as joias brilham aos pés de uma coisa que já foi raiz, tronco e pedra. No meio dela, algo pulsa."],
		["Cavaleiro", "O Coração Fúngico. Meu avô contava essa história para eu não entrar em minas."],
		["Arch", "Enquanto houver esporo, ele se cura. A gente limpa e acerta. E fogo, muito fogo.", "serio"],
	],
	"w150": [
		["Narrador", "O Coração parou de bater. O roxo virou poeira e, pelos túneis, os ladrões acordaram sem saber onde estavam."],
		["Cavaleiro", "As joias voltam para o altar. Você cumpriu a sua palavra, Vigia. Agora é a minha vez."],
		["Arch", "O dragão foi para Solstício.", "serio"],
		["Cavaleiro", "Então partimos ao amanhecer."],
		["Narrador", "A estrada para Solstício continua em breve. Obrigado por jogar até aqui!"],
	],
}

## Fala trocada quando o lobo ainda não foi curado (ver story() em game_data.gd).
const W50_SEM_LOBO := ["Capitã Íris", "Um pescador achou você na areia e trouxe na carroça. Três dias sem abrir os olhos.", "serio"]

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
	{"title": "A Estrada de Casa", "text": "Os Campos Reais em paz, enfim. Mas os bichos correm todos para o mesmo lado."},
	{"title": "Pedravale em Cinzas", "text": "O que o inverno não levou, o fogo levou. O rastro do dragão corta o pasto ao meio."},
	{"title": "Colinas dos Goblins", "text": "Terra remexida, fumaça verde e pegadas pequenas que entram na pedra."},
	{"title": "Toca dos Goblins", "text": "Túneis baixos e tortos. Alguém lá dentro bate pedra dia e noite."},
	{"title": "Salão do Velho Rei", "text": "Tochas, celas e um trono de sucata. O pai de Grumo nunca se aposentou."},
	{"title": "Estrada da Capela", "text": "O caminho para Solstício passa por um povoado que o dragão também visitou."},
	{"title": "Rastro dos Cavalos", "text": "Mata fechada e marcas de ferradura. Os ladrões da igreja passaram por aqui."},
	{"title": "Mina Velha", "text": "Trilhos enferrujados e escoras podres. O cavalo vai na frente, com a lanterna."},
	{"title": "Jardim Fúngico", "text": "O fundo da mina floresceu em roxo. O ar brilha, e não é bom sinal."},
]
