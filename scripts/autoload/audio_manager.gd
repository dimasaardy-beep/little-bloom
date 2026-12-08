extends Node

## Centralized Audio Manager for Little Bloom.
## Manages background music (BGM) with smooth cross-fading and non-overlapping transitions,
## pooled sound effect (SFX) playback, volume controls, and procedural audio synthesis.

signal music_started(track_name: String)
signal music_stopped()
signal volume_changed(music_volume: float, sfx_volume: float)

const SFX_POOL_SIZE := 8
const SAMPLE_RATE := 22050

# Volume settings (0.0 to 1.0)
var music_volume: float = 0.8:
	set(v):
		music_volume = clampf(v, 0.0, 1.0)
		_update_music_volume()
		volume_changed.emit(music_volume, sfx_volume)

var sfx_volume: float = 0.9:
	set(v):
		sfx_volume = clampf(v, 0.0, 1.0)
		_update_sfx_volume()
		volume_changed.emit(music_volume, sfx_volume)

var is_muted: bool = false:
	set(v):
		is_muted = v
		_update_music_volume()
		_update_sfx_volume()

# Internal players
var _music_player_a: AudioStreamPlayer
var _music_player_b: AudioStreamPlayer
var _active_music_player: AudioStreamPlayer
var _current_track_name: String = ""
var _music_tween: Tween

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

# Cache for audio streams
var _music_streams: Dictionary = {}
var _sfx_streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_players()
	_initialize_audio_assets()


func _setup_players() -> void:
	# Dual players for music crossfading
	_music_player_a = AudioStreamPlayer.new()
	_music_player_a.name = "MusicPlayerA"
	add_child(_music_player_a)

	_music_player_b = AudioStreamPlayer.new()
	_music_player_b.name = "MusicPlayerB"
	add_child(_music_player_b)

	_active_music_player = _music_player_a

	# SFX pool
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		add_child(p)
		_sfx_players.append(p)

	_update_music_volume()
	_update_sfx_volume()


func _update_music_volume() -> void:
	var vol_db := -80.0 if (is_muted or music_volume <= 0.001) else linear_to_db(music_volume)
	if _active_music_player and _active_music_player.playing:
		_active_music_player.volume_db = vol_db


func _update_sfx_volume() -> void:
	var vol_db := -80.0 if (is_muted or sfx_volume <= 0.001) else linear_to_db(sfx_volume)
	for p in _sfx_players:
		if not p.playing:
			p.volume_db = vol_db


# ==============================================================================
# MUSIC CONTROLS
# ==============================================================================

## Plays background music by track key ("sunny_meadow", "whispering_woods", "flower_shop").
## Ensures music does NOT stack or restart if already playing.
func play_music(track_name: String, fade_duration: float = 0.6) -> void:
	var clean_name := track_name.to_lower().strip_edges()
	if clean_name.is_empty():
		return

	# Prevent duplicate stacking if the same track is already playing
	if clean_name == _current_track_name and _active_music_player.playing:
		return

	var stream = get_music_stream(clean_name)
	if not stream:
		return

	_current_track_name = clean_name

	# Determine incoming and outgoing players for smooth cross-fade
	var outgoing := _active_music_player
	var incoming := _music_player_b if outgoing == _music_player_a else _music_player_a
	_active_music_player = incoming

	incoming.stream = stream
	var target_vol := -80.0 if (is_muted or music_volume <= 0.001) else linear_to_db(music_volume)
	incoming.volume_db = -80.0
	incoming.play()

	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()

	_music_tween = create_tween().set_parallel(true)
	if outgoing and outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", -80.0, fade_duration)
		_music_tween.chain().tween_callback(outgoing.stop)

	_music_tween.tween_property(incoming, "volume_db", target_vol, fade_duration)
	music_started.emit(clean_name)


## Stops current music with optional fade-out.
func stop_music(fade_duration: float = 0.5) -> void:
	_current_track_name = ""
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()

	if _active_music_player and _active_music_player.playing:
		if fade_duration > 0.0:
			_music_tween = create_tween()
			_music_tween.tween_property(_active_music_player, "volume_db", -80.0, fade_duration)
			_music_tween.tween_callback(_active_music_player.stop)
		else:
			_active_music_player.stop()

	music_stopped.emit()


func get_current_track() -> String:
	return _current_track_name


# ==============================================================================
# SOUND EFFECT CONTROLS
# ==============================================================================

## Plays a sound effect by key with optional pitch variation.
## Uses the player pool to allow multiple sounds to overlap cleanly.
func play_sfx(sfx_name: String, pitch_scale: float = 1.0) -> void:
	if is_muted or sfx_volume <= 0.001:
		return

	var stream = get_sfx_stream(sfx_name)
	if not stream:
		return

	var player = _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % SFX_POOL_SIZE

	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = linear_to_db(sfx_volume)
	player.play()


# ==============================================================================
# AUDIO ASSET ACCESS & SYNTHESIS
# ==============================================================================

func get_music_stream(name: String) -> AudioStream:
	if _music_streams.has(name):
		return _music_streams[name]

	var file_path := "res://assets/audio/music/%s.wav" % name
	if ResourceLoader.exists(file_path):
		var s := load(file_path) as AudioStream
		if s:
			_music_streams[name] = s
			return s

	return null


func get_sfx_stream(name: String) -> AudioStream:
	if _sfx_streams.has(name):
		return _sfx_streams[name]

	var file_path := "res://assets/audio/sfx/%s.wav" % name
	if ResourceLoader.exists(file_path):
		var s := load(file_path) as AudioStream
		if s:
			_sfx_streams[name] = s
			return s

	return null


func _initialize_audio_assets() -> void:
	# Ensure audio directories exist
	DirAccess.make_dir_recursive_absolute("res://assets/audio/music")
	DirAccess.make_dir_recursive_absolute("res://assets/audio/sfx")

	# Register or synthesize sound effects
	_register_sfx("collect_flower", _create_pickup_sfx())
	_register_sfx("open_inventory", _create_ui_open_sfx())
	_register_sfx("close_inventory", _create_ui_close_sfx())
	_register_sfx("open_shop", _create_shop_open_sfx())
	_register_sfx("close_shop", _create_ui_close_sfx())
	_register_sfx("sell_flower", _create_sell_sfx())
	_register_sfx("coin_gain", _create_coin_sfx())
	_register_sfx("unlock_area", _create_unlock_sfx())
	_register_sfx("door", _create_door_sfx())
	_register_sfx("button_click", _create_click_sfx())
	_register_sfx("button_hover", _create_hover_sfx())

	# Register or synthesize background music
	_register_music("sunny_meadow", _create_meadow_music())
	_register_music("whispering_woods", _create_woods_music())
	_register_music("flower_shop", _create_shop_music())


func _register_sfx(sfx_key: String, stream: AudioStreamWAV) -> void:
	if stream:
		_sfx_streams[sfx_key] = stream
		var path := "res://assets/audio/sfx/%s.wav" % sfx_key
		if not FileAccess.file_exists(path):
			_save_wav_file(path, stream)


func _register_music(music_key: String, stream: AudioStreamWAV) -> void:
	if stream:
		_music_streams[music_key] = stream
		var path := "res://assets/audio/music/%s.wav" % music_key
		if not FileAccess.file_exists(path):
			_save_wav_file(path, stream)


# ==============================================================================
# PROCEDURAL SOUND WAVE GENERATORS (Zero-license, cozy retro chiptune acoustics)
# ==============================================================================

func _create_pickup_sfx() -> AudioStreamWAV:
	# Cheerful arpeggio E5 -> G#5 -> B5 -> E6
	var notes := [659.25, 830.61, 987.77, 1318.51]
	var duration := 0.28
	var total_samples := int(SAMPLE_RATE * duration)
	var samples_per_note := int(total_samples / notes.size())
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for n_idx in range(notes.size()):
		var freq: float = notes[n_idx]
		for s in range(samples_per_note):
			var t := float(s) / SAMPLE_RATE
			var env := exp(-s * 10.0 / samples_per_note)
			var wave := (sin(TAU * freq * t) + 0.3 * sin(TAU * freq * 2.0 * t)) * env
			var val := clampi(int(wave * 18000.0), -32768, 32767)
			bytes.encode_s16(byte_idx, val)
			byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_coin_sfx() -> AudioStreamWAV:
	# Bright ringing coin ding B5 -> E6
	var duration := 0.22
	var total_samples := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for s in range(total_samples):
		var t := float(s) / SAMPLE_RATE
		var freq := 987.77 if t < 0.05 else 1318.51
		var env := exp(-t * 14.0)
		var wave := (sin(TAU * freq * t) + 0.4 * sin(TAU * freq * 3.0 * t)) * env
		var val := clampi(int(wave * 20000.0), -32768, 32767)
		bytes.encode_s16(byte_idx, val)
		byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_sell_sfx() -> AudioStreamWAV:
	# Satisfying cash register / double chime G5 -> C6 -> E6
	var notes := [783.99, 1046.50, 1318.51]
	var duration := 0.35
	var total_samples := int(SAMPLE_RATE * duration)
	var samples_per_note := int(total_samples / notes.size())
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for n_idx in range(notes.size()):
		var freq: float = notes[n_idx]
		for s in range(samples_per_note):
			var t := float(s) / SAMPLE_RATE
			var env := exp(-s * 8.0 / samples_per_note)
			var wave := (sin(TAU * freq * t) + 0.25 * sin(TAU * freq * 2.0 * t)) * env
			var val := clampi(int(wave * 19000.0), -32768, 32767)
			bytes.encode_s16(byte_idx, val)
			byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_unlock_sfx() -> AudioStreamWAV:
	# Triumphant magic chime cascade: C5 -> E5 -> G5 -> C6 -> E6
	var notes := [523.25, 659.25, 783.99, 1046.50, 1318.51]
	var duration := 0.55
	var total_samples := int(SAMPLE_RATE * duration)
	var samples_per_note := int(total_samples / notes.size())
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for n_idx in range(notes.size()):
		var freq: float = notes[n_idx]
		for s in range(samples_per_note):
			var t := float(s) / SAMPLE_RATE
			var env := exp(-s * 5.0 / samples_per_note)
			var wave := (sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.0 * t) + 0.15 * sin(TAU * freq * 4.0 * t)) * env
			var val := clampi(int(wave * 20000.0), -32768, 32767)
			bytes.encode_s16(byte_idx, val)
			byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_ui_open_sfx() -> AudioStreamWAV:
	# Soft warm upward pop/swish
	var duration := 0.12
	var total_samples := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for s in range(total_samples):
		var t := float(s) / SAMPLE_RATE
		var freq := lerpf(380.0, 720.0, t / duration)
		var env := sin(PI * (t / duration))
		var wave := sin(TAU * freq * t) * env
		var val := clampi(int(wave * 15000.0), -32768, 32767)
		bytes.encode_s16(byte_idx, val)
		byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_ui_close_sfx() -> AudioStreamWAV:
	# Soft downward pop/click
	var duration := 0.10
	var total_samples := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for s in range(total_samples):
		var t := float(s) / SAMPLE_RATE
		var freq := lerpf(680.0, 320.0, t / duration)
		var env := sin(PI * (t / duration))
		var wave := sin(TAU * freq * t) * env
		var val := clampi(int(wave * 14000.0), -32768, 32767)
		bytes.encode_s16(byte_idx, val)
		byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_shop_open_sfx() -> AudioStreamWAV:
	# Little shop bell ding
	var duration := 0.25
	var total_samples := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for s in range(total_samples):
		var t := float(s) / SAMPLE_RATE
		var freq := 1760.0 # A6
		var env := exp(-t * 12.0)
		var wave := (sin(TAU * freq * t) + 0.3 * sin(TAU * freq * 1.5 * t)) * env
		var val := clampi(int(wave * 16000.0), -32768, 32767)
		bytes.encode_s16(byte_idx, val)
		byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_door_sfx() -> AudioStreamWAV:
	# Gentle wooden latch/creak step
	var duration := 0.16
	var total_samples := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for s in range(total_samples):
		var t := float(s) / SAMPLE_RATE
		var freq := lerpf(220.0, 160.0, t / duration)
		var env := exp(-t * 16.0)
		var noise := (randf() - 0.5) * 0.2
		var wave := (sin(TAU * freq * t) + noise) * env
		var val := clampi(int(wave * 16000.0), -32768, 32767)
		bytes.encode_s16(byte_idx, val)
		byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_click_sfx() -> AudioStreamWAV:
	# Crisp subtle wooden button click
	var duration := 0.05
	var total_samples := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for s in range(total_samples):
		var t := float(s) / SAMPLE_RATE
		var freq := 880.0
		var env := exp(-t * 50.0)
		var wave := sin(TAU * freq * t) * env
		var val := clampi(int(wave * 16000.0), -32768, 32767)
		bytes.encode_s16(byte_idx, val)
		byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


func _create_hover_sfx() -> AudioStreamWAV:
	# Extremely soft subtle tick on hover
	var duration := 0.03
	var total_samples := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var byte_idx := 0
	for s in range(total_samples):
		var t := float(s) / SAMPLE_RATE
		var env := exp(-t * 90.0)
		var wave := sin(TAU * 1200.0 * t) * env
		var val := clampi(int(wave * 8000.0), -32768, 32767)
		bytes.encode_s16(byte_idx, val)
		byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	return s


# ==============================================================================
# PROCEDURAL BACKGROUND MUSIC (Looping, harmonic chords)
# ==============================================================================

func _create_meadow_music() -> AudioStreamWAV:
	# Sunny Meadow: cheerful, peaceful pastoral melody (C major: C -> G -> Am -> F)
	# 8-bar looping progression (duration ~ 12 seconds)
	var chords := [
		[261.63, 329.63, 392.00], # C
		[196.00, 246.94, 293.66], # G
		[220.00, 261.63, 329.63], # Am
		[174.61, 220.00, 261.63], # F
		[261.63, 329.63, 392.00], # C
		[196.00, 246.94, 293.66], # G
		[220.00, 261.63, 329.63], # Am
		[261.63, 329.63, 349.23], # F/C
	]
	var seconds_per_chord := 1.5
	var total_samples := int(SAMPLE_RATE * seconds_per_chord * chords.size())
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var samples_per_chord := int(SAMPLE_RATE * seconds_per_chord)
	var byte_idx := 0

	for c_idx in range(chords.size()):
		var notes: Array = chords[c_idx]
		for s in range(samples_per_chord):
			var t := float(s) / SAMPLE_RATE
			var wave := 0.0

			# Soft acoustic-like arpeggiated notes
			for i in range(notes.size()):
				var f: float = notes[i]
				var note_offset: float = i * 0.35
				var sub_t := t - note_offset
				if sub_t >= 0.0:
					var env := exp(-sub_t * 2.2)
					wave += (sin(TAU * f * sub_t) + 0.25 * sin(TAU * f * 2.0 * sub_t)) * env * 0.35

			# Warm gentle bass tone
			var bass_f: float = notes[0] * 0.5
			wave += sin(TAU * bass_f * t) * exp(-t * 1.5) * 0.3

			var val := clampi(int(wave * 14000.0), -32768, 32767)
			bytes.encode_s16(byte_idx, val)
			byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = total_samples
	return s


func _create_woods_music() -> AudioStreamWAV:
	# Whispering Woods: magical, mystical, calm ambient pad (Am -> Fmaj7 -> Em -> Dm)
	# 8-bar progression (duration ~ 14 seconds)
	var chords := [
		[220.00, 261.63, 329.63, 440.00], # Am
		[174.61, 220.00, 261.63, 329.63], # Fmaj7
		[164.81, 196.00, 246.94, 329.63], # Em
		[146.83, 174.61, 220.00, 293.66], # Dm
		[220.00, 261.63, 329.63, 440.00], # Am
		[174.61, 220.00, 261.63, 349.23], # F
		[196.00, 246.94, 293.66, 392.00], # G
		[220.00, 261.63, 329.63, 440.00], # Am
	]
	var seconds_per_chord := 1.75
	var total_samples := int(SAMPLE_RATE * seconds_per_chord * chords.size())
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var samples_per_chord := int(SAMPLE_RATE * seconds_per_chord)
	var byte_idx := 0

	for c_idx in range(chords.size()):
		var notes: Array = chords[c_idx]
		for s in range(samples_per_chord):
			var t := float(s) / SAMPLE_RATE
			var wave := 0.0

			# Soft ethereal shimmering pad with gentle detuning
			for i in range(notes.size()):
				var f: float = notes[i]
				var env := sin(PI * (t / seconds_per_chord))
				wave += (sin(TAU * f * t) + sin(TAU * (f + 0.8) * t)) * env * 0.18

			# Soft crystalline chime high tone
			var chime_f: float = notes[2] * 2.0
			var chime_env := exp(-t * 2.0)
			wave += sin(TAU * chime_f * t) * chime_env * 0.15

			var val := clampi(int(wave * 13000.0), -32768, 32767)
			bytes.encode_s16(byte_idx, val)
			byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = total_samples
	return s


func _create_shop_music() -> AudioStreamWAV:
	# Flower Shop: cozy, serene, warm shop theme (F -> G -> Em -> Am)
	var chords := [
		[174.61, 220.00, 261.63], # F
		[196.00, 246.94, 293.66], # G
		[164.81, 196.00, 246.94], # Em
		[220.00, 261.63, 329.63], # Am
		[174.61, 220.00, 261.63], # F
		[196.00, 246.94, 293.66], # G
		[261.63, 329.63, 392.00], # C
		[261.63, 329.63, 392.00], # C
	]
	var seconds_per_chord := 1.5
	var total_samples := int(SAMPLE_RATE * seconds_per_chord * chords.size())
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)

	var samples_per_chord := int(SAMPLE_RATE * seconds_per_chord)
	var byte_idx := 0

	for c_idx in range(chords.size()):
		var notes: Array = chords[c_idx]
		for s in range(samples_per_chord):
			var t := float(s) / SAMPLE_RATE
			var wave := 0.0

			# Warm lullaby-like gentle plucks
			for i in range(notes.size()):
				var f: float = notes[i]
				var env := exp(-t * 2.0)
				wave += (sin(TAU * f * t) + 0.2 * sin(TAU * f * 2.0 * t)) * env * 0.28

			# Deep warm bass
			var bass_f: float = notes[0] * 0.5
			wave += sin(TAU * bass_f * t) * exp(-t * 1.8) * 0.25

			var val := clampi(int(wave * 13500.0), -32768, 32767)
			bytes.encode_s16(byte_idx, val)
			byte_idx += 2

	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SAMPLE_RATE
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = total_samples
	return s


func _save_wav_file(path: String, stream: AudioStreamWAV) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return

	var data := stream.data
	var data_size := data.size()
	var file_size := 36 + data_size

	# RIFF header
	file.store_string("RIFF")
	file.store_32(file_size)
	file.store_string("WAVE")

	# fmt subchunk
	file.store_string("fmt ")
	file.store_32(16)           # Subchunk1Size for PCM
	file.store_16(1)            # AudioFormat 1 = PCM
	file.store_16(1)            # NumChannels = 1 (Mono)
	file.store_32(stream.mix_rate) # SampleRate
	file.store_32(stream.mix_rate * 2) # ByteRate = SampleRate * NumChannels * BitsPerSample/8
	file.store_16(2)            # BlockAlign = NumChannels * BitsPerSample/8
	file.store_16(16)           # BitsPerSample = 16

	# data subchunk
	file.store_string("data")
	file.store_32(data_size)
	file.store_buffer(data)
	file.close()
