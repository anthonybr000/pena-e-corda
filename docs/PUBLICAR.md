# Da 0.9 ao arquivo da Play Store (AAB)

O jogo já está pronto para receber os anúncios reais. Falta montar o arquivo **AAB com alvo API 36 e o AdMob dentro**, o que exige baixar bibliotecas do Google. O ambiente em que a 0.9 foi feita não alcança esses servidores, por isso o APK entregue é o de **teste**, com anúncios simulados.

## O que você decide antes
1. **Nome do pacote** (`com.anthonytorres.penaecorda`): fica no endereço da loja e não muda depois do primeiro envio. Troque nos três presets de `export_presets.cfg` se quiser a marca da publisher.
2. **E-mail, nome e site** dos textos legais: `docs/politica_privacidade.html`, `docs/termos_de_uso.html` e as constantes `EMAIL`, `URL_PRIVACY`, `URL_TERMS` de `scripts/legal.gd`.
3. **IDs do AdMob**: já configurados (app em `project.godot`, blocos em `scripts/ads.gd`). O AAB de produção do GitHub Actions sai com o AdMob; o de teste, sem.

## Num computador com internet livre
1. Instale o Godot 4.6.3, o JDK 17 e o Android SDK (o Android Studio instala o SDK, com a plataforma 36).
2. Godot > Editor > Configurações > Exportar > Android: aponte o SDK e o JDK.
3. Projeto > Instalar modelo de compilação do Android.
4. AssetLib: instale **AdMob, da Poing Studios** (licença MIT), baixe a biblioteca Android pelo menu do plugin e informe o **ID do app** do AdMob (o que tem `~`).
5. Projeto > Exportar > **Play Store teste (AAB)** ou **Play Store producao (AAB)**: aponte a sua chave de envio (guarde a chave e a senha em dois lugares) e exporte.
6. Confira no arquivo: alvo 36, permissão `com.google.android.gms.permission.AD_ID`, nenhuma permissão de localização.
7. Teste no celular pela faixa de **teste interno** antes do teste fechado.

Há dois arquivos AAB: **teste** (feature `testefechado`: vidas livres, sem anúncios, convite para opinar) e **producao** (versão final). No GitHub: Actions > Gerar AAB da Play Store > Run workflow > escolha a versão. Cada envio à Play Store precisa de um `version/code` maior que o anterior.

Os dois saem sem a feature `teste`: `scripts/diag.gd` fica desligado e os anúncios simulados somem. Sem o plugin, os botões de anúncio também somem e o jogo segue normal.

## Sem computador
O GitHub Actions compila na nuvem, de graça para repositório público e com cota mensal no privado. É preciso uma conta no GitHub com o projeto dentro. A chave de assinatura fica nos segredos do repositório, nunca no código.

O passo a passo do Play Console, dos formulários e do teste com 12 pessoas está em `guia_publicacao.md`. Textos da loja em seis idiomas: `ficha_da_loja.md`.
