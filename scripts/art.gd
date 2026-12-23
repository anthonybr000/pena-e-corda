extends RefCounted
## Ilustrações do jogo (art/*.png, renderizadas em 3D; art/*.svg nas mais simples). Carrega sob demanda.

static var _cache := {}


static func has(n: String) -> bool:
	return tex(n) != null


static func tex(n: String) -> Texture2D:
	if not _cache.has(n):
		_cache[n] = null
		for ext in ["png", "jpg", "webp", "svg"]:
			var p := "res://art/%s.%s" % [n, ext]
			if ResourceLoader.exists(p):
				_cache[n] = load(p)
				break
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


## Desenha centrado em "c" com lado "s" (para nós com _draw).
static func draw(ci: CanvasItem, n: String, c: Vector2, s: float, col := Color.WHITE) -> void:
	var tx := tex(n)
	if tx:
		ci.draw_texture_rect(tx, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
