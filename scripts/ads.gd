extends Node
## Anúncios (autoload "Ads"). O resto do jogo só usa rewarded(), interstitial() e ready().
##
## Três modos:
##   admob  — o plugin do AdMob está no aplicativo (versão da loja);
##   teste  — versão de teste ("teste" nas features da exportação) ou PC: tela simulada, sem rede;
##   nenhum — sem plugin e sem teste: os botões de anúncio somem, o jogo segue normal.
##
## Regras (políticas do Google Play e do AdMob):
##   versões de teste com AdMob (features "anunciosteste", "testefechado" e "dev") só usam blocos de demonstração;
##   premiado só com um toque do jogador, dizendo antes quantos são e qual é o prêmio;
##   intersticial só entre o resultado e o mapa, nunca ao abrir, ao começar uma fase ou ao sair;
##   nunca dois de tela cheia em seguida; prêmio só no aviso de conclusão do SDK;
##   nada de anúncio antes do consentimento; personalizado só para 18+ com consentimento.

const UiKit = preload("res://scripts/ui_kit.gd")

## Blocos do AdMob de Anthony (app ca-app-pub-5191698002167789~2361705222, em project.godot > admob).
## Um por tipo de vídeo, para medir cada um. Enquanto os blocos novos não existem, todos usam "Vida e itens":
## ao criar um bloco no AdMob, basta trocar a linha dele aqui.
const UNIT_REAL := {
	"vida": "ca-app-pub-5191698002167789/2902283789",
	"dobrar": "ca-app-pub-5191698002167789/2902283789",
	"jogadas": "ca-app-pub-5191698002167789/2902283789",
	"reviver": "ca-app-pub-5191698002167789/2902283789",
	"interstitial": "ca-app-pub-5191698002167789/5618423957",   # "Entre fases"
}
## IDs públicos de demonstração do Google: não tocam na conta do AdMob.
const TESTE_PREMIADO := "ca-app-pub-3940256099942544/5224354917"
const UNIT_TESTE := {
	"vida": TESTE_PREMIADO, "dobrar": TESTE_PREMIADO, "jogadas": TESTE_PREMIADO, "reviver": TESTE_PREMIADO,
	"interstitial": "ca-app-pub-3940256099942544/1033173712",
}
## Qualquer versão que não seja a de produção usa os IDs de teste.
var demo: bool = OS.is_debug_build() or OS.has_feature("anunciosteste") or OS.has_feature("testefechado") or OS.has_feature("dev")
var UNIT: Dictionary = UNIT_TESTE if demo else UNIT_REAL
const VALIDADE := 55 * 60 * 1000   # o Google descarta anúncio carregado há mais de 1 hora
const INTER_FROM_STAGE := 7     # nenhum intersticial antes desta fase
const INTER_EVERY := 3          # no máximo um a cada 3 fases jogadas
const INTER_GAP := 180          # e pelo menos 3 minutos entre anúncios de tela cheia
const LOAD_TIMEOUT := 12.0

signal _finished(ok: bool)

var mode := "nenhum"
var consent_ok := false
var privacy_form := false       # o Google exige o botão "opções de anúncios" nesta região
var _battles := 0
var _last_ad := -100000
var _busy := false
var _pronto := {}               # id do bloco -> {ad, t}: anúncio carregado e quando
var _carregando := {}           # id do bloco -> true
var ultimo_erro := ""           # mostrado no painel do desenvolvedor
var consent_txt := "aguardando o Google"   # idem
var _retentativas := 0
const MAX_RETENTATIVAS := 5
var _earned := false
var _keep := []                 # referências vivas dos carregadores do plugin


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton("PoingGodotAdMob"):
		mode = "admob"
	elif OS.has_feature("teste") or not OS.has_feature("mobile"):
		mode = "teste"
	if GameData.autotest or GameData.args.has("qa"):
		mode = "nenhum" if not GameData.args.has("ads") else "teste"
	if mode == "admob":
		_consent.call_deferred()


func ready() -> bool:
	return mode == "teste" or (mode == "admob" and consent_ok)


# ---------------- idade e consentimento ----------------

## Faixa informada pelo jogador: "" (não informou), "13", "17" ou "18".
func adult() -> bool:
	return str(GameData.settings.age) == "18"


## Anúncio personalizado: só maiores de 18, com a opção ligada (além do consentimento do Google).
func personalized() -> bool:
	return adult() and bool(GameData.settings.ads_personal)


func _cls(path: String):
	var p := "res://addons/admob/gdscript/src/" + path + ".gd"
	return load(p) if ResourceLoader.exists(p) else null


func _consent() -> void:
	var ump = _cls("ump/api/UserMessagingPlatform")
	var par = _cls("ump/core/ConsentRequestParameters")
	if ump == null or par == null:
		consent_txt = "a biblioteca de consentimento não foi encontrada"
		return
	consent_txt = "aguardando o Google"
	var info = ump.consent_information
	var rp = par.new()
	rp.tag_for_under_age_of_consent = not adult()
	info.update(rp, func(): _consent_form(ump, info), func(e): _start(info, e))


func _consent_form(ump, info) -> void:
	privacy_form = int(info.get_privacy_options_requirement_status()) == 2   # 2 = exigido
	if info.get_is_consent_form_available() and int(info.get_consent_status()) == 2:   # 2 = exigido
		ump.load_consent_form(func(f): f.show(func(e): _start(info, e)), func(e): _start(info, e))
	else:
		_start(info)


func _start(info, erro = null) -> void:
	var st := int(info.get_consent_status())
	consent_ok = st in [1, 3]   # não exigido ou já respondido
	consent_txt = "ok" if consent_ok else "sem resposta (situação %d)" % st
	if erro != null:
		consent_txt += " · erro %s: %s" % [str(erro.error_code), str(erro.message)]
	# Sem mensagem publicada no AdMob (ou sem internet), o Google devolve erro e a situação fica desconhecida (0).
	# Os blocos de demonstração não dependem disso; com anúncio real, continua bloqueado.
	if demo and st == 0:
		consent_ok = true
		consent_txt += " · liberado só para os anúncios de teste"
	if not consent_ok:
		_tenta_depois()
		return
	_retentativas = 0
	apply_age()
	_cls("api/MobileAds").initialize()
	_carrega_tudo()


## Quem abre o jogo sem internet não fica sem anúncio até fechar e abrir de novo.
func _tenta_depois() -> void:
	if _retentativas >= MAX_RETENTATIVAS:
		return
	_retentativas += 1
	await get_tree().create_timer(60.0, true, false, true).timeout
	if not consent_ok and not _busy:
		_consent()


func apply_age() -> void:
	if mode != "admob":
		return
	var rc = _cls("api/core/RequestConfiguration").new()
	var kid := str(GameData.settings.age) == "13"
	rc.tag_for_child_directed_treatment = 1 if kid else 0
	# o Google pede para nunca ligar as duas marcas ao mesmo tempo
	rc.tag_for_under_age_of_consent = 0 if adult() or kid else 1
	rc.max_ad_content_rating = "PG" if not adult() else "T"
	if kid:
		rc.max_ad_content_rating = "G"
	_cls("api/MobileAds").set_request_configuration(rc)


## O jogador informou ou mudou a idade: refaz o consentimento e recarrega os anúncios.
func age_changed() -> void:
	if mode != "admob":
		return
	_descarta()
	consent_ok = false       # nada de anúncio até o consentimento responder de novo
	apply_age()
	_consent()


## Reabre o formulário de consentimento do Google (Opções > Privacidade).
func open_privacy_form() -> void:
	var ump = _cls("ump/api/UserMessagingPlatform")
	if mode == "admob" and ump:
		ump.show_privacy_options_form(func(_e): _start(ump.consent_information))


func _request():
	var r = _cls("api/core/AdRequest").new()
	if not personalized():
		r.extras = {"npa": "1"}
	return r


# ---------------- AdMob ----------------

func _carrega_tudo() -> void:
	for lugar in UNIT:
		_carrega(lugar)


## Devolve o anúncio já carregado deste lugar, ou null. Descarta o que venceu.
func _tem(lugar: String):
	var id: String = UNIT[lugar]
	if not _pronto.has(id):
		return null
	if Time.get_ticks_msec() - int(_pronto[id]["t"]) > VALIDADE:
		_pronto[id]["ad"].destroy()
		_pronto.erase(id)
		return null
	return _pronto[id]["ad"]


func _carrega(lugar: String) -> void:
	var id: String = UNIT[lugar]
	if not consent_ok or _carregando.has(id) or _tem(lugar) != null:
		return
	_carregando[id] = true
	var tipo := "Interstitial" if lugar == "interstitial" else "Rewarded"
	var cb = _cls("api/listeners/%sAdLoadCallback" % tipo).new()
	var ld = _cls("api/%sAdLoader" % tipo).new()
	_keep.append(ld)
	cb.on_ad_loaded = func(ad):
		_carregando.erase(id)
		_keep.erase(ld)
		_pronto[id] = {"ad": ad, "t": Time.get_ticks_msec()}
	cb.on_ad_failed_to_load = func(e):
		_carregando.erase(id)
		_keep.erase(ld)
		ultimo_erro = "%s: %s" % [lugar, str(e.message) if e else "?"]
	ld.load(id, _request(), cb)


## O pedido é feito com a idade e o consentimento do momento: se mudam, o que estava carregado não vale mais.
func _descarta() -> void:
	for id in _pronto:
		_pronto[id]["ad"].destroy()
	_pronto.clear()


func _admob_show(ad, reward: bool) -> bool:
	_earned = false
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = func(): _finished.emit(_earned or not reward)
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_e): _finished.emit(false)
	if reward:
		var l = _cls("api/listeners/OnUserEarnedRewardListener").new()
		l.on_user_earned_reward = func(_i): _earned = true
		_keep.append(l)
		ad.show(l)
	else:
		ad.show()
	var ok: bool = await _finished
	# o prêmio pode chegar logo depois do fechamento
	if reward and not ok:
		await get_tree().create_timer(0.4, true, false, true).timeout
		ok = _earned
	ad.destroy()
	return ok


# ---------------- uso no jogo ----------------

## Pergunta a faixa de idade antes do primeiro anúncio premiado (fica só no aparelho).
func ask_age() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 110
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.75)
	var out := [""]
	var win := UiKit.window("Qual é a sua idade?", 780, "wood", 32)
	var cc := UiKit.center_in(root, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 14)
	v.add_child(UiKit.wrap(UiKit.ink("Usamos só para mostrar anúncios adequados. A resposta fica neste aparelho.", 20, UiKit.INK_SOFT), 680.0))
	for o in [["Menos de 13", "13"], ["13 a 17", "17"], ["18 ou mais", "18"]]:
		var b := UiKit.button(o[0], Vector2(520, 70), false, 26)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): out[0] = o[1])
		v.add_child(b)
	UiKit.pop_in(win)
	while out[0] == "":
		await get_tree().process_frame
	GameData.settings.age = out[0]
	GameData.settings.ads_personal = false
	if out[0] == "18":
		cc.queue_free()
		out[0] = ""
		var w2 := UiKit.window("Anúncios personalizados?", 800, "wood", 30)
		UiKit.center_in(root, w2)
		var v2 := UiKit.body(w2)
		v2.add_theme_constant_override("separation", 14)
		v2.add_child(UiKit.wrap(UiKit.ink("Com a sua permissão, o Google usa seus dados para mostrar anúncios do seu interesse. Você pode mudar isso em Opções > Privacidade.", 20, UiKit.INK_SOFT), 700.0))
		for o in [["Permitir", "sim"], ["Não, obrigado", "nao"]]:
			var b := UiKit.button(o[0], Vector2(520, 70), false, 26)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(func(): out[0] = o[1])
			v2.add_child(b)
		UiKit.pop_in(w2)
		while out[0] == "":
			await get_tree().process_frame
		GameData.settings.ads_personal = out[0] == "sim"
	GameData.save_settings()
	age_changed()
	layer.queue_free()


## Anúncio premiado (o jogador tocou no botão). true = assistiu até o fim: entregar o prêmio.
func rewarded(place: String) -> bool:
	if _busy or not ready():
		return false
	_busy = true
	if str(GameData.settings.age) == "" and not GameData.args.has("qa"):
		await ask_age()
	var ok := false
	var music := Sfx.music_paused(true)
	if mode == "teste":
		ok = await _fake(true, place)
	else:
		var lugar := place if UNIT.has(place) else "vida"
		var t0 := Time.get_ticks_msec()
		var pedidos := 0
		while _tem(lugar) == null and Time.get_ticks_msec() - t0 < int(LOAD_TIMEOUT * 1000):
			if consent_ok and pedidos < 2 and not _carregando.has(UNIT[lugar]):
				pedidos += 1         # a segunda vez só acontece se a primeira falhou
				_carrega(lugar)
			await get_tree().create_timer(0.2, true, false, true).timeout
		var ad = _tem(lugar)
		if ad != null:
			_pronto.erase(UNIT[lugar])
			ok = await _admob_show(ad, true)
			_carrega(lugar)
	Sfx.music_paused(music)
	_last_ad = Time.get_ticks_msec()
	_busy = false
	return ok


## Conta uma fase jogada (vitória ou derrota) para o intervalo do intersticial.
func battle_done() -> void:
	_battles += 1


## Intersticial entre o resultado e o mapa. Sem anúncio pronto, segue na hora.
func interstitial() -> void:
	if _busy or not ready() or GameData.unlocked < INTER_FROM_STAGE or _battles < INTER_EVERY:
		return
	if Time.get_ticks_msec() - _last_ad < INTER_GAP * 1000:
		return
	if mode == "admob" and _tem("interstitial") == null:
		_carrega("interstitial")
		return
	_busy = true
	_battles = 0
	var music := Sfx.music_paused(true)
	if mode == "teste":
		await _fake(false, "")
	else:
		var ad = _tem("interstitial")
		_pronto.erase(UNIT["interstitial"])
		await _admob_show(ad, false)
		_carrega("interstitial")
	Sfx.music_paused(music)
	_last_ad = Time.get_ticks_msec()
	_busy = false


# ---------------- painel do desenvolvedor ----------------

func estado() -> String:
	var t := "Modo: %s · IDs: %s\nConsentimento: %s" % [mode, "teste do Google" if demo else "REAIS", consent_txt]
	if mode == "admob":
		t += "\nPremiado: %s · Entre fases: %s" % [_sit("vida"), _sit("interstitial")]
	if ultimo_erro != "":
		t += "\nÚltimo erro: " + ultimo_erro
	return t


func _sit(lugar: String) -> String:
	return "pronto" if _tem(lugar) != null else ("carregando" if _carregando.has(UNIT[lugar]) else "não carregado")


## Refaz o consentimento e pede de novo o que falta.
func recomeca() -> void:
	if mode != "admob" or _busy:
		return
	ultimo_erro = ""
	_retentativas = 0
	_consent()


## Mostra o intersticial já, sem esperar 3 fases e 3 minutos. Devolve se ele apareceu.
func forca_interstitial() -> bool:
	if _busy or not ready():
		return false
	if mode == "admob":
		_carrega("interstitial")
		var t0 := Time.get_ticks_msec()
		while _carregando.has(UNIT["interstitial"]) and Time.get_ticks_msec() - t0 < int(LOAD_TIMEOUT * 1000):
			await get_tree().create_timer(0.2, true, false, true).timeout
		if _tem("interstitial") == null:
			return false
	var fase: int = GameData.unlocked
	GameData.unlocked = maxi(fase, INTER_FROM_STAGE)
	_battles = INTER_EVERY
	_last_ad = -100000 - INTER_GAP * 1000
	await interstitial()
	GameData.unlocked = fase
	return true


# ---------------- tela de teste ----------------

## Ocupa o lugar do anúncio na versão de teste. Não usa rede.
func _fake(reward: bool, _place: String) -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("1f2430")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	box.add_child(UiKit.label("Espaço do anúncio", 40, Color.WHITE, 0, HORIZONTAL_ALIGNMENT_CENTER, true))
	box.add_child(UiKit.label("Versão de teste: aqui entra o anúncio do Google.", 22, Color(1, 1, 1, 0.7), 0, HORIZONTAL_ALIGNMENT_CENTER))
	var count := UiKit.label("", 60, UiKit.GOLD, 0, HORIZONTAL_ALIGNMENT_CENTER, true)
	box.add_child(count)
	var out := [false, false]     # [fechou, ganhou]
	var close := UiKit.button("Fechar", Vector2(320, 80), true, 28)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func(): out[0] = true)
	close.disabled = true
	box.add_child(close)
	var secs := 5 if reward else 3
	if GameData.args.has("qa") or GameData.args.has("shots"):
		secs = 1
	for i in secs:
		count.text = str(secs - i)
		await get_tree().create_timer(1.0, true, false, true).timeout
	count.text = "✓"
	out[1] = true
	close.disabled = false
	if GameData.args.has("qa"):
		out[0] = true
	while not out[0]:
		await get_tree().process_frame
	layer.queue_free()
	return out[1]
