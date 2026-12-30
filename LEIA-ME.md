# Pena & Corda — versão Godot 0.15 (fases 1 a 150)

## O que há de novo na 0.15.0
- **Fases 101 a 150** (Ato 3): festa em Alcor, Pedravale em chamas, goblins (chefe 130), Cavaleiro (135), mina e Coração Fúngico (150). Regiões em `REGION_END`, roteiro em `historia.gd` (m101 a w150), cenas `festa`, `cinzas` e `tesouro` em `cinema.gd`.
- **Cavaleiro** (`cavaleiro.gd`, da 135 em diante, `CAV_AT`): Escudo (1) e Moeda (4) saem do tabuleiro e entra a peça 6 (dano, escudo e carga). Só ele dá escudo. 1 círculo = golpe com escudo; 2 círculos = oração (2 jogadas sem dano, +10% para os dois). Armas em `CAV_ARMAS`: maça com escudo de torre ou espada de duas mãos. Fica num plano atrás de Arch; o cavalo só entra e sai no começo da luta.
- **Igreja** (`igreja.gd`): melhora armas, escudo, armadura e o Galope com Joias da Capela. Seletor de aparência do cavalo (`skins`, `skin_cavalo`).
- **Dois inimigos** (`duo.gd`): fase 140 e algumas da mina. Cada um tem vida e contagem; `usa(i)` troca o contexto da batalha.
- **Mina:** `escuro: 3` (a lanterna do cavalo ilumina 43 das 64 casas) e `esporos` (cipó que envenena se não for limpo).
- **Despertar** (`desperto.gd`, `DESPERTOS`): poderes maiores com o Despertar ativo; com 3 cargas ou mais de um elemento, 9 combos novos (Fênix, Ciclone de Fogo, Supernova, Zero Absoluto, Cárcere Glacial, Aurora, Ira do Céu, Rede Elétrica, Juízo do Sol). Os três elementos juntos fazem a Convergência.
- **Vila em Alcor:** da 105 em diante a Vila vira o Bairro de Pedravale, com tudo o que já tinha.
- **Presente do dia:** prêmios maiores, baú de Ouro para cima no 7º dia e, só nas versões de teste (`skin_de_teste`), o Cavalo de Natal. Uma vez ganho, fica no save também na versão final.
- **Save v6:** quem venceu a 100 abre a 101 (`_migra_v6`). Dificuldade do Ato 3 em `hp_curve`, `HP_ATO3` e `enemy_stats`.
- Testes: `-- --qa --so015`. Teste completo: `-- --qa --vidas`. Capturas: `-- --shots=/pasta --v15=<cena>` (lista no começo de `shots15.gd`).
- Geradores da arte nova: `docs/arte_015/`. As fontes CJK só têm os caracteres usados: texto novo nesses idiomas pede refazer `fonts/{ja,ko,ko2,zh}.ttf` com `docs/arte_015/fontes.py`.

## O que há de novo na 0.14.0
- **Fase 100:** a Sombra (`sombra_final`) trava em 1 de vida até o Golpe do Inverno derrubar Bram (`_damage_enemy`, `_final_turno`); no Despertar ela volta a pelo menos 25%. Efeitos em `cena100.gd`. Teste em `_test_014`.
- **Elementos** (`GameData.TREE`, `REACOES`, `tree_info`): só Fogo, Gelo e Raio, 5 graus. As Flechas deixam cargas em quem as levou; o poder do arco consome todas (`battle.gd`, `_reage` e `_reacao_bate`), um elemento de cada vez, com efeito diferente por poder (`detona.gd`). Um elemento não reage com outro. Quem tinha Veneno recebe pontos, moedas e fungos de volta (`load_game`).
- **Lobo:** marca e susto só em quem levou a mordida; o Guardião dá escudo de 15% (não há mais vida extra); o Lobo da Serra tem três posturas (`POSTURAS`, em Alcor, aba Curandeira).
- **Golpe físico ou mágico** (`tipo` em `ENEMIES`), à vista da fase 66 em diante. **Flecha Solar** em dobro contra espectros (`espectro`).
- **Conjunto 2x2** (`board.gd`, forma `"Q"`): da fase 5 em diante. De Flechas ou Patas, o lobo dá um bote (`_bote_lobo`, 25% da mordida).
- **Bolsa na luta** (`bolsa.gd`): até 3 itens por luta, sem gastar jogada.
- **Baús de uma vez** (`Meta.open_all`), **missões do lugar** (`Meta.quest_ok`) e **trocar missão** por moedas.
- **Tutoriais em que o jogador faz:** `foco.gd` (buraco de luz sobre o que tocar) e `treino.gd` (campo de treino dos elementos e do Despertar). O "Obrigado por jogar" (`fim2`) vem depois do treino do Despertar.
- **Cinemáticas** (`cinema.gd`, `art/cine/`): farol (50), caverna (56), parede de Teodor (65), Trono de Gelo (100) e o amanhecer. Dá para rever em Opções.
- **Árvore nova** (`arvore_ui.gd`): mostra em números o que cada grau melhora.
- **Rostos:** falas com emoção (3º campo em `historia.gd`), inimigos com cara de inimigo. Mastim, Armadilheiro, morcego, cervo, cabra, auroque, grilo, escorpião, Teodor e espectros refeitos.
- **Economia:** mais ouro nas fases (`ouro_fase`, `ouro_inimigo`, `ouro_peca`), menos fungo, cristal, couro, concha e gelo eterno.
- Testes: `-- --qa --so014` (só a 0.14). Capturas: `-- --shots=/pasta --v14=regras:bolsa` (e `sprites`, `efeitos`, `cine`). `--v14=regras:final:100` joga a fase 100 sozinha até o "Obrigado por jogar".
- Geradores da arte nova (Blender e Python): `docs/arte_014/`.

## O que há de novo na 0.13.0
- **Despertar** (`GameData.AWAKE`, `battle.gd`, `widgets.DespBar`): aprendido em Alcor com o ponto da fase 100 (1 ponto a cada 100 fases). Um fio dourado enche com a saúde perdida (70% da saúde máxima enche tudo; escudo não conta; cura não esvazia). Cheio, vira botão: 3 jogadas com o dobro de dano causado e recebido, sem gastar jogada. Sinergias: Certeiro devolve 40% da carga, Corda prende +1 turno, Solar cura 15%, barra do lobo em dobro.
- **Árvore desenhada** (`arvore_ui.gd`): abas Elementos e Despertar, com ícones trancados (200, 300, 400 e 500).
- **Lobo até a fase 86:** Lobo do Eco (66, marca: +15% de dano por 2 jogadas) e Lobo da Serra (86, quebra defesas). O Guardião perdeu força (`PET`).
- **Inimigos com truques próprios** (`battle_hooks.gd`, `ABILITY_INFO`): cada chefe tem uma virada única na metade da saúde (`VIRADAS`); só o Lobo Alfa se enfurece. Inimigos novos: Urso-Branco, Guarda Congelado, Guardião de Gelo (98) e os três Ecos (99). Vento em 86, 87, 89 e 93.
- **Cenários novos** (Blender, `fundo_neve.py`): Serra Branca (`f9_`, fases 81 a 95) e Trono de Gelo (`f10_`, 96 a 100). No mapa, chão, pinheiros e pedras com neve (`chao8.jpg`, `m_pinheiro_neve.png`, `m_pedra_neve.png`).
- **Três poderes com cenas diferentes** (`poderes.gd`), **reação do inimigo** a fogo, gelo, veneno e raio (`reacoes.gd`), **escuridão e tinta** num shader só (`veu.gd`). Sem `instance uniform`.
- **Dano por turno à vista:** chips e faixas nas barras (`widgets.Estados`, `Bar.previsto`).
- **Correções:** janela do baú, poder em 100% (fila de toque `_fila`; 99,5% já é pronto), QTE de 3 e 4 toques, dica nunca aponta peça escondida, fase 100 sem comemoração, nenhuma jogada possível nunca trava (`board.garante_jogada`).
- **Economia:** Melhorar tudo, Loja da Vó Ilda (fase 21, só moedas do jogo, comprar = 4x vender, estoque diário), até 3 materiais em destaque por região, presente depois de 2 derrotas seguidas, Forja na 42, mais presa, ferro e palha, baú com moedas e no máximo 2 itens.
- **Dificuldade:** fases 36 a 50 mais suaves (`hp_curve`, `enemy_stats`), porque a Forja abre depois.
- **Painel do desenvolvedor** fica fora dos três presets da loja e de teste (`exclude_filter`).
- Testes: `-- --qa --so013` (só a 0.13), `-- --qa --conta` (materiais que o jogo dá e pede), `-- --autotest --tipico --stage=N --to=N` (progresso típico), `--insiste` (o robô segue depois de 6 derrotas).

## 0.12.1: modo desenvolvedor
- Só no APK do preset **"Android dev (APK)"** (feature `dev`) ou com `--dev` no PC. Nunca nos AAB da loja.
- Opções → **Modo desenvolvedor** (`scripts/dev_panel.gd`): ir para qualquer fase com o progresso de quem jogou até lá (estrelas, obras, melhorias no nível típico, lobo, forja, materiais), só liberar até uma fase, mexer nas melhorias e no nível de Arch, lobo, forja, moedas e itens, segredos, presente do dia, rever tutoriais e reler qualquer conversa da história.
- Na pausa da batalha: **DEV: vencer agora**.

## O que há de novo na 0.12.0
- **Fases 51 a 100** (Ato 2): Planície dos Ventos, Caverna do Eco (15 fases, da luz para o escuro), a volta, o Farol e a Serra Branca (20 fases). 30 bichos novos com fraqueza e resistência a elementos. Roteiro e escolhas: documento "plano_ato2_fases_51_100" do projeto. História em `historia.gd` (m51 a w100).
- **Correções dos testadores:** peça de cores (5 em linha) troca com qualquer peça e apaga a cor; 4 em linha no sentido do Candy Crush (troca na horizontal vira Perfurante vertical e vice-versa); anúncio para voltar à luta uma vez por fase (`_offer_revive`; grátis na versão de teste); a defesa só começa depois que as peças param, com "!" e vibração antes (`_aviso_defesa`); Penas que passam do máximo ficam guardadas (anel interno no botão do arco, até mais uma carga).
- **Combos secretos** (`board._qual_segredo`/`_segredo`, `SECRETS` em `game_data.gd`): 8 combinações raras com animação própria, câmera lenta e conquista escondida (botão Segredos no mapa, a partir da fase 12).
- **Lobo em todas as lutas** (menos a 20): peça nova **Pata** (metade da chance das outras), barra e botão próprios; cheio, ele morde, assusta (+1 turno) e clareia o escuro.
- **Mecânicas:** pedras (quebram com 2 conjuntos ao lado), escuridão (conjunto ao lado ilumina), tinta do polvo, nevasca. Tutoriais curtos na primeira vez.
- **Árvore de elementos** (aba Elementos em Alcor, a partir da 66): fogo, gelo, veneno e raio; 1 ponto a cada 10 níveis (+1 na 99); refazer custa moedas e os pontos voltam em 1 hora.
- **Poderes com motivo na história:** treino de Oren nas fases 3 e 4, Íris na 37 (Flecha de Corda), Flecha Solar com o amuleto (71).
- **Baú surpresa:** sem prévia; ao abrir pode subir de madeira para ferro, ouro ou lendário (`Meta.roll_tier`, garantia aos 9). Artes `chest_f_`, `chest_o_`, `chest_l_` (recoloridas de `chest_`).
- **Presente do dia:** calendário de 7 dias que não zera; o 7º é um baú.
- **Economia:** a Vila ensina até o nível 7 (6 e 7 pedem ferro); tetos por fase em `UPG_CAPS` (5, 6, 7, 10, 12, 15). Nível de Arch até 100 depois da 65.
- **Equipamento visível:** arco e capa da Forja trocam as peças de Arch (`rig.veste`, skins em `art/pers/arch/rig.json`).
- **Fases 50 e 100 em cena:** na 50 as flechas atravessam a Sombra (ela finge); na 100 Bram luta junto, a Sombra carrega o Golpe do Inverno, Bram se sacrifica e Arch desperta (cada conjunto vira um disparo).
- Arte nova no Blender: 23 bonecos (`/home/claude/bl/pers_ato2.py`), cenário da caverna (`fundo_caverna.py`), ícones (`itens_ato2.py`), arcos e capas de Arch (`skins_arch.py`). Regiões 9 a 17 reaproveitam cenários com tom próprio (`bg.gd`, `map.gd`).
- Robô do Ato 2 sem jogar o Ato 1: `-- --autotest --ato2 --stage=51 --to=100 --speed=20`.


## AdMob ligado (25/12/2026)
- Plugin **AdMob da Poing Studios v5.1.0** em `addons/admob` (sem as pastas de C#, documentação e skills). As bibliotecas Android/iOS não vão para o repositório: o plugin as baixa sozinho quando o Godot abre sem tela (`--headless --import`).
- App `ca-app-pub-5191698002167789~2361705222` em `project.godot` (`[admob]`). Blocos em `scripts/ads.gd`: premiado "Vida e itens" e intersticial "Entre fases". Versões de depuração usam os IDs de teste do Google.
- `general/android/enabled=false` no repositório. O GitHub Actions liga só no AAB de **produção** e confere: produção tem o SDK de anúncios, teste não tem.
- `app-ads.txt` publicado em https://anthonybr000.github.io/app-ads.txt.

## 0.11.1: os primeiros 5 minutos
- **Mão que ensina** (`battle.gd`, `_mao_demo`; arte `art/mao.png`): nas fases 1 e 2, uma mão arrasta uma flecha vermelha até a vizinha, em loop, até a primeira jogada. `board.demo_move(0)` escolhe a troca que forma a maior linha vermelha.
- A frase da fase 1 diz como jogar ("Arraste uma peça para a vizinha e junte 3 flechas vermelhas!") e, nas fases 1 e 2, fica na tela até a primeira jogada.
- Dica automática depois de 3,5 s parado até a fase 5 (antes, 7 s sempre).
- Corrigido: nas fases 1 e 2 o medidor do arco enchia e aparecia "Disparo Certeiro pronto!" sem o arco estar na tela. Agora o arco só carrega depois de liberado (fase 3).
- Capturas de um jogador novo do zero: `-- --shots=/pasta --nv=4 --robo` (`shots_nv.gd`; o robô joga devagar e espera a mão).

## O que há de novo na 0.11.0: preparação para o teste fechado
- **Vidas:** vencer não gasta; perder ou desistir gasta 1. Na versão de teste (features `teste` e `testefechado`, ou `--beta` no PC) jogar não gasta vida; os corações valem só para a colheita rápida. Regra em `game_data.gd` (`beta`, `can_play`, `pay_loss`).
- **Progresso protegido:** `_write_safe` grava em `.tmp`, confere e troca; o anterior vira `.bak` depois de 45 s. Se o principal falhar, o jogo abre pela cópia e avisa no mapa. "Apagar progresso" apaga as cópias.
- **Enviar opinião** (`opiniao.gd`): em Opções e na pausa; no teste, convite uma vez depois das fases 5, 10, 20, 30, 40 e 50. Abre o e-mail do jogador já preenchido.
- **Medição** (`tally`): por fase, `fase:vitórias-derrotas-desistências-segundos`. Fica no aparelho e só segue no e-mail de opinião.
- **Vibração** (`vibra.gd`): combos, golpes, estrelas e baú. Liga e desliga em Opções.
- **Dois AAB:** "Play Store teste" (sem anúncios nem permissão de internet) e "Play Store producao". No GitHub Actions, escolha em `versao`. **Nunca promova o de teste para produção.**
- Testes: `-- --qa --ads --vidas` e `-- --qa --beta --vidas`. Capturas: `-- --shots=/pasta --v11 --beta`.
- Texto novo em chinês, japonês ou coreano: refazer as fontes, que só têm os caracteres usados.

## O que há de novo na 0.10.0
- Campanha até a fase 50 em 8 regiões: a carta roubada, Alcor, a ponte, o brejo e o litoral.
- Alcor (`scripts/city.gd`): treinadores do nível 5 ao 10, curandeira do lobo e forja de arcos e capas.
- Nível de Arch até o 50, segundo poder (Flecha de Corda), lobo companheiro com 3 estágios.
- Tochas (36, 38, 39, 44, 49) e cipós (41 a 43). História em `scripts/historia.gd`.
- Detalhes, números e regras de saves antigos: documento "versao_godot_0.10" do projeto.

## 0.9.1: correção do tabuleiro quadriculado
- No Galaxy S24 (GPU Adreno) as peças apareciam com quadrados pretos, amarelos e vermelhos. A causa era `instance uniform` no shader do clarão. O clarão agora é a silhueta da peça, guardada na metade de baixo de `art/peca_atlas.png`, sem shader. **Não usar `instance uniform` neste projeto.**
- Contas de shader com resultado indefinido em GLSL foram trocadas (baú, raios, onda, borda vermelha).
- Para testar perto do celular: rodar com `--rendering-driver opengl3_es`.

## O que há de novo na 0.9: candidata à Play Store
- **Começo só com match-3.** `scripts/unlocks.gd` diz em que fase cada coisa aparece (3 Disparo Certeiro, 4 defesa e baú, 5 Vila, 6 desafios de toque, 7 obras e itens, 8 colheita, 9 consumíveis, 12 missões). Cada novidade ganha um cartão curto.
- **Janela da fase enxuta**: estrelas, quem enfrentar, objetivos e Jogar. O resto fica em Detalhes.
- **Vidas** (`game_data.gd`, `lives.gd`): 5, uma volta a cada 20 min, cada partida gasta 1 mesmo na vitória, 2 anúncios = 1 vida. O fôlego da 0.8 virou vida; a barra de Arch passou a se chamar Saúde.
- **Anúncios** (`ads.gd`): premiados (vida, dobrar itens, +5 jogadas) e intersticial só depois do resultado, da fase 7 em diante, no máximo a cada 3 fases e 3 minutos. No APK de teste são telas simuladas.
- **Seis idiomas** (`loc.gd`, `i18n/*.json`): o texto em português é a chave. Texto novo: escrever em português com `tr()` e acrescentar a tradução nos cinco arquivos.
- **Privacidade** (`legal.gd`): política, termos, créditos, faixa de idade e escolha de anúncios em Opções.
- **Arte em 3D pré-renderizada** (Blender): peças, itens, baú de 16 quadros, Vila, mapa, cenários em camadas e personagens em peças com ossos (`rig.gd`, `art/pers/`).
- **Efeitos novos** (`fx.gd`, `queda.gd`, `cadeia.gd`): partículas com textura num lote só, uma gravidade para todas as peças, especiais como flechas rasgando a linha, capa, orelhas e caudas com inércia.
- Publicação: `docs/PUBLICAR.md`, `docs/guia_publicacao.md`, `docs/ficha_da_loja.md`, imagens em `docs/loja/`.
- Testes: `-- --qa --ads --vidas`, `-- --autotest --stage=1 --to=30 --speed=20`, `-- --shots=/pasta --novo=1 --lang=en`, `-- --shots --filme=bau`.

## O que há de novo na 0.8
- **Baú em tela cheia** (`scripts/reward_show.gd`): cai, treme, estoura e entrega um item por toque, com resumo no fim.
- **Itens e construções ilustrados** em `art/*.svg` (fontes geradas por código). `scripts/art.gd` carrega. Vila com moradores, ovelhas, pássaros, árvores, fogo e animação de obra.
- **Tutoriais em cartões** (`scripts/guide.gd`): cada construção se explica ao ficar pronta (e no botão "?"); guia de itens na primeira visita à Vila depois da fase 6.
- **Itens nivelados** (`game_data.gd`: `stage_loot`, `stage_range`, `sources`): cada bicho solta um só tipo de item; a fase mostra o mínimo e o máximo; as estrelas decidem a quantidade; na Colina os bichos comuns soltam 1 a mais. A lã saiu das fases: enche o Curral e é colhida na Vila.
- **Ficha do item** (`scripts/item_info.gd`): toque num item para ver uso, fases que mais rendem e colher.
- **Colheita rápida**: repete na hora uma fase vencida. Gasta 1 de fôlego (máximo 5, 1 a cada 20 min; `FOLEGO_MAX`, `FOLEGO_SECS`).
- **Desafios de toque** (`scripts/qte.gd`): defesa que bloqueia 20% do golpe, com ritmo próprio por ataque, e mira do Disparo Certeiro (+20% ou +35%). Em Opções: Normal, Fácil ou Desligado.

## O que há de novo na 0.7: modo retrato (celular)
- Tela em pé, 900 de largura; a altura acompanha o aparelho (`scripts/lay.gd` tem as medidas e o recuo da câmera).
- Batalha: luta no alto, tabuleiro na largura toda, vida e Disparo Certeiro embaixo, perto do polegar.
- Mapa: trilha vertical que rola com o dedo. Vila: cena em duas fileiras e listas com rolagem.
- Letras e botões maiores, sem etiquetas de teclado (os atalhos continuam funcionando no PC).
- Botão "voltar" do Android: fecha janelas, pausa a batalha, sai da Vila; no mapa, dois toques saem do jogo. Trocar de app pausa a batalha.
- Corrigido: a música derrubava o jogo no Android ao repetir (`loop_end` em `sfx.gd`).
- `scripts/diag.gd` (autoload Diag) registra falhas no Android só na versão de teste (feature `teste`).
- Exportar: Projeto → Exportar → Android (preset incluído).
- Teste de recuo da câmera: `-- --notch=60`.

Match-3 RPG de arqueiro. O áudio é sintetizado por código.

## Como jogar no seu PC
1. Baixe o Godot 4.6 (versão padrão, não precisa da .NET) em godotengine.org e abra.
2. Clique em **Importar**, escolha o arquivo `project.godot` desta pasta e depois **Importar e editar**.
3. Aperte **F5** (ou o botão ▶ no canto superior direito).

Para gerar um .exe: menu Projeto → Exportar → Adicionar → Windows Desktop (o Godot pede para baixar os modelos de exportação na primeira vez).

## O que há de novo na 0.6
- **História nova** (bíblia em `shared/biblia_mundo.md`): Arch, aprendiz dos Vigias da Pena, Mestre Oren, Tomé e suas ovelhas, e Vó Ilda. Marcos nas fases 1, 4, 10, 16, 20, 26, 30 e no final. A geada fora de época é o mistério que leva ao Ato 2. O Lobo Alfa é expulso, não morto, e o filhote fica com Arch.
- **Diálogos** com retrato animado de cada personagem, "voz" de digitação própria e falas do Narrador em itálico.
- **Bandeira de região** na primeira visita a Pedravale, ao Bosque das Bétulas e à Colina dos Uivos.
- **Personagens e cenários redesenhados**: Arch, alvos, coelho, raposa, corvo, javali, Javali Furioso, lobo jovem e Lobo Alfa (com o gelo no flanco); três cenários em camadas (campo, bosque de bétulas no outono e colina à noite).
- **Efeitos novos**: câmera com tremor e "soco" de zoom, congelamento de impacto, câmera lenta no golpe final, números de dano que se somam, "EXCESSO" quando sobra dano, prelúdio dos combos de especiais e Chuva de Flechas na vitória (como o "Sugar Crush").
- **Habilidades dos inimigos**, avisadas no medalhão de intenção:
  - Raposa (**Esquiva**): depois de atacar, desvia e o próximo turno de flechas causa 40% menos.
  - Corvo (**Ladrão**): cada bicada rouba algumas moedas da fase.
  - Javali (**Investida**): ataque sim, ataque não, avança com dano dobrado.
  - Lobo Jovem (**Uivo**): +15% de ataque a cada ataque (até 3 vezes).
  - Lobo Alfa (**Olho-de-Brasa**): abaixo de 50% de vida, se enfurece e ataca mais rápido e mais forte.
- **Vila de Pedravale** com 4 abas:
  - **Construções**: restaure Estalagem, Oficina, Horta, Curral, Campo de Tiro e Torre dos Vigias com estrelas de fase + materiais. Cada nível dá um bônus permanente e aparece na cena desenhada.
  - **Oficina**: receitas que reaproveitam materiais antigos (Palha → Corda Trançada → Corda Reforçada → Corda de Arqueiro; Couro Curtido; Manta de Lã) e fabricam **consumíveis**.
  - **Melhorias**: as 6 melhorias de Arch (arco, escudo, ervas, vigor, aljava, pontas).
  - **Missões e Baús**: missões curtas em ordem fixa e um **Baú de Estrelas** a cada 6 estrelas (conteúdo sempre conhecido, sem sorteio). A sequência de vitórias dá Flecha Perfurante no começo da fase.
  - Descanso na Estalagem sempre à mão no topo da Vila.
- **Consumíveis** (1 por fase, escolhido no popup da fase): Flecha Perfurante, Chá de Bolota (cura 30%), Capa de Lã (30 de escudo) e Isca de Fumaça (o 1º inimigo ataca 2 turnos mais tarde).
- **Interface nova**: tema de madeira, pergaminho e couro; mapa com placas, nós em 3D e trilha dourada; popup de fase com retratos dos inimigos, objetivos, prêmios, consumíveis e habilidades; HUD de batalha em placas; tela de resultado com critérios das estrelas; dicas de primeira vez; transição em íris; atalhos de teclado mostrados nos botões.

## Controles e atalhos
- Arraste uma peça para o lado (ou toque em duas peças vizinhas) para trocar.
- **Disparo Certeiro**: clique no círculo roxo ou aperte **Espaço** quando estiver PRONTO (não gasta jogada).
- **Esc**: pausa / continua a batalha; fecha janelas; na Vila, volta ao mapa.
- **Enter** (ou Espaço): aciona o botão dourado da tela (Jogar, Próxima fase, Fechar).
- **Mapa**: **V** abre a Vila, **O** abre as Opções.
- **Resultado**: Enter = próxima fase / tentar de novo, Esc = mapa, V = Vila.
- **Diálogos**: Espaço, Enter ou clique avançam (o primeiro toque completa a frase).

## O que cada conjunto faz
| Conjunto | Efeito |
|---|---|
| 3 em linha | efeito básico da peça |
| 4 em linha | cria a **Perfurante** (linha ou coluna, no sentido do Candy Crush) |
| L ou T | cria a **Explosiva** (área em losango) |
| 5 em linha | cria a **peça de cores**: troque com qualquer peça e todas daquela cor somem |
| Especial + especial | Cruz de Flechas, Tempestade de Flechas, Mega Explosão ou um combo secreto |

Cascatas: cada combo sobe a nota musical, aumenta o texto (Bom! → Ótimo! → Incrível! → … → LENDÁRIO!) e vale mais.
Cada peça destruída vira um projétil: Flechas acertam o inimigo, Escudos vão para o escudo de Arch, Ervas para a vida, Penas carregam o Disparo Certeiro e Moedas vão para o contador.

## Regras do dono aplicadas
- 50 fases em 8 regiões. Curva "serrote": por bloco de 10, 7 fáceis, 2 médias e 1 difícil. Só as difíceis (10, 20, 30, 40 e 50, os chefes) têm jogadas máximas.
- Vida persiste entre as fases, cura 15% a cada vitória e só enche no fim do ato.
- Dica após 7 s parado (pode desligar). Gelo para quebrar e Bolotas Douradas para levar ao fundo.
- Farm justo: cada inimigo dá uma quantidade **garantida** de material; materiais antigos continuam úteis nas receitas.
- Derrota: mantém metade das moedas e Arch volta com 70% da vida.

## Configurações
Modo de janela, resolução, VSync, limite de FPS, qualidade dos efeitos (Baixa/Média/Alta/Ultra), volumes, dica, tremor de tela, flashes e **tamanho do texto** (Normal/Grande/Maior). Tudo é salvo automaticamente. "Apagar progresso" pede confirmação.

## Onde ajustar o balanceamento
- `scripts/game_data.gd`: inimigos (`ENEMIES`), fases (`STAGE_TABLE`), melhorias (`UPGRADES`), história (`STORY`) e valores das peças (`arrow_dmg`, `shield_val`, `herb_val`...).
- `scripts/meta.gd`: construções, receitas, missões, baús e sequência de vitórias.
- `scripts/battle_hooks.gd`: números das habilidades dos inimigos e dos consumíveis.

## Modos de teste (opcionais)
Todos usam arquivos de save próprios: não mexem no seu progresso.

Jogador-robô (joga as fases e imprime vitória/derrota e tempo estimado de cada uma):
```
godot --headless --path . -- --autotest --stage=1 --to=30 --speed=8
```

Teste de fluxo das telas (mapa, popup, consumível, pausa, configurações, Vila, história, apagar progresso, saves antigos e corrompidos). Termina com `QA done fails=0`:
```
godot --headless --path . -- --qa
```

Capturas de tela (precisa de janela; em servidor use `xvfb-run`). `--demo=sp|L|sk|win|atk` grava 36 quadros de especiais, Rajada, Disparo Certeiro, golpe final ou ataque inimigo:
```
godot --path . -- --shots=/pasta/das/capturas --stage=8 --seed=5 [--demo=sp]
```

Medição aproximada de desempenho: imprime `PERF fps=... process_ms=...` a cada meio segundo. Com `--demo=sp` abre a fase e dispara 3 vezes a demo de especiais (`--fx=0` Baixa … `--fx=3` Ultra):
```
godot --headless --path . -- --autotest --stage=8 --demo=sp --fx=3 --perf
```
Sem `--demo`, `--perf` só acrescenta as medições a uma partida normal.

Texto grande nas capturas: acrescente `--textscale=1.25` (igual à opção "Maior").
