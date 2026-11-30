class_name RetroSynthBank
extends RefCounted

const SAMPLE_RATE: int = 22050
const SFX_IDS: Array[String] = [
	"snap",
	"clear",
	"cannon",
	"slurp",
	"victory",
	"defeat",
]

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_sfx_ids() -> Array[String]:
	return SFX_IDS.duplicate()


static func get_sfx(sfx_id: String) -> AudioStream:
	if not SFX_IDS.has(sfx_id):
		return null
	if _cache.has(sfx_id):
		return _cache[sfx_id] as AudioStream

	var custom: AudioStream = _try_load_custom(sfx_id)
	if custom != null:
		_cache[sfx_id] = custom
		return custom

	var wav: AudioStreamWAV = _build_sfx(sfx_id)
	_cache[sfx_id] = wav
	return wav


static func get_bgm() -> AudioStream:
	if _cache.has("bgm_highway"):
		return _cache["bgm_highway"] as AudioStream
	var custom: AudioStream = _try_load_custom("bgm_highway")
	if custom != null:
		_cache["bgm_highway"] = custom
		return custom
	var wav: AudioStreamWAV = _build_highway_bgm()
	_cache["bgm_highway"] = wav
	return wav


static func _try_load_custom(stem: String) -> AudioStream:
	for ext: String in [".ogg", ".wav"]:
		var path: String = "res://assets/audio/%s%s" % [stem, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


static func _build_sfx(sfx_id: String) -> AudioStreamWAV:
	match sfx_id:
		"snap":
			return _make_wav(_synth_sweep(0.07, 420.0, 690.0, 0.35, 0.0), false)
		"clear":
			return _make_wav(_synth_arpeggio([523.25, 659.25, 783.99], 0.08, 0.32, 0.14), false)
		"cannon":
			return _make_wav(_synth_sweep(0.22, 165.0, 46.0, 0.55, 0.25), false)
		"slurp":
			return _make_wav(_synth_slurp(0.20), false)
		"victory":
			return _make_wav(_synth_arpeggio([523.25, 659.25, 783.99, 1046.50], 0.13, 0.36, 0.0), false)
		"defeat":
			return _make_wav(_synth_arpeggio([392.0, 311.13, 233.08], 0.15, 0.34, 0.0), false)
		_:
			return _make_wav(_synth_sweep(0.05, 440.0, 440.0, 0.2, 0.0), false)


static func _build_highway_bgm() -> AudioStreamWAV:
	# 16 eighth-note steps at 125 BPM (0.24s/step -> 3.84s seamless arcade loop)
	var step_sec: float = 0.24
	var bass_notes: Array[float] = [
		130.81, 130.81, 164.81, 196.00,
		146.83, 146.83, 174.61, 220.00,
		164.81, 164.81, 196.00, 246.94,
		196.00, 174.61, 164.81, 146.83,
	]
	var lead_notes: Array[float] = [
		523.25, 0.0, 659.25, 783.99,
		659.25, 587.33, 523.25, 0.0,
		659.25, 783.99, 880.00, 783.99,
		659.25, 587.33, 523.25, 392.00,
	]
	var samples_per_step: int = int(round(step_sec * float(SAMPLE_RATE)))
	var total: int = samples_per_step * bass_notes.size()
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(total * 2)

	for step_i: int in range(bass_notes.size()):
		var bf: float = bass_notes[step_i]
		var lf: float = lead_notes[step_i]
		for j: int in range(samples_per_step):
			var idx: int = step_i * samples_per_step + j
			var t: float = float(j) / float(SAMPLE_RATE)
			var env: float = clampf(1.0 - (float(j) / float(samples_per_step)) * 0.72, 0.0, 1.0)
			var bass: float = (1.0 if sin(TAU * bf * t) >= 0.0 else -1.0) * 0.11 * env
			var lead: float = 0.0
			if lf > 0.0:
				lead = sin(TAU * lf * t) * 0.14 * env
			_write_s16(buf, idx, clampf(bass + lead, -0.95, 0.95))

	return _make_wav(buf, true)


static func _synth_sweep(duration: float, f0: float, f1: float, amp: float, noise_mix: float) -> PackedByteArray:
	var n: int = maxi(1, int(round(duration * float(SAMPLE_RATE))))
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(n * 2)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	for i: int in range(n):
		var frac: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, frac)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - frac, 1.4)
		var tone: float = sin(phase) * (1.0 - noise_mix) + rng.randf_range(-1.0, 1.0) * noise_mix
		_write_s16(buf, i, clampf(tone * amp * env, -0.95, 0.95))
	return buf


static func _synth_arpeggio(freqs: Array[float], note_sec: float, amp: float, sizzle: float) -> PackedByteArray:
	var per_note: int = maxi(1, int(round(note_sec * float(SAMPLE_RATE))))
	var total: int = per_note * freqs.size()
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(total * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1337
	for ni: int in range(freqs.size()):
		var f: float = freqs[ni]
		for j: int in range(per_note):
			var idx: int = ni * per_note + j
			var frac: float = float(j) / float(per_note)
			var env: float = clampf(1.0 - frac * 0.85, 0.0, 1.0)
			var t: float = float(j) / float(SAMPLE_RATE)
			var wave: float = (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)) * 0.75
			if sizzle > 0.0:
				wave += rng.randf_range(-1.0, 1.0) * sizzle
			_write_s16(buf, idx, clampf(wave * amp * env, -0.95, 0.95))
	return buf


static func _synth_slurp(duration: float) -> PackedByteArray:
	var n: int = maxi(1, int(round(duration * float(SAMPLE_RATE))))
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(n * 2)
	var phase: float = 0.0
	for i: int in range(n):
		var frac: float = float(i) / float(n)
		var freq: float = 240.0 + 420.0 * sin(frac * PI) + 55.0 * sin(frac * TAU * 4.0)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = sin(frac * PI)
		_write_s16(buf, i, clampf(sin(phase) * 0.36 * env, -0.95, 0.95))
	return buf


static func _write_s16(buf: PackedByteArray, sample_idx: int, val: float) -> void:
	var s16: int = clampi(int(round(val * 32767.0)), -32768, 32767)
	var byte_pos: int = sample_idx * 2
	buf[byte_pos] = s16 & 0xFF
	buf[byte_pos + 1] = (s16 >> 8) & 0xFF


static func _make_wav(pcm_data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(pcm_data.size() / 2)
	return wav
