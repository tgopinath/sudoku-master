extends Node
## Sound effects synthesised at startup (no audio files to license) plus
## haptic feedback. All original — soft sine/triangle tones with envelopes.

const RATE := 44100
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	_streams["tap"] = _tone([[880.0, 0.035]], 0.18, "sine")
	_streams["select"] = _tone([[660.0, 0.03]], 0.10, "sine")
	_streams["place"] = _tone([[523.25, 0.06], [784.0, 0.07]], 0.22, "tri")
	_streams["note"] = _tone([[1046.5, 0.04]], 0.10, "sine")
	_streams["erase"] = _tone([[440.0, 0.05], [330.0, 0.06]], 0.16, "tri")
	_streams["error"] = _tone([[196.0, 0.09], [174.6, 0.14]], 0.25, "square")
	_streams["unit"] = _tone([[659.25, 0.06], [880.0, 0.06], [1318.5, 0.1]], 0.2, "sine")
	_streams["hint"] = _tone([[987.8, 0.06], [1318.5, 0.12]], 0.2, "sine")
	_streams["win"] = _tone([[523.25, 0.1], [659.25, 0.1], [784.0, 0.1], [1046.5, 0.32]], 0.26, "tri")
	_streams["lose"] = _tone([[392.0, 0.14], [329.6, 0.14], [261.6, 0.3]], 0.22, "tri")
	_streams["oops"] = _tone([[440.0, 0.06], [392.0, 0.09]], 0.14, "sine")   # gentle, for Kids mode
	_streams["star"] = _tone([[1046.5, 0.05], [1568.0, 0.12]], 0.18, "sine")
	_streams["reward"] = _tone([[784.0, 0.07], [987.8, 0.07], [1174.7, 0.07], [1568.0, 0.2]], 0.2, "sine")
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(name: String) -> void:
	if not Settings.get_value("sound") or not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.play()


func buzz(ms := 18) -> void:
	if Settings.get_value("haptics") and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _tone(notes: Array, vol: float, wave: String) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	for n in notes:
		var freq: float = n[0]
		var dur: float = n[1]
		var count := int(dur * RATE)
		for i in count:
			var t := float(i) / RATE
			var ph := fmod(t * freq, 1.0)
			var s := 0.0
			match wave:
				"sine": s = sin(TAU * ph)
				"tri": s = 4.0 * absf(ph - 0.5) - 1.0
				"square": s = (1.0 if ph < 0.5 else -1.0) * 0.45
			# Attack 4ms, exponential release — avoids clicks.
			var env := minf(1.0, t / 0.004) * exp(-3.5 * t / dur)
			var v := int(clampf(s * env * vol, -1.0, 1.0) * 32767.0)
			bytes.append(v & 0xFF)
			bytes.append((v >> 8) & 0xFF)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w
