extends Node
## Процедурный звук: все эффекты и музыка синтезируются в коде (без внешних файлов).
## Звуки генерируются лениво при первом использовании; prewarm() прогревает кэш заранее.

const R := 16000

var _cache := {}
var _players_2d: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _music_name := ""
var _pool_idx := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players_2d.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)


func prewarm(names: Array) -> void:
	for n in names:
		_get(str(n))


func play(sound: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _get(sound)
	if s == null:
		return
	var p := _players_2d[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players_2d.size()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func play3d(sound: String, parent: Node, pos: Vector3, vol_db: float = 0.0, pitch: float = 1.0, max_dist: float = 70.0) -> void:
	var s := _get(sound)
	if s == null or parent == null or not is_instance_valid(parent):
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.max_distance = max_dist
	p.unit_size = 8.0
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


func play_music(music: String) -> void:
	if _music_name == music and _music_player.playing:
		return
	_music_name = music
	var s := _get("music_" + music)
	if s == null:
		return
	_music_player.stream = s
	_music_player.volume_db = -6.0
	_music_player.play()


func stop_music() -> void:
	_music_player.stop()
	_music_name = ""


func _get(sound: String) -> AudioStreamWAV:
	if _cache.has(sound):
		return _cache[sound]
	var s := _gen(sound)
	if s != null:
		_cache[sound] = s
	return s


# ------------------------------------------------------------------ синтез

func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = R
	s.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


func _buf(dur: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(dur * R))
	return a


func _gun(dur: float, decay: float, lp: float, thump_f: float, thump_a: float, crack_a: float) -> AudioStreamWAV:
	var a := _buf(dur)
	var lps := 0.0
	for i in a.size():
		var t := float(i) / R
		var noise := randf() * 2.0 - 1.0
		lps += (noise - lps) * lp
		var env := exp(-t * decay)
		var thump := sin(TAU * thump_f * t * (1.0 - minf(t * 2.0, 0.8))) * exp(-t * decay * 0.7) * thump_a
		var crack := noise * exp(-t * decay * 3.0) * crack_a * 0.5
		a[i] = (lps * env * 1.3 + thump * 0.8 + crack) * 0.8
	return _wav(a)


func _tone(dur: float, freq: float, decay: float, wave: int = 0, freq_end: float = -1.0) -> AudioStreamWAV:
	var a := _buf(dur)
	var ph := 0.0
	for i in a.size():
		var t := float(i) / R
		var f := freq if freq_end < 0.0 else lerpf(freq, freq_end, t / dur)
		ph += TAU * f / R
		var v := sin(ph)
		if wave == 1:
			v = 1.0 if sin(ph) > 0.0 else -1.0
			v *= 0.5
		elif wave == 2:
			v = (fmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.6
		a[i] = v * exp(-t * decay) * 0.6
	return _wav(a)


func _seq(notes: Array, note_len: float, decay: float, wave: int = 0) -> AudioStreamWAV:
	var total := note_len * notes.size() + 0.25
	var a := _buf(total)
	for ni in notes.size():
		var start := int(ni * note_len * R)
		var f: float = notes[ni]
		var ph := 0.0
		var n := int(0.35 * R)
		for j in n:
			if start + j >= a.size():
				break
			var t := float(j) / R
			ph += TAU * f / R
			var v := sin(ph)
			if wave == 1:
				v = (1.0 if v > 0.0 else -1.0) * 0.4
			a[start + j] += v * exp(-t * decay) * 0.45
	return _wav(a)


func _noise_env(dur: float, decay: float, lp: float, amp: float = 1.0, attack: float = 0.0) -> AudioStreamWAV:
	var a := _buf(dur)
	var lps := 0.0
	for i in a.size():
		var t := float(i) / R
		lps += ((randf() * 2.0 - 1.0) - lps) * lp
		var env := exp(-t * decay)
		if attack > 0.0:
			env *= minf(t / attack, 1.0)
		a[i] = lps * env * amp
	return _wav(a)


func _gen(sound: String) -> AudioStreamWAV:
	match sound:
		"ak47":
			return _gun(0.34, 13.0, 0.38, 95.0, 0.9, 1.0)
		"m4a1s":
			return _gun(0.22, 20.0, 0.14, 120.0, 0.5, 0.35)
		"awp":
			return _gun(0.95, 5.0, 0.22, 70.0, 1.2, 1.1)
		"deagle":
			return _gun(0.5, 9.0, 0.3, 80.0, 1.1, 1.0)
		"p9":
			return _gun(0.2, 22.0, 0.5, 150.0, 0.6, 0.9)
		"knife":
			return _noise_env(0.24, 9.0, 0.32, 0.9, 0.06)
		"empty":
			return _noise_env(0.06, 120.0, 0.7, 0.8)
		"reload":
			var a := _buf(0.36)
			for i in a.size():
				var t := float(i) / R
				var v := 0.0
				if t < 0.05:
					v += sin(TAU * 700.0 * t) * exp(-t * 80.0)
				if t > 0.16 and t < 0.3:
					var u := t - 0.16
					v += sin(TAU * 1100.0 * u) * exp(-u * 90.0) + (randf() * 2.0 - 1.0) * exp(-u * 150.0) * 0.4
				a[i] = v * 0.7
			return _wav(a)
		"step":
			var a := _buf(0.1)
			var lps := 0.0
			for i in a.size():
				var t := float(i) / R
				lps += ((randf() * 2.0 - 1.0) - lps) * 0.12
				a[i] = (lps * 1.6 + sin(TAU * 70.0 * t) * 0.5) * exp(-t * 38.0)
			return _wav(a)
		"hit":
			return _tone(0.12, 160.0, 35.0, 0, 70.0)
		"headshot":
			var a := _buf(0.3)
			for i in a.size():
				var t := float(i) / R
				a[i] = (sin(TAU * 1900.0 * t) + sin(TAU * 2850.0 * t) * 0.6) * exp(-t * 16.0) * 0.45
			return _wav(a)
		"kill":
			return _seq([660.0, 990.0], 0.09, 11.0)
		"buy":
			return _seq([1320.0, 1760.0], 0.07, 14.0)
		"ui_click":
			return _tone(0.08, 880.0, 40.0)
		"ui_hover":
			return _tone(0.04, 620.0, 70.0)
		"ui_back":
			return _tone(0.1, 520.0, 30.0, 0, 380.0)
		"beep":
			return _tone(0.09, 1250.0, 22.0)
		"plant":
			return _seq([880.0, 880.0, 1320.0], 0.11, 9.0, 1)
		"defused":
			return _seq([523.0, 659.0, 784.0, 1046.0], 0.09, 8.0)
		"explosion":
			var a := _buf(2.2)
			var lps := 0.0
			for i in a.size():
				var t := float(i) / R
				lps += ((randf() * 2.0 - 1.0) - lps) * 0.05
				a[i] = (lps * 2.4 * exp(-t * 2.0) + sin(TAU * 42.0 * t) * exp(-t * 1.6) * 0.9) * minf(t / 0.01, 1.0) * 0.8
			return _wav(a)
		"round_start":
			return _seq([330.0, 330.0, 494.0], 0.16, 5.0, 2)
		"win":
			return _seq([523.0, 659.0, 784.0, 1046.0], 0.13, 5.0)
		"lose":
			return _seq([392.0, 330.0, 262.0, 196.0], 0.17, 5.0, 2)
		"hurt":
			var a := _buf(0.18)
			var lps := 0.0
			for i in a.size():
				var t := float(i) / R
				lps += ((randf() * 2.0 - 1.0) - lps) * 0.15
				a[i] = (lps * 0.9 + sin(TAU * 130.0 * t) * 0.5) * exp(-t * 18.0)
			return _wav(a)
		"death":
			return _tone(0.5, 220.0, 6.0, 2, 70.0)
		"draw":
			return _noise_env(0.1, 40.0, 0.5, 0.7)
		"swap":
			return _seq([500.0, 700.0], 0.05, 30.0, 1)
		"music_menu":
			return _music_menu()
		"music_match":
			return _music_match()
	return null


func _music_menu() -> AudioStreamWAV:
	var bpm := 100.0
	var step := 60.0 / bpm / 2.0
	var steps := 16
	var a := _buf(step * steps)
	var bass := [55.0, 55.0, 55.0, 65.4, 55.0, 55.0, 82.4, 73.4, 49.0, 49.0, 49.0, 58.3, 49.0, 49.0, 73.4, 65.4]
	var arp := [220.0, 329.6, 440.0, 329.6, 261.6, 392.0, 523.3, 392.0, 196.0, 293.7, 392.0, 293.7, 233.1, 349.2, 466.2, 349.2]
	for s in steps:
		var start := int(s * step * R)
		var n := int(step * R)
		for j in n:
			var i := start + j
			if i >= a.size():
				break
			var t := float(j) / R
			var v := 0.0
			var bf: float = bass[s]
			var bph := fmod(bf * t, 1.0)
			v += (bph * 2.0 - 1.0) * 0.28 * exp(-t * 3.0)
			var af: float = arp[s]
			v += sin(TAU * af * t) * 0.16 * exp(-t * 7.0)
			v += (1.0 if sin(TAU * af * 2.0 * t) > 0.0 else -1.0) * 0.04 * exp(-t * 14.0)
			if s % 4 == 0:
				v += sin(TAU * (120.0 * exp(-t * 18.0) + 40.0) * t) * 0.6 * exp(-t * 11.0)
			if s % 2 == 1:
				v += (randf() * 2.0 - 1.0) * 0.07 * exp(-t * 60.0)
			a[i] += v
	return _wav(a, true)


func _music_match() -> AudioStreamWAV:
	var step := 0.2
	var steps := 16
	var a := _buf(step * steps)
	var bass := [41.2, 41.2, 0.0, 41.2, 41.2, 0.0, 49.0, 0.0, 36.7, 36.7, 0.0, 36.7, 36.7, 0.0, 43.7, 0.0]
	for s in steps:
		var start := int(s * step * R)
		var n := int(step * R)
		for j in n:
			var i := start + j
			if i >= a.size():
				break
			var t := float(j) / R
			var v := 0.0
			var bf: float = bass[s]
			if bf > 0.0:
				v += sin(TAU * bf * t) * 0.35 * exp(-t * 4.0)
			if s % 4 == 0:
				v += sin(TAU * (100.0 * exp(-t * 20.0) + 38.0) * t) * 0.5 * exp(-t * 12.0)
			a[i] += v * 0.55
	return _wav(a, true)
