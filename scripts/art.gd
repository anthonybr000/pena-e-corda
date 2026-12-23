extends RefCounted
## Ilustrações do jogo (art/*.svg, desenhadas por código em tools/). Carrega sob demanda e guarda.

static var _cache := {}


static func has(n: String) -> bool:
	return tex(n) != null


static func tex(n: String) -> Texture2D:
	if not _cache.has(n):
		var p := "res://art/%s.svg" % n
		_cache[n] = load(p) if ResourceLoader.exists(p) else null
	return _cache[n]


## Imagem pronta para pôr numa janela.
static func rect(n: String, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(n)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return r
