extends Node
# Registrador de falhas (versao de teste). Nao altera o jogo.
const LOG := "user://diag.log"
const PREV := "user://diag_anterior.log"
const SEEN := "user://diag_visto.txt"
class Cap extends Logger:
	var m := Mutex.new()
	var n := 0
	func _w(t: String) -> void:
		m.lock()
		n += 1
		if n < 200:
			var f := FileAccess.open("user://diag.log", FileAccess.READ_WRITE)
			if f:
				f.seek_end()
				f.store_string(t.substr(0, 400) + "\n")
				f.close()
		m.unlock()
	func _log_message(message: String, error: bool) -> void:
		if error: _w("E " + message.strip_edges())
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _n: bool, type: int, bt: Array[ScriptBacktrace]) -> void:
		var s := "ERR%d %s %s @%s:%d %s" % [type, code, rationale, file.get_file(), line, function]
		for b in bt: s += "\n" + b.format(2)
		_w(s)
var cap: Cap
var frames := 0
var t0 := 0
var next_mark := 5000

func _init() -> void:
	# só na versão de teste; a da loja não leva este registro
	if not OS.has_feature("teste"):
		return
	t0 = Time.get_ticks_msec()
	if FileAccess.file_exists(LOG):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(LOG), ProjectSettings.globalize_path(PREV))
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	if f:
		f.store_string("inicio %s\n" % ProjectSettings.get_setting("application/config/version", ""))
		f.close()
	cap = Cap.new()
	OS.add_logger(cap)
	cap._w("%s | %s %s | %s" % [OS.get_model_name(), OS.get_name(), OS.get_version(), Engine.get_architecture_name()])
	cap._w("GPU %s | %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	if OS.get_name() == "Android":
		_check_exit()

func _check_exit() -> void:
	var rep := _exit_report()
	if rep == "": return
	var prev := FileAccess.get_file_as_string(PREV) if FileAccess.file_exists(PREV) else "(sem registro anterior)"
	var txt := "RELATORIO PENA E CORDA\n%s %s Android %s\nGPU %s\n%s\n--- registro ---\n%s" % [OS.get_model_name(), Engine.get_architecture_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), rep.substr(0, 3500), prev.right(1500)]
	DisplayServer.clipboard_set(txt)
	OS.alert("O relatorio ja foi copiado. Cole na conversa do teste.\nO jogo tenta abrir de novo em 20 segundos.\n\n" + txt, "O jogo fechou da ultima vez")
	OS.delay_msec(20000)

func _exit_report() -> String:
	if not Engine.has_singleton("AndroidRuntime"): return ""
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if ctx == null: return ""
	var am = ctx.getSystemService("activity")
	if am == null or not am.has_java_method("getHistoricalProcessExitReasons"): return ""
	var list = am.getHistoricalProcessExitReasons(ctx.getPackageName(), 0, 5)
	if list == null: return ""
	# So relata falhas ocorridas depois da primeira abertura desta versao
	var since := "user://diag_desde_070.txt"
	if not FileAccess.file_exists(since):
		var nf := FileAccess.open(since, FileAccess.WRITE)
		if nf:
			nf.store_string(str(int(Time.get_unix_time_from_system() * 1000.0)))
			nf.close()
		return ""
	var seen := FileAccess.get_file_as_string(SEEN) if FileAccess.file_exists(SEEN) else ""
	var arr = list.toArray()
	if not arr is Array:
		arr = []
		var it = list.iterator()
		while it != null and it.hasNext() and arr.size() < 5: arr.append(it.next())
	for info in arr:
		if info == null: continue
		var r := int(info.getReason())
		if r != 4 and r != 5 and r != 6: continue
		var ts := str(info.getTimestamp())
		if ts == seen or int(ts) < int(FileAccess.get_file_as_string(since)): return ""
		var w := FileAccess.open(SEEN, FileAccess.WRITE)
		if w:
			w.store_string(ts)
			w.close()
		var s := "motivo %d (4=java 5=nativo 6=travou) status %s: %s\n" % [r, str(info.getStatus()), str(info.getDescription())]
		var st = info.getTraceInputStream()
		if st != null:
			var raw = st.readAllBytes()
			st.close()
			if raw is PackedByteArray:
				s += tombstone(raw) if r == 5 else raw.get_string_from_utf8().substr(0, 2500)
		return s
	return ""

# Leitor minimo do protobuf de tombstone do Android
static func fields(b: PackedByteArray) -> Array:
	var out := []
	var p := 0
	while p < b.size():
		var k := vint(b, p)
		p = k[1]
		var num: int = k[0] >> 3
		match k[0] & 7:
			0:
				var v := vint(b, p)
				p = v[1]
				out.append([num, v[0]])
			1:
				if p + 8 > b.size(): break
				out.append([num, b.decode_s64(p)])
				p += 8
			2:
				var l := vint(b, p)
				p = l[1]
				if l[0] < 0 or p + l[0] > b.size(): break
				out.append([num, b.slice(p, p + l[0])])
				p += l[0]
			5: p += 4
			_: break
	return out
static func vint(b: PackedByteArray, p: int) -> Array:
	var v := 0
	var s := 0
	while p < b.size() and s < 64:
		var c := b[p]
		p += 1
		v |= (c & 127) << s
		s += 7
		if c < 128: break
	return [v, p]
static func tombstone(raw: PackedByteArray) -> String:
	var s := ""
	var tid := -1
	var fs := fields(raw)
	for f in fs:
		if f[0] == 6 and f[1] is int: tid = f[1]
	for f in fs:
		if not f[1] is PackedByteArray: continue
		if f[0] == 10:
			for g in fields(f[1]):
				s += "sinal %s; " % (g[1].get_string_from_utf8() if g[1] is PackedByteArray else str(g[1]))
			s += "\n"
		elif f[0] == 14: s += "abort: " + f[1].get_string_from_utf8() + "\n"
		elif f[0] == 15:
			for g in fields(f[1]):
				if g[0] == 1 and g[1] is PackedByteArray: s += "causa: " + g[1].get_string_from_utf8() + "\n"
		elif f[0] == 16:
			var id := -2
			var th := PackedByteArray()
			for g in fields(f[1]):
				if g[0] == 1 and g[1] is int: id = g[1]
				if g[0] == 2 and g[1] is PackedByteArray: th = g[1]
			if id != tid: continue
			var c := 0
			for g in fields(th):
				if g[0] == 2 and g[1] is PackedByteArray: s += "thread " + g[1].get_string_from_utf8() + "\n"
				if g[0] == 4 and g[1] is PackedByteArray and c < 24:
					var pc := 0
					var fun := ""
					var lib := ""
					for h in fields(g[1]):
						if h[0] == 1 and h[1] is int: pc = h[1]
						if h[0] == 4 and h[1] is PackedByteArray: fun = h[1].get_string_from_utf8()
						if h[0] == 6 and h[1] is PackedByteArray: lib = h[1].get_string_from_utf8().get_file()
					s += "#%d %x %s %s\n" % [c, pc, lib, fun.substr(0, 90)]
					c += 1
	return s

func _ready() -> void:
	if cap == null:
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	cap._w("ready %dms" % (Time.get_ticks_msec() - t0))
func _process(_d: float) -> void:
	if cap == null:
		return
	frames += 1
	var t := Time.get_ticks_msec() - t0
	if frames in [1, 2, 10, 60] or t > next_mark:
		if t > next_mark: next_mark = t + 5000
		cap._w("quadro %d t=%d fps=%d mem=%dMB nos=%d" % [frames, t, Engine.get_frames_per_second(), OS.get_static_memory_usage() / 1048576, get_tree().get_node_count()])
func _notification(w: int) -> void:
	if cap and w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_CLOSE_REQUEST]:
		cap._w("aviso %d" % w)
