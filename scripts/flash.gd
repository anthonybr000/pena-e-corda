extends RefCounted
## Flash "de verdade" (mistura a cor desenhada com branco/vermelho) via shader simples.
## modulate só multiplica e não deixa cores escuras brancas; este shader deixa.
## O material é criado só enquanto o flash está ativo e removido ao terminar
## (assim as peças paradas continuam baratas de desenhar).

static var _shader: Shader


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = "shader_type canvas_item;\nuniform vec4 flash_color : source_color = vec4(1.0);\nuniform float amount = 0.0;\nvoid fragment() {\n\tCOLOR.rgb = mix(COLOR.rgb, flash_color.rgb, clamp(amount, 0.0, 1.0));\n}\n"
	return _shader


## Aplica (ou remove, se amount ~ 0) o flash num CanvasItem.
## Se o nó já tiver um material próprio (de outro sistema), não mexe nele.
static func apply(node: CanvasItem, amount: float, col := Color.WHITE) -> void:
	if node == null or not is_instance_valid(node):
		return
	var m = node.material
	if amount <= 0.003:
		if m is ShaderMaterial and m.has_meta("pc_flash"):
			node.material = null
		return
	if m == null:
		m = ShaderMaterial.new()
		m.shader = shader()
		m.set_meta("pc_flash", true)
		node.material = m
	elif not (m is ShaderMaterial and m.has_meta("pc_flash")):
		return
	m.set_shader_parameter("amount", amount)
	m.set_shader_parameter("flash_color", col)
