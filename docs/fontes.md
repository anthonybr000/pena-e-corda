# Fontes — regras conferidas para Pena & Corda

Conferência feita em **23/12/2026**. As páginas foram lidas por uma ferramenta que devolve um resumo e, às vezes, uma cópia guardada de dias antes. A coluna "Cópia de" traz a data dessa cópia. Antes de enviar o jogo, abra os links marcados com ⚠ e confira de novo.

## Confirmado em página oficial

| Fato | Fonte | Cópia de |
|---|---|---|
| Desde 31/08/2026, apps novos e atualizações precisam ter como alvo o Android 16 (API 36). A prorrogação ia só até 01/11/2026. | [Requisitos de nível da API de destino](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) | 22/12/2026 |
| ⚠ Apps com código nativo que miram a API 35 ou mais precisam aceitar páginas de memória de 16 KB em aparelhos de 64 bits. Atualizações sem isso ficam bloqueadas a partir de 01/02/2027. | [Tamanhos de página de 16 KB](https://developer.android.com/guide/practices/page-sizes) | 23/12/2026 |
| Conta pessoal criada depois de 13/11/2023: teste fechado com pelo menos 12 testadores inscritos por 14 dias seguidos, e depois o pedido de acesso à produção. A análise costuma levar até 7 dias. | [Requisitos de teste para contas pessoais novas](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) | 21/12/2026 |
| Conta pessoal: documento oficial, e-mails e telefone verificados e prova de acesso a um aparelho Android real pelo app do Play Console. | [Verificar a identidade do desenvolvedor](https://support.google.com/googleplay/android-developer/answer/10841920?hl=en) | 20/12/2026 |
| A loja mostra nome legal, país e e-mail do desenvolvedor pessoal. Mostra o endereço completo se ele monetizar no Google Play. O telefone aparece para quem é "trader" em regiões como EEE e Reino Unido. | [Informações para criar a conta](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en) | 21/12/2026 |
| Conta de organização exige número D-U-N-S e é a indicada para atividade comercial ou profissional. A pessoal é indicada para estudante, hobby e amador, e também pode monetizar. | [Escolher o tipo de conta](https://support.google.com/googleplay/android-developer/answer/13634885?hl=en) | 20/12/2026 |
| A verificação de desenvolvedor do Android começou em 30/09/2026 no Brasil, Indonésia, Singapura e Tailândia, para instalações por lojas participantes em aparelhos certificados. O alcance mundial está previsto para 2027. O Play registra sozinho 99% dos apps. Há conta de distribuição limitada, sem taxa, para até 50 aparelhos. | [Android developer verification](https://developer.android.com/developer-verification) | 22/12/2026 |
| O formulário Segurança dos Dados é obrigatório em teste fechado, aberto e produção (só o teste interno é isento) e inclui o que os SDKs coletam. Perfil de anúncios de terceiros conta como compartilhamento. | [Seção Segurança dos dados](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) | 23/12/2026 |
| O SDK clássico do Google coleta e compartilha IP, interações, diagnóstico e identificadores, para publicidade, análise e prevenção de fraude, com TLS. | [Divulgação de dados, SDK clássico](https://developers.google.com/admob/android/privacy/play-data-disclosure) | 23/12/2026 |
| ⚠ O SDK novo (Next-Gen) coleta o mesmo e também a localização aproximada do Android, se o usuário tiver dado a permissão. A página diz cobrir a "versão 25.6.0", numeração que não bate com a 1.7.0 usada pelo plugin do Godot. | [Divulgação de dados, Next-Gen](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure) | 23/12/2026 |
| Apps com alvo Android 13 ou mais usam a permissão `com.google.android.gms.permission.AD_ID`. O SDK do Google já costuma incluí-la. ID excluído chega como zeros. | [ID de publicidade](https://support.google.com/googleplay/android-developer/answer/6048248?hl=en) | 08/12/2026 |
| Faixas etárias do formulário: até 5, 6–8, 9–12, 13–15, 16–17, 18+. Marcar qualquer faixa abaixo de 13 traz a Política para Famílias. Página com cara infantil pode levar à recusa de um app 13+. | [Público-alvo e conteúdo](https://support.google.com/googleplay/android-developer/answer/9867159?hl=en) | 20/12/2026 |
| Classificação IARC obrigatória. No Brasil sai pelo ClassInd e, na Coreia, pelo GRAC (jogos). Deve ser refeita se o conteúdo mudar. Resposta falsa pode remover o app. | [Classificação do conteúdo](https://support.google.com/googleplay/android-developer/answer/9859655?hl=en) | 20/12/2026 |
| Política de privacidade obrigatória no Play Console e dentro do app (link ou texto), em URL ativa, pública, sem bloqueio geográfico, não editável e que não seja PDF. A exclusão de conta só vale para apps com conta. | [Política de dados do usuário](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en) | 20/12/2026 |
| Anúncio premiado: prêmio e ação informados antes, escolha do usuário, possibilidade de pular, prêmio não monetário e intransferível. O exemplo oficial é "assista a 3 anúncios agora para receber 100 moedas". É proibido apelar ("assista para nos apoiar"). | [Políticas de anúncios premiados](https://support.google.com/admob/answer/7313578?hl=en) | 18/12/2026 |
| Intersticial proibido ao abrir ou sair, durante a jogada, logo após outro intersticial e mais de um a cada duas ações. Recomendado entre fases e já pré-carregado. | [Implementações não permitidas](https://support.google.com/admob/answer/6201362?hl=en) | 17/12/2026 |
| O Google Play proíbe tela cheia inesperada no começo de uma fase e exige que ela possa ser fechada em até 15 segundos. Premiados por escolha do usuário são exceção. | [Política de anúncios do Play](https://support.google.com/googleplay/android-developer/answer/9857753?hl=en) | 23/12/2026 |
| O app-ads.txt fica na raiz do site do desenvolvedor informado na loja. A leitura leva até 24 horas ou mais. | [Configurar app-ads.txt](https://support.google.com/admob/answer/9363762?hl=en) | 19/12/2026 |
| EEE, Reino Unido e Suíça: anúncio personalizado só com plataforma de consentimento certificada. As mensagens europeias do AdMob são certificadas. | [Requisito de CMP](https://support.google.com/admob/answer/13554116?hl=en) | 19/12/2026 |
| UMP: atualizar o consentimento a cada abertura, respeitar `canRequestAds()` e mostrar o botão de opções de privacidade quando exigido. | [Configurar o UMP](https://developers.google.com/admob/android/next-gen/privacy) | 23/12/2026 |
| O tratamento TEEN desliga personalização e remarketing. O CHILD também bloqueia o ID de publicidade e fornecedores externos. As marcações antigas (TFUA e TFCD) estão obsoletas e equivalem a CHILD. | [Tratamento por idade](https://support.google.com/admob/answer/6219315?hl=en) e [Segmentação, Next-Gen](https://developers.google.com/admob/android/next-gen/targeting) | 12/12 e 22/12/2026 |
| ECA Digital: vale para produtos de "acesso provável" por menores (art. 1º), proíbe caixas de recompensa pagas e aleatórias (arts. 2º e 20) e proíbe perfilar crianças **e adolescentes** para publicidade (art. 22). Multa de até R$ 50 milhões por infração (art. 35). Em vigor desde 17/03/2026. | [Lei 15.211/2025](https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/L15211.htm) | 23/12/2026 |
| A ANPD fiscaliza a lei, regulamentada pelo Decreto 12.880/2026. A fase de fiscalização por temas prioritários começa em janeiro de 2027. | [ANPD, ECA Digital](https://www.gov.br/anpd/pt-br/assuntos/eca-digital/eca-digital-english) | 23/12/2026 |
| Brasil: apps para menores ou de acesso provável por eles devem receber da loja o sinal de faixa etária. A Play Age Signals API "pode ser usada" para isso, e o Google não a torna obrigatória. | [Requisitos por país](https://support.google.com/googleplay/android-developer/answer/6223646?hl=en) e [Leis de verificação de idade](https://support.google.com/googleplay/android-developer/answer/16569691?hl=en) | 20/12/2026 |
| Coreia: certificado direto do GRAC só para jogos impróprios a menores de 19 ou com simulação de aposta. Divulgação de probabilidades só para itens aleatórios pagos. | [Requisitos por país](https://support.google.com/googleplay/android-developer/answer/6223646?hl=en) | 20/12/2026 |
| Japão: a divulgação da lei de transações comerciais é para apps pagos ou com compras. Menores exigem medidas adequadas. | mesma página | 20/12/2026 |
| Vietnã: jogos eletrônicos on-line exigem documentação de licença. | mesma página | 20/12/2026 |

## Conferido nos arquivos, sem internet

| Fato | Como |
|---|---|
| O modelo Android do Godot 4.6.3 e o APK 0.8.0 já têm as bibliotecas de 64 bits alinhadas a 16 KB (0x4000). | Leitura do cabeçalho dos arquivos `.so` |
| O plugin AdMob da Poing Studios usa o SDK Next-Gen 1.7.0 e só oferece as marcações antigas de idade. | Código em `/home/claude/ref/godot-admob-plugin` |
| O outro plugin (godot-admob 7.1) usa o SDK clássico 24.9.0 e permite desligar a personalização. | Código em `/home/claude/ref/godot-admob` |
| Os dois plugins declaram `android.permission.AD_ID`, nome diferente do oficial. | `AndroidManifest.xml` de cada um |

## NÃO confirmado hoje

| Ponto | Situação |
|---|---|
| Obrigatoriedade do AAB para apps novos | Regra que eu já conhecia (desde agosto de 2021). Não abri a página oficial hoje. |
| China continental fora do Google Play; Taiwan, Hong Kong, Macau, Singapura e Malásia dentro | A lista oficial ([locais aceitos](https://play.google.com/supported-locations)) veio vazia. Veja a lista de países no Play Console. |
| Valor da taxa de inscrição | A página fala em taxa única, sem valor. Eu conhecia US$ 25. |
| Renda só de anúncios conta como "monetizar" e mostra seu endereço na loja? | A página não responde. Trate como possível. |
| Renda de anúncios faz de você um "trader" na União Europeia? | Não encontrei resposta. |
| Perguntas exatas do questionário IARC e nota final | A página não lista. As respostas do guia são por tema. |
| Perguntas da declaração do ID de publicidade no Play Console | A página lida não as mostra. |
| Regras de metadados da loja (superlativos, "grátis") | De conhecimento anterior. |
| Artigos da LGPD, do GDPR e do CDC citados nos textos | De conhecimento anterior. |
| Critérios da ANPD para "acesso provável" e para desenvolvedor pequeno | A orientação final estava prevista para dezembro de 2026. Não a li. |
| Efeito de cada marcação de idade na receita | Não há número confirmado. |
