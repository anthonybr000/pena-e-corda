extends RefCounted
## Idiomas. O português é a língua do código: cada texto em português é a própria chave.
## As traduções ficam em i18n/<código>.json ({"texto em português": "tradução"}).

## [código salvo, idioma do Godot, nome mostrado]
const LANGS := [
	["pt", "pt_BR", "Português"], ["en", "en", "English"], ["es", "es", "Español"],
	["zh", "zh_CN", "简体中文"], ["ja", "ja", "日本語"], ["ko", "ko", "한국어"],
]

static var _loaded := {}


## Idioma do aparelho, ou inglês quando o jogo não o tem.
static func device_lang() -> String:
	var l := OS.get_locale_language()
	for e in LANGS:
		if e[0] == l:
			return l
	return "en"


static func current() -> String:
	var l := str(GameData.settings.lang)
	return l if l != "" else device_lang()


static func apply() -> void:
	var cur := current()
	for e in LANGS:
		if e[0] != cur:
			continue
		if cur != "pt" and not _loaded.has(cur):
			var f := FileAccess.open("res://i18n/%s.json" % cur, FileAccess.READ)
			var d = JSON.parse_string(f.get_as_text()) if f else null
			if typeof(d) == TYPE_DICTIONARY:
				var tr_ := Translation.new()
				tr_.locale = e[1]
				for k in d:
					tr_.add_message(k, str(d[k]))
				TranslationServer.add_translation(tr_)
				_loaded[cur] = d
		TranslationServer.set_locale(e[1])


static func set_lang(code: String) -> void:
	GameData.settings.lang = code
	GameData.save_settings()
	apply()


static func index() -> int:
	for i in LANGS.size():
		if LANGS[i][0] == current():
			return i
	return 0


static func names() -> Array:
	return LANGS.map(func(e): return e[2])
