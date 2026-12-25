extends Node
## Anúncios (autoload "Ads"). O resto do jogo só usa rewarded(), interstitial() e ready().
##
## Três modos:
##   admob  — o plugin do AdMob está no aplicativo (versão da loja);
##   teste  — versão de teste ("teste" nas features da exportação) ou PC: tela simulada, sem rede;
##   nenhum — sem plugin e sem teste: os botões de anúncio somem, o jogo segue normal.
##
## Regras (políticas do Google Play e do AdMob):
##   premiado só com um toque do jogador, dizendo antes quantos são e qual é o prêmio;
##   intersticial só entre o resultado e o mapa, nunca ao abrir, ao começar uma fase ou ao sair;
##   nunca dois de tela cheia em seguida; prêmio só no aviso de conclusão do SDK;
##   nada de anúncio antes do consentimento; personalizado só para 18+ com consentimento.

const UiKit = preload("res://scripts/ui_kit.gd")

## Blocos do AdMob de Anthony (app ca-app-pub-5191698002167789~2361705222, em project.godot > admob).
const UNIT_REAL := {
	"rewarded": "ca-app-pub-5191698002167789/2902283789",       # "Vida e itens"
	"interstitial": "ca-app-pub-5191698002167789/5618423957",   # "Entre fases"
}
## IDs públicos de teste do Google: usados em qualquer versão de depuração, para não tocar em anúncio real.
const UNIT_TESTE := {
	"rewarded": "ca-app-pub-3940256099942544/5224354917",
	"interstitial": "ca-app-pub-3940256099942544/1033173712",
}
var UNIT: Dictionary = UNIT_TESTE if OS.is_debug_build() else UNIT_REAL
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
var _rew_ad = null
var _int_ad = null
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
		return
	var info = ump.consent_information
	var rp = par.new()
	rp.tag_for_under_age_of_consent = not adult()
	info.update(rp, func(): _consent_form(ump, info), func(_e): _start(info))


func _consent_form(ump, info) -> void:
	privacy_form = int(info.get_privacy_options_requirement_status()) == 2   # 2 = exigido
	if info.get_is_consent_form_available() and int(info.get_consent_status()) == 2:   # 2 = exigido
		ump.load_consent_form(func(f): f.show(func(_e): _start(info)), func(_e): _start(info))
	else:
		_start(info)


func _start(info) -> void:
	consent_ok = int(info.get_consent_status()) in [1, 3]   # não exigido ou já respondido
	if not consent_ok:
		return
	apply_age()
	_cls("api/MobileAds").initialize()
	_load_rewarded()
	_load_interstitial()


func apply_age() -> void:
	if mode != "admob":
		return
	var rc = _cls("api/core/RequestConfiguration").new()
	var kid := str(GameData.settings.age) == "13"
	rc.tag_for_child_directed_treatment = 1 if kid else 0
	rc.tag_for_under_age_of_consent = 0 if adult() else 1
	rc.max_ad_content_rating = "PG" if not adult() else "T"
	if kid:
		rc.max_ad_content_rating = "G"
	_cls("api/MobileAds").set_request_configuration(rc)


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

func _load_rewarded() -> void:
	if _rew_ad != null or not consent_ok:
		return
	var cb = _cls("api/listeners/RewardedAdLoadCallback").new()
	cb.on_ad_loaded = func(ad): _rew_ad = ad
	cb.on_ad_failed_to_load = func(_e): _rew_ad = null
	var ld = _cls("api/RewardedAdLoader").new()
	_keep = [ld, cb]
	ld.load(UNIT["rewarded"], _request(), cb)


func _load_interstitial() -> void:
	if _int_ad != null or not consent_ok:
		return
	var cb = _cls("api/listeners/InterstitialAdLoadCallback").new()
	cb.on_ad_loaded = func(ad): _int_ad = ad
	cb.on_ad_failed_to_load = func(_e): _int_ad = null
	var ld = _cls("api/InterstitialAdLoader").new()
	_keep.append_array([ld, cb])
	ld.load(UNIT["interstitial"], _request(), cb)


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
	apply_age()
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
		_load_rewarded()
		var t0 := Time.get_ticks_msec()
		while _rew_ad == null and Time.get_ticks_msec() - t0 < int(LOAD_TIMEOUT * 1000):
			await get_tree().create_timer(0.2, true, false, true).timeout
		if _rew_ad != null:
			var ad = _rew_ad
			_rew_ad = null
			ok = await _admob_show(ad, true)
			_load_rewarded()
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
	if mode == "admob" and _int_ad == null:
		_load_interstitial()
		return
	_busy = true
	_battles = 0
	var music := Sfx.music_paused(true)
	if mode == "teste":
		await _fake(false, "")
	else:
		var ad = _int_ad
		_int_ad = null
		await _admob_show(ad, false)
		_load_interstitial()
	Sfx.music_paused(music)
	_last_ad = Time.get_ticks_msec()
	_busy = false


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
