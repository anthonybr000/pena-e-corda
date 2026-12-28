# Guia de publicação — Pena & Corda na Play Store

> **Isto não é aconselhamento jurídico.** É um roteiro preparado por IA com base nas páginas oficiais lidas em 23/12/2026. Para dúvidas sobre lei, imposto ou contrato, fale com advogado e contador. As fontes e o que não foi confirmado estão em `fontes.md`.

## 1. O caminho inteiro

| Etapa | Quem faz | Tempo mínimo |
|---|---|---|
| 1. Tomar as decisões da seção 2 | Você | — |
| 2. Criar a conta de desenvolvedor e verificar a identidade | Você | depende do Google |
| 3. Colocar a política de privacidade em um site público | Você | — |
| 4. Criar a conta AdMob, o app e os blocos de anúncio | Você | depende do Google |
| 5. Colocar anúncios, consentimento e tela de privacidade no jogo | Desenvolvimento | — |
| 6. Preencher os formulários do Play Console | Você, com a seção 6 | — |
| 7. Teste fechado com 12 pessoas | Você e os testadores | **14 dias seguidos** |
| 8. Pedir acesso à produção | Você | até 7 dias, às vezes mais |
| 9. Publicar | Você | análise do Google |

Entre abrir o teste fechado e publicar, conte com pelo menos três semanas.

## 2. Decida antes de começar

**Nome do pacote.** Hoje é `com.anthonytorres.penaecorda`. Ele aparece no endereço da loja e **não pode ser trocado depois do primeiro envio**. Se você quer lançar como publisher e não mostrar seu nome ali, troque agora (exemplo: `com.nomedapublisher.penaecorda`).

**Conta pessoal ou de organização.**

| | Pessoal | Organização |
|---|---|---|
| Precisa de | Documento oficial | Empresa e número D-U-N-S |
| Teste com 12 pessoas por 14 dias | Obrigatório | A regra lida vale só para contas pessoais |
| O que a loja mostra | **Seu nome legal**, país e e-mail; endereço completo se monetizar no Google Play | Dados da empresa |

A página do Google não esclarece se renda só de anúncios conta como "monetizar". Trate como possível que seu endereço apareça. O Google indica a conta de organização para atividade comercial ou profissional. Se a publisher é para valer e você tem ou pretende abrir empresa, avalie começar por ela.

**Idade e anúncios personalizados.** A lei brasileira proíbe usar perfil para anunciar a menores de 18 anos. A recomendação é uma tela simples antes do primeiro anúncio, com duas perguntas:

1. "Qual é a sua faixa etária?" — *menos de 18* ou *18 ou mais*. Sem sugerir a resposta certa e sem pedir data de nascimento.
2. Só para quem tem 18 ou mais, fora da Europa: "Permitir anúncios personalizados?" — *sim* ou *não*, com o mesmo destaque.

Sem resposta, o jogo usa sempre anúncio não personalizado. A política de privacidade já foi escrita assim. O caminho mais simples é não perguntar nada e nunca personalizar, o que provavelmente rende menos.

**Países.** Sugestão para o lançamento: todos os disponíveis, **menos o Vietnã**, que exige licença para jogos on-line. Na União Europeia, o Google pode pedir que você declare se é "trader", o que torna o telefone público. Não confirmei se renda só de anúncios entra nisso. Se preferir não se expor agora, deixe a Europa para depois.

## 3. Conta de desenvolvedor

1. Crie uma conta Google só para a publisher e ative a verificação em duas etapas.
2. Entre em [play.google.com/console](https://play.google.com/console) e escolha o tipo de conta.
3. Pague a taxa única. Eu conhecia o valor de US$ 25; confira na tela.
4. Envie o documento, confirme e-mail e telefone.
5. Instale o app do Play Console em um celular Android de verdade. O Google exige essa prova.
6. Não compre conta pronta de terceiros. Ela pertence à identidade verificada de outra pessoa.

## 4. Site: política de privacidade e app-ads.txt

Você precisa de um site público, gratuito serve.

1. `politica_privacidade.html` e `termos_de_uso.html` já estão com o nome (Anthony Gabriel dos Santos Torres) e o e-mail (anthonybr000@gmail.com). O nome deve ser **o mesmo** que aparece na loja.
2. Publique os arquivos. No GitHub Pages, use um repositório chamado `SEUUSUARIO.github.io`, para que tudo fique na raiz do site.
3. Abra os links em uma janela anônima. A página não pode pedir login, ser PDF nem bloquear países.
4. Depois de criar o AdMob, crie o arquivo `app-ads.txt` na **raiz** do mesmo site, com a linha que o AdMob fornece, parecida com `google.com, pub-0000000000000000, DIRECT`. O final da linha oficial pode trazer mais um código; copie tudo.
5. No Play Console, em *Configurações da loja > Detalhes de contato*, informe esse site. O AdMob leva 24 horas ou mais para ler o arquivo.

Para abrir a página já no idioma do jogador, o jogo pode usar `politica_privacidade.html#pt` (ou `#en`, `#es`, `#zh`, `#ja`, `#ko`).

## 5. AdMob

1. Crie a conta em [admob.google.com](https://admob.google.com) com a conta Google da publisher.
2. *Apps > Adicionar app* > Android > o app ainda não está em uma loja > nome "Pena & Corda". Anote o **ID do app** (tem um `~`).
3. Crie quatro blocos e anote os IDs (têm uma `/`):

| Bloco | Formato | Uso |
|---|---|---|
| `vida_2_anuncios` | Premiado | 2 anúncios = 1 vida |
| `dobrar_itens` | Premiado | 1 anúncio = dobro dos itens da vitória |
| `mais_5_jogadas` | Premiado | 1 anúncio = +5 jogadas |
| `entre_fases` | Intersticial | Depois do resultado |

4. Em *Privacidade e mensagens*, crie a mensagem de **regulamentações europeias** (EEE, Reino Unido e Suíça) e a de **estados dos EUA**. Informe o link da política e ative os idiomas do jogo.
5. Limite a classificação máxima dos anúncios a **PG** (ou G). Os anúncios também precisam combinar com a classificação do jogo.
6. Em *Controles de bloqueio*, bloqueie apostas, encontros, álcool e conteúdo sexual.
7. **Nunca toque nos seus próprios anúncios reais.** Nos testes, use os IDs de teste do Google e cadastre seu celular como aparelho de teste.

IDs de teste (Android): premiado `ca-app-pub-3940256099942544/5224354917`, intersticial `ca-app-pub-3940256099942544/1033173712`.

8. Depois da publicação, volte ao AdMob e vincule o app à página da loja.

**"2 anúncios = 1 vida" é permitido?** Sim, pelo que a política diz. O exemplo do próprio Google é assistir a 3 anúncios para receber 100 moedas. As condições: dizer antes quantos são e qual é o prêmio, deixar recusar, entregar o prometido e o prêmio não valer dinheiro.

| Pode | Não pode |
|---|---|
| "Assistir a 2 anúncios e ganhar 1 vida (0/2)" | "Assista para nos ajudar" |
| Botão de recusar bem visível | Esconder ou dificultar o "não, obrigado" |
| Guardar o 1/2 se o jogador parar no meio | Fazer perder o primeiro anúncio sem avisar |
| Intersticial depois do resultado, antes do mapa | Intersticial ao abrir, ao sair, no botão voltar ou no meio da jogada |
| Fase começa só com outro toque, depois do anúncio | Intersticial entre "Jogar" e o tabuleiro |

## 6. Formulários do Play Console: o que marcar

> **Para o teste fechado com a 0.11 (sem anúncios), três respostas mudam:**
>
> - **Anúncios:** *Não, meu app não contém anúncios.*
> - **ID de publicidade:** *Não.* O arquivo de teste nem pede essa permissão.
> - **Segurança dos Dados:** *O app não coleta nem compartilha dados.* O progresso fica no aparelho. No botão "Enviar opinião", é a própria pessoa que envia pelo e-mail dela; releia a definição do Google na tela antes de confirmar.
>
> Quando a versão com AdMob for enviada, refaça os três com as respostas abaixo. Isso vale também para a **teste-anuncios** (0.14.1): ela leva o SDK do Google, mesmo mostrando só anúncios de demonstração.

Ficam em *Conteúdo do app*. Os nomes podem mudar um pouco.

### Política de privacidade
Cole o link público da página.

### Anúncios
**Sim, meu app contém anúncios.**

### Acesso ao app
**Todas as funcionalidades estão disponíveis sem restrições.** Não há login.

### ID de publicidade
- O app usa ID de publicidade? **Sim.**
- Finalidades: **Publicidade ou marketing**, **Análise** e **Prevenção de fraudes, segurança e conformidade**.

### Público-alvo e conteúdo
- Faixas: **13–15, 16–17 e 18 ou mais.** Não marque nenhuma abaixo de 13.
- Se perguntar se a página da loja pode atrair crianças sem querer: responda pelo visual final. Com a arte de hoje, de desenho colorido, a resposta honesta é **sim, pode**.
- Se perguntar sobre anúncios para crianças: o jogo não é dirigido a elas.

**Por que 13+?** Abaixo de 13 entra a Política para Famílias: só SDKs de anúncio certificados e regras mais duras. **O risco:** match-3 com bichos em estilo cartoon pode parecer infantil, e o Google pode recusar ou pedir mudança. Para reduzir, a ficha e as imagens não devem usar visual de jogo de criança.

### Classificação do conteúdo (IARC)
Categoria: **Jogo**. A redação das perguntas pode variar; responda pela ideia:

| Tema | Resposta |
|---|---|
| Violência | **Sim**, leve, de fantasia, em estilo de desenho |
| Contra quem | **Animais, criaturas de fantasia** (goblins, sapo gigante, a Sombra) **e pessoas** (ladrões, guardas, arqueiros, pirata), em estilo de desenho |
| Armas | **Sim**, arco e flecha |
| Sangue, ferimento detalhado ou morte explícita | **Não**; não há sangue. A história conta que uma personagem morreu, sem mostrar |
| Os inimigos também atacam o jogador | **Sim**, sem sangue |
| Medo ou terror | **O nível mais leve**: a fase 50 tem uma figura sombria que derruba o herói |
| Sexo, nudez, palavrão, drogas, álcool, tabaco | **Não** |
| Aposta real ou simulada | **Não** |
| Compras digitais | **Não**, nesta versão |
| Itens aleatórios pagos (loot box) | **Não**; os baús têm conteúdo fixo e mostrado antes |
| Usuários conversam ou trocam conteúdo | **Não** |
| Compartilha a localização com outros usuários | **Não** |

Não dá para garantir a nota. Refaça o questionário se incluir compras, sorteio, sangue ou chat.

### Segurança dos Dados

**Perguntas gerais**

| Pergunta | Resposta |
|---|---|
| O app coleta ou compartilha dados? | **Sim** (pelo SDK do AdMob) |
| Os dados são criptografados em trânsito? | **Sim** |
| Criação de conta | **O app não permite criar conta** |
| Há como pedir a exclusão dos dados? | **Não.** Os dados coletados ficam com o Google, e você não consegue apagá-los |

**Tipos de dados.** Marque só estes cinco:

| Categoria | Tipo | Coletado | Compartilhado |
|---|---|---|---|
| Localização | **Localização aproximada** (pelo IP) | Sim | Sim |
| Atividade no app | **Interações com o app** | Sim | Sim |
| Informações e desempenho do app | **Registros de falhas** | Sim | Sim |
| Informações e desempenho do app | **Diagnóstico** | Sim | Sim |
| IDs do dispositivo ou outros | **IDs do dispositivo ou outros** | Sim | Sim |

Para cada um:
- Processamento temporário (efêmero)? **Não.**
- Obrigatório ou opcional? **Obrigatório** (o usuário não desliga tudo dentro do jogo).
- Finalidades, tanto de coleta quanto de compartilhamento: **Análise**, **Publicidade ou marketing** e **Prevenção de fraudes, segurança e conformidade**.

Não marque localização precisa, nome, e-mail, fotos nem arquivos. O progresso salvo no aparelho não entra. Releia a [página de divulgação do SDK](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure) quando a versão final estiver pronta.

### Outras declarações
Notícias, governo, saúde e recursos financeiros: **Não** para todas.

### Loja
Categoria **Jogo**, subcategoria **Quebra-cabeça** ou **Casual**. Os textos estão em `ficha_da_loja.md`.

## 7. Teste fechado

1. Comece pelo **teste interno**, para instalar pela loja no seu celular e nos de amigos. Ele não exige o formulário de Segurança dos Dados.
2. Crie a faixa de **teste fechado**, com lista de e-mails do Gmail.
3. Envie o arquivo gerado com a opção **teste** no GitHub (vidas livres, sem anúncios, com convite para opinar). Chame de **15 a 20 pessoas**. São necessárias **12 inscritas por 14 dias seguidos**. Quem sai e volta recomeça a contagem.
4. Peça que joguem de verdade, em dias diferentes. O Google pergunta sobre o uso.
5. Anote os comentários e o que você mudou por causa deles.
6. **Não promova o arquivo de teste para produção**: ele tem vidas livres. Para o lançamento, gere outro com a opção **producao** e um código de versão maior.
7. Depois dos 14 dias, no painel, toque em *Solicitar acesso à produção* e responda sobre o teste, o público do jogo e por que ele está pronto.

Não use grupos que vendem ou trocam testadores: o Google avalia se eles usaram o app de verdade.

## 8. O que o jogo precisa ter

**Arquivo**
- [ ] Alvo **API 36**, em formato **AAB** (no Godot: *Use Gradle Build* e exportação AAB).
- [ ] Assinatura com a sua chave de envio, guardada em dois lugares seguros. Sem a chave, há dor de cabeça para atualizar.
- [ ] Bibliotecas de 64 bits com 16 KB. O Godot 4.6.3 já cumpre; confira de novo depois de incluir o plugin de anúncios.
- [ ] No manifesto final, a permissão `com.google.android.gms.permission.AD_ID`. Os plugins declaram outro nome; a certa costuma vir do SDK do Google.
- [ ] **Nenhuma** permissão de localização. O SDK novo a usaria.
- [ ] Backup automático desligado (`user_data_backup/allow` = falso), para que "desinstalar apaga tudo" seja verdade.
- [x] `scripts/diag.gd` só funciona no APK de teste (feature `teste`); nos arquivos da Play Store ele se desliga sozinho.

**Privacidade**
- [ ] Tela **Opções > Privacidade**, sempre visível: link para a política completa e para os termos, faixa etária, escolha de anúncios e botão do formulário do Google quando ele for exigido. O resumo dentro do jogo não substitui o link.
- [ ] UMP atualizado a cada abertura; nenhum anúncio antes de `canRequestAds()` ser verdadeiro.
- [ ] Padrão sem personalização. Só personaliza com 18+ declarado **e** consentimento.
- [ ] Menor de 18 ou idade desconhecida: tratamento TEEN. Se o plugin não o oferecer, use a marcação antiga TFUA, que é mais restritiva.
- [ ] **Créditos e licenças**, com a licença do Godot e das fontes e bibliotecas usadas. Os termos prometem essa tela.

**Anúncios**
- [ ] As regras da tabela da seção 5.
- [ ] Intersticial pré-carregado. Se não estiver pronto, segue o jogo sem ele.
- [ ] Nunca dois anúncios de tela cheia em seguida, nem intersticial logo após um premiado. Sugestão: só depois da fase 6, no máximo um a cada 3 fases e com 3 minutos de intervalo.
- [ ] Prêmio entregue só no aviso de conclusão do SDK, e sempre entregue.
- [ ] Sem internet, os botões de anúncio somem ou avisam, e as vidas continuam voltando com o tempo.

**Baús e prêmios**
- [ ] Conteúdo fixo e mostrado antes, como é hoje. Se um anúncio liberar item sorteado, as chances precisam aparecer antes. Item aleatório **pago** é proibido no Brasil em jogos que menores provavelmente acessam.

**Nomes que os textos legais usam.** A tradução do jogo precisa bater:

| pt | en | es | zh | ja | ko |
|---|---|---|---|---|---|
| Opções | Options | Opciones | 选项 | オプション | 옵션 |
| Privacidade | Privacy | Privacidad | 隐私 | プライバシー | 개인정보 |
| Apagar progresso | Erase progress | Borrar progreso | 清除进度 | 進行状況を削除 | 진행 상황 삭제 |
| Vida | Life | Vida | 体力 | ライフ | 하트 |

## 9. Regras por país

- **Brasil:** o ECA Digital vale para jogos que menores provavelmente acessam, e este é um deles. O jogo precisa cumprir três pontos: não perfilar menores, não ter caixa paga aleatória e proteger a privacidade por padrão. A lei também fala em receber da loja o sinal de idade; o Google oferece a Play Age Signals API e não obriga o uso. A ANPD começa a fiscalizar temas prioritários em janeiro de 2027. Vale uma conversa curta com um advogado.
- **Coreia:** a classificação sai pelo IARC, sem processo separado, desde que o jogo não seja para maiores de 19 nem simule apostas.
- **Japão:** sem compras, não encontrei exigência extra na página do Google.
- **China continental:** até onde sei, o Google Play não opera lá. O chinês simplificado serve a Singapura, Malásia e quem vive fora. Taiwan e Hong Kong usam o tradicional.
- **Impostos:** a renda do AdMob é tributável. Fale com um contador antes do primeiro pagamento.

## 10. Checklist final

- [ ] Nome do pacote decidido
- [ ] Conta verificada
- [x] Nome e e-mail nos textos legais
- [x] Links públicos colocados em `scripts/legal.gd` (`URL_PRIVACY` e `URL_TERMS`)
- [ ] Política no ar e testada em janela anônima
- [ ] `app-ads.txt` na raiz do site
- [ ] IDs de anúncio reais só na versão da loja; IDs de teste no desenvolvimento
- [ ] Mensagens de consentimento publicadas no AdMob
- [ ] Todos os itens da seção 8
- [ ] Formulários da seção 6 enviados
- [ ] Ficha, ícone e capturas nos seis idiomas
- [ ] 12 testadores por 14 dias seguidos
- [ ] Acesso à produção aprovado
- [ ] App vinculado no AdMob depois de publicado

## Links oficiais

- [Play Console](https://play.google.com/console) · [AdMob](https://admob.google.com)
- [Teste fechado](https://support.google.com/googleplay/android-developer/answer/14151465?hl=pt-BR) · [Segurança dos Dados](https://support.google.com/googleplay/android-developer/answer/10787469?hl=pt-BR) · [Público-alvo](https://support.google.com/googleplay/android-developer/answer/9867159?hl=pt-BR) · [Classificação](https://support.google.com/googleplay/android-developer/answer/9859655?hl=pt-BR)
- [Anúncios premiados](https://support.google.com/admob/answer/7313578?hl=pt-BR) · [Intersticiais](https://support.google.com/admob/answer/6201362?hl=pt-BR) · [app-ads.txt](https://support.google.com/admob/answer/9363762?hl=pt-BR)
- [Requisitos por país](https://support.google.com/googleplay/android-developer/answer/6223646?hl=pt-BR) · [Lei 15.211/2025](https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/L15211.htm)
