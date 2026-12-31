extends Node
## Sons e músicas gerados por código (sem arquivos de áudio externos).

const RATE := 22050
const PENTA := [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51, 1567.98, 1760.0, 2093.0, 2349.3, 2637.0, 3136.0]

var _streams := {}
var _players: Array = []
var _next := 0
var _last_play := {}
var music: AudioStreamPlayer
var _music_streams := {}
var _wanted_music := ""
var _music_task := -1
var _fechando := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_bus("SFX")
	_setup_bus("Music")
	for i in 24:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.volume_db = -6.0
	add_child(music)
	_build_sfx()
	apply_volumes()
	_music_task = WorkerThreadPool.add_task(_build_music_thread)


# Fechar o jogo nos primeiros segundos: a música ainda está sendo montada em outra linha.
func _exit_tree() -> void:
	_fechando = true
	if _music_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1


func _setup_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")


func apply_volumes() -> void:
	var s := float(GameData.settings.sfx_volume)
	var m := float(GameData.settings.music_volume)
	var si := AudioServer.get_bus_index("SFX")
	var mi := AudioServer.get_bus_index("Music")
	if si >= 0:
		AudioServer.set_bus_volume_db(si, linear_to_db(maxf(s, 0.0001)))
		AudioServer.set_bus_mute(si, s <= 0.001)
	if mi >= 0:
		AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(m, 0.0001)))
		AudioServer.set_bus_mute(mi, m <= 0.001)


var mudo := false             # a prévia dos poderes repete sem som


func play(sound: String, pitch := 1.0, vol_db := 0.0, min_gap := 0.0) -> void:
	if mudo or not _streams.has(sound):
		return
	if min_gap > 0.0:
		var now := Time.get_ticks_msec() / 1000.0
		if now - float(_last_play.get(sound, -10.0)) < min_gap:
			return
		_last_play[sound] = now
	var p: AudioStreamPlayer = null
	for i in _players.size():
		var q: AudioStreamPlayer = _players[(_next + i) % _players.size()]
		if not q.playing:
			p = q
			_next = (_next + i + 1) % _players.size()
			break
	if p == null:
		p = _players[_next]
		_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.volume_db = vol_db
	p.play()


func note(i: int, vol_db := -3.0) -> void:
	play("note%d" % clampi(i, 0, PENTA.size() - 1), 1.0, vol_db)


## Nota da cascata: sobe 1 grau da pentatônica por onda; a partir do combo 4 soma
## uma segunda voz uma oitava acima (o jogador "ouve" a cascata crescer).
func cascade_note(level: int, vol_db := -3.0) -> void:
	var i := clampi(level, 0, PENTA.size() - 1)
	play("note%d" % i, 1.0, vol_db)
	if level >= 4:
		play("note%d" % clampi(i - 2, 0, PENTA.size() - 1), 2.0, vol_db - 7.0)
	if level >= 7:
		play("chime", 1.0 + 0.03 * level, vol_db - 6.0)


## Impacto em camadas: grave (corpo) + agudo (estalo). strength 0..1.
func impact(strength: float, pitch := 1.0, gap := 0.03) -> void:
	var s := clampf(strength, 0.0, 1.0)
	play("thud", pitch * randf_range(0.92, 1.08) * lerpf(1.15, 0.8, s), lerpf(-9.0, 0.0, s), gap)
	play("tick", pitch * randf_range(0.9, 1.15), lerpf(-13.0, -4.0, s), gap)


## Pop de peça com 3 timbres alternados para não cansar.
func pop(seq: int, vol_db := -7.0) -> void:
	var names := ["pop", "pop2", "pop3"]
	play(names[seq % 3], 0.9 + minf(seq, 24) * 0.035 + randf_range(-0.03, 0.03), vol_db, 0.022)


func play_music(track: String) -> void:
	_wanted_music = track
	if _music_streams.has(track):
		if music.stream != _music_streams[track] or not music.playing:
			music.stream = _music_streams[track]
			music.play()


# ---------------- síntese ----------------

## Cala a música durante um anúncio de tela cheia. Devolve como estava antes.
func music_paused(on: bool) -> bool:
	var was := music.stream_paused
	music.stream_paused = on
	return was


func _buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(dur * RATE))
	return b


func _tone(b: PackedFloat32Array, start: float, dur: float, f0: float, f1: float, vol: float, wave := 0, attack := 0.004, decay_pow := 1.5) -> void:
	var n0 := int(start * RATE)
	var n := int(dur * RATE)
	var phase := 0.0
	var att := maxf(attack * RATE, 1.0)
	for i in n:
		var idx := n0 + i
		if idx >= b.size():
			break
		var t := float(i) / n
		var f := f0 * pow(f1 / f0, t)
		phase += f / RATE
		var s := 0.0
		match wave:
			0:
				s = sin(TAU * phase)
			1:
				s = 2.0 * absf(2.0 * fposmod(phase, 1.0) - 1.0) - 1.0
			2:
				s = 0.55 if fposmod(phase, 1.0) < 0.5 else -0.55
			3:
				s = (2.0 * fposmod(phase, 1.0) - 1.0) * 0.6
			4:
				s = sin(TAU * phase) * 0.7 + sin(TAU * phase * 2.0) * 0.2 + sin(TAU * phase * 3.0) * 0.1
		var env := minf(1.0, i / att) * pow(1.0 - t, decay_pow)
		b[idx] += s * env * vol


func _noise(b: PackedFloat32Array, start: float, dur: float, vol: float, lp := 0.4, decay_pow := 2.0, lp_end := -1.0) -> void:
	var n0 := int(start * RATE)
	var n := int(dur * RATE)
	var y := 0.0
	if lp_end < 0.0:
		lp_end = lp
	for i in n:
		var idx := n0 + i
		if idx >= b.size():
			break
		var t := float(i) / n
		var a := lerpf(lp, lp_end, t)
		y += a * (randf() * 2.0 - 1.0 - y)
		b[idx] += y * vol * minf(1.0, i / 40.0) * pow(1.0 - t, decay_pow)


func _make(b: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	var peak := 0.0
	for v in b:
		peak = maxf(peak, absf(v))
	var g := 1.0 if peak < 0.95 else 0.95 / peak
	for i in b.size():
		data.encode_s16(i * 2, int(clampf(b[i] * g, -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		# o Godot 4.6 lê a amostra loop_end inclusive: b.size() estoura o buffer e derruba o Android
		s.loop_end = b.size() - 1
	return s


func _build_sfx() -> void:
	var b: PackedFloat32Array
	for i in PENTA.size():
		b = _buf(0.5)
		_tone(b, 0, 0.5, PENTA[i], PENTA[i], 0.45, 4, 0.002, 3.0)
		_tone(b, 0, 0.25, PENTA[i] * 2.0, PENTA[i] * 2.0, 0.12, 0, 0.002, 4.0)
		_streams["note%d" % i] = _make(b)

	b = _buf(0.12)
	_tone(b, 0, 0.1, 950, 520, 0.5, 0, 0.001, 2.0)
	_noise(b, 0, 0.03, 0.25, 0.8)
	_streams["pop"] = _make(b)

	b = _buf(0.16)
	_noise(b, 0, 0.16, 0.5, 0.05, 1.2, 0.5)
	_tone(b, 0, 0.12, 300, 520, 0.12, 1)
	_streams["swap"] = _make(b)

	b = _buf(0.22)
	_tone(b, 0, 0.09, 220, 200, 0.35, 2)
	_tone(b, 0.1, 0.11, 170, 150, 0.35, 2)
	_streams["nope"] = _make(b)

	b = _buf(0.25)
	_tone(b, 0, 0.18, 520, 140, 0.4, 1, 0.001, 2.5)
	_noise(b, 0, 0.12, 0.35, 0.25, 1.5, 0.6)
	_streams["arrow"] = _make(b)

	b = _buf(0.3)
	_tone(b, 0, 0.28, 150, 45, 0.8, 0, 0.001, 2.0)
	_noise(b, 0, 0.12, 0.55, 0.35, 2.0, 0.08)
	_streams["hit"] = _make(b)

	b = _buf(0.5)
	_tone(b, 0, 0.45, 110, 38, 0.9, 0, 0.001, 1.6)
	_noise(b, 0, 0.35, 0.6, 0.5, 1.8, 0.05)
	_tone(b, 0, 0.1, 900, 300, 0.25, 3)
	_streams["bighit"] = _make(b)

	b = _buf(0.4)
	_tone(b, 0, 0.38, 640, 610, 0.25, 0, 0.001, 2.5)
	_tone(b, 0, 0.3, 1530, 1500, 0.15, 0, 0.001, 3.0)
	_tone(b, 0, 0.22, 2410, 2380, 0.1, 0, 0.001, 3.0)
	_streams["shield"] = _make(b)

	b = _buf(0.45)
	_tone(b, 0, 0.2, 660, 660, 0.25, 4)
	_tone(b, 0.08, 0.22, 880, 880, 0.25, 4)
	_tone(b, 0.16, 0.28, 1320, 1320, 0.22, 4)
	_streams["heal"] = _make(b)

	b = _buf(0.25)
	_tone(b, 0, 0.07, 1318, 1318, 0.25, 2, 0.001, 0.5)
	_tone(b, 0.06, 0.18, 1760, 1760, 0.25, 2, 0.001, 2.0)
	_streams["coin"] = _make(b)

	b = _buf(0.4)
	_tone(b, 0, 0.38, 380, 1900, 0.28, 3, 0.002, 1.2)
	_noise(b, 0, 0.35, 0.3, 0.1, 1.5, 0.7)
	_streams["line"] = _make(b)

	b = _buf(0.8)
	_tone(b, 0, 0.7, 95, 28, 1.0, 0, 0.001, 1.2)
	_noise(b, 0, 0.7, 0.8, 0.6, 1.4, 0.03)
	_streams["bomb"] = _make(b)

	b = _buf(0.5)
	for k in 7:
		_noise(b, k * 0.055, 0.06, 0.6, 0.9, 1.0)
	_tone(b, 0, 0.45, 2400, 1200, 0.12, 3)
	_streams["zap"] = _make(b)

	b = _buf(0.3)
	_noise(b, 0, 0.05, 0.6, 0.95, 1.0)
	_noise(b, 0.06, 0.2, 0.35, 0.9, 2.0)
	_tone(b, 0, 0.25, 3200, 2600, 0.12, 0, 0.001, 3.0)
	_streams["ice"] = _make(b)

	b = _buf(0.5)
	for k in 5:
		_tone(b, k * 0.05, 0.3, 880.0 * pow(1.26, k), 880.0 * pow(1.26, k), 0.18, 4, 0.002, 2.5)
	_streams["special"] = _make(b)

	b = _buf(1.0)
	_tone(b, 0, 0.9, 120, 900, 0.18, 3, 0.4, 0.3)
	_noise(b, 0, 0.9, 0.25, 0.02, 0.2, 0.4)
	_streams["charge"] = _make(b)

	b = _buf(0.35)
	_tone(b, 0, 0.3, 2093, 2093, 0.2, 0, 0.001, 3)
	_tone(b, 0.05, 0.3, 3136, 3136, 0.15, 0, 0.001, 3)
	_streams["sparkle"] = _make(b)

	b = _buf(0.35)
	_tone(b, 0, 0.3, 1046, 1046, 0.3, 4, 0.002, 2)
	_tone(b, 0.0, 0.3, 1568, 1568, 0.2, 4, 0.002, 2)
	_streams["star"] = _make(b)

	b = _buf(0.08)
	_tone(b, 0, 0.06, 1400, 1100, 0.3, 1, 0.001, 2)
	_streams["click"] = _make(b)

	b = _buf(0.5)
	_tone(b, 0, 0.4, 200, 160, 0.4, 3, 0.02, 1.0)
	_noise(b, 0, 0.3, 0.4, 0.15, 1.5)
	_streams["roar"] = _make(b)

	b = _buf(0.3)
	_noise(b, 0, 0.25, 0.6, 0.6, 1.5, 0.2)
	_tone(b, 0, 0.2, 400, 120, 0.3, 3)
	_streams["slash"] = _make(b)

	# ---- camadas novas (juice) ----
	b = _buf(0.12)
	_tone(b, 0, 0.1, 760, 430, 0.45, 4, 0.001, 2.2)
	_noise(b, 0, 0.025, 0.2, 0.9)
	_streams["pop2"] = _make(b)

	b = _buf(0.12)
	_tone(b, 0, 0.09, 1150, 640, 0.4, 1, 0.001, 2.4)
	_tone(b, 0, 0.05, 2300, 1900, 0.08, 0)
	_streams["pop3"] = _make(b)

	b = _buf(0.35)
	_tone(b, 0, 0.32, 90, 36, 1.0, 0, 0.001, 2.2)
	_noise(b, 0, 0.08, 0.5, 0.25, 2.0, 0.05)
	_streams["thud"] = _make(b)

	b = _buf(0.1)
	_noise(b, 0, 0.04, 0.6, 0.95, 1.5)
	_tone(b, 0, 0.06, 2600, 1500, 0.25, 3, 0.001, 2.5)
	_streams["tick"] = _make(b)

	b = _buf(0.6)
	_tone(b, 0, 0.5, 1760, 1760, 0.3, 0, 0.001, 2.2)
	_tone(b, 0, 0.45, 2637, 2637, 0.2, 0, 0.001, 2.6)
	_tone(b, 0.0, 0.3, 120, 45, 0.7, 0, 0.001, 2.0)
	_noise(b, 0, 0.08, 0.45, 0.7, 2.0, 0.1)
	_streams["crit"] = _make(b)

	b = _buf(1.0)
	_tone(b, 0, 0.8, 70, 28, 1.0, 0, 0.001, 1.4)
	_noise(b, 0, 0.5, 0.7, 0.55, 1.6, 0.03)
	for k in 4:
		_tone(b, 0.08 + k * 0.07, 0.5, 1046.5 * pow(1.26, k), 1046.5 * pow(1.26, k), 0.13, 4, 0.002, 2.5)
	_streams["overkill"] = _make(b)

	b = _buf(0.5)
	for k in 9:
		_tone(b, k * 0.025, 0.25, 2200 + randf() * 2400, 1800 + randf() * 1200, 0.12, 0, 0.001, 3.0)
	_noise(b, 0, 0.3, 0.5, 0.95, 2.2)
	_tone(b, 0, 0.2, 600, 300, 0.3, 1, 0.001, 2.0)
	_streams["shield_break"] = _make(b)

	b = _buf(0.5)
	_tone(b, 0, 0.16, 110, 70, 0.8, 0, 0.002, 1.8)
	_tone(b, 0.2, 0.2, 130, 70, 0.9, 0, 0.002, 1.8)
	_noise(b, 0.2, 0.08, 0.3, 0.3, 2.0)
	_streams["intent"] = _make(b)

	b = _buf(0.3)
	_noise(b, 0, 0.28, 0.6, 0.05, 0.8, 0.6)
	_tone(b, 0, 0.26, 220, 700, 0.08, 3, 0.1, 1.0)
	_streams["whoosh"] = _make(b)

	b = _buf(0.6)
	_tone(b, 0, 0.55, 300, 1600, 0.25, 3, 0.2, 0.4)
	_tone(b, 0, 0.55, 450, 2400, 0.12, 0, 0.2, 0.4)
	_noise(b, 0, 0.55, 0.25, 0.05, 0.3, 0.6)
	_streams["fuse"] = _make(b)

	b = _buf(0.4)
	_tone(b, 0, 0.38, 2400, 700, 0.18, 0, 0.01, 0.8)
	_noise(b, 0, 0.35, 0.25, 0.2, 1.0, 0.7)
	_streams["fall"] = _make(b)

	b = _buf(0.9)
	_tone(b, 0, 0.8, 62, 40, 0.9, 0, 0.004, 1.2)
	_noise(b, 0, 0.6, 0.3, 0.08, 1.5, 0.02)
	_streams["drum"] = _make(b)

	b = _buf(0.8)
	for k in 3:
		_tone(b, k * 0.03, 0.7, [2093.0, 2637.0, 3136.0][k], [2093.0, 2637.0, 3136.0][k], 0.14, 0, 0.002, 2.0)
	_streams["chime"] = _make(b)

	b = _buf(0.18)
	_tone(b, 0, 0.15, 180, 120, 0.4, 0, 0.001, 2.0)
	_noise(b, 0, 0.05, 0.2, 0.4, 2.0)
	_streams["land"] = _make(b)

	b = _buf(1.6)
	var win_notes := [523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5]
	for k in win_notes.size():
		_tone(b, k * 0.11, 0.6 if k < win_notes.size() - 1 else 1.0, win_notes[k], win_notes[k], 0.25, 4, 0.003, 2.0)
	_streams["win"] = _make(b)

	b = _buf(1.4)
	var lose_notes := [392.0, 349.2, 311.1, 261.6]
	for k in lose_notes.size():
		_tone(b, k * 0.25, 0.6, lose_notes[k], lose_notes[k] * 0.98, 0.25, 1, 0.01, 1.5)
	_streams["lose"] = _make(b)

	b = _buf(0.9)
	for k in 6:
		_tone(b, k * 0.07, 0.5, 659.25 * pow(1.1225, k), 659.25 * pow(1.1225, k), 0.2, 4, 0.002, 2.0)
	_streams["upgrade"] = _make(b)

	b = _buf(0.6)
	_tone(b, 0, 0.55, 1046.5, 1046.5, 0.25, 4, 0.002, 2)
	_tone(b, 0, 0.55, 1318.5, 1318.5, 0.2, 4, 0.002, 2)
	_tone(b, 0, 0.55, 1568.0, 1568.0, 0.2, 4, 0.002, 2)
	_tone(b, 0.12, 0.45, 2093.0, 2093.0, 0.15, 0, 0.002, 2)
	_streams["fanfare"] = _make(b)


# ---------------- música (gerada em segundo plano) ----------------

func _build_music_thread() -> void:
	var calm := _compose([[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [261.63, 329.63, 392.0], [196.0, 246.94, 293.66]], 84.0, false)
	if _fechando:
		return
	var battle := _compose([[220.0, 261.63, 329.63], [196.0, 246.94, 293.66], [174.61, 220.0, 261.63], [164.81, 207.65, 246.94]], 112.0, true)
	if not _fechando:
		call_deferred("_music_ready", calm, battle)


func _compose(chords: Array, bpm: float, drums: bool) -> PackedFloat32Array:
	var beat := 60.0 / bpm
	var bar := beat * 4.0
	var total := bar * chords.size() * 2
	var b := _buf(total)
	for rep in 2:
		for ci in chords.size():
			if _fechando:
				return b
			var ch: Array = chords[ci]
			var t0: float = (rep * chords.size() + ci) * bar
			for f in ch:
				_tone(b, t0, bar + 0.05, f, f, 0.05, 0, 0.35, 0.6)
			_tone(b, t0, bar * 0.9, ch[0] * 0.5, ch[0] * 0.5, 0.11, 1, 0.02, 0.8)
			var pattern := [0, 1, 2, 1, 0, 2, 1, 2] if rep == 0 else [2, 1, 0, 1, 2, 0, 1, 0]
			for k in 8:
				var nf: float = ch[pattern[k]] * (2.0 if k % 4 != 3 else 4.0)
				_tone(b, t0 + k * beat * 0.5, beat * 0.9, nf, nf, 0.07, 4, 0.003, 2.6)
			if drums:
				for k in 4:
					_tone(b, t0 + k * beat, 0.16, 120, 50, 0.18, 0, 0.001, 2.0)
					_noise(b, t0 + k * beat + beat * 0.5, 0.05, 0.06, 0.95, 2.0)
	return b


func _music_ready(calm: PackedFloat32Array, battle: PackedFloat32Array) -> void:
	if _music_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1
	_music_streams["calm"] = _make(calm, true)
	_music_streams["battle"] = _make(battle, true)
	if _wanted_music != "":
		play_music(_wanted_music)
