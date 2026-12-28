extends Node
## Music with a Karen/Reality crossfade, plus a small pool of SFX players.

const MUSIC_DB := -8.0
const SILENT_DB := -60.0

var _karen: AudioStreamPlayer
var _reality: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _streams := {}
var _fade: Tween
var _track: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_karen = _make_music("res://assets/audio/music_karen.wav")
	_reality = _make_music("res://assets/audio/music_reality.wav")
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx.append(p)
	_track = AudioStreamPlayer.new()
	_track.volume_db = MUSIC_DB + 2.0
	add_child(_track)


## A one-off track (the Pile-On beat) in place of the looping music.
func play_track(name: String) -> void:
	stop_music()
	_track.stream = load("res://assets/audio/%s.wav" % name)
	_track.play()


func stop_track() -> void:
	_track.stop()


func _make_music(path: String) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.get_length() * stream.mix_rate
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = SILENT_DB
	add_child(p)
	return p


func start_music() -> void:
	if not _karen.playing:
		_karen.play()
		_reality.play()
	set_reality(GameState.lens_on, 0.6)


func stop_music() -> void:
	_karen.stop()
	_reality.stop()


## Crossfades between the two in-sync loops.
func set_reality(on: bool, seconds := 0.5) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(_karen, "volume_db", SILENT_DB if on else MUSIC_DB, seconds)
	_fade.tween_property(_reality, "volume_db", MUSIC_DB if on else SILENT_DB, seconds)


func play(name: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not _streams.has(name):
		var path := "res://assets/audio/%s.wav" % name
		if not ResourceLoader.exists(path):
			push_warning("Missing sfx %s" % name)
			return
		_streams[name] = load(path)
	for p in _sfx:
		if not p.playing:
			p.stream = _streams[name]
			p.pitch_scale = pitch
			p.volume_db = volume_db
			p.play()
			return
