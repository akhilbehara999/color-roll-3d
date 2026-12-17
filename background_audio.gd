extends Node
## Owns two crossfade slots. AudioStreamOggVorbis decodes from compressed data on
## demand; no PCM/music buffer is uploaded to the mixer at scene entry.

const THEMES := ["jungle", "space", "ocean", "rainbow", "india"]
const BASE := "res://assets/background_audio/"
# Match measured Classic loop RMS to avoid a loudness jump when equipping.
const MUSIC_GAIN := {"jungle": 0.215, "space": 0.215, "ocean": 0.192, "rainbow": 0.180, "india": 0.153}
const AMBIENCE_GAIN := 0.10
const END_GAIN := 0.51
const ACCENT_GAIN := 0.15
const WIN_DUCK := 0.631 # -4 dB
const PREVIEW_POINT := {"jungle": 10.0, "space": 13.3333, "ocean": 10.0, "rainbow": 8.8889, "india": 11.4286}
const ACCENT_GAP := {
	"jungle": Vector2(12.0, 25.0), "space": Vector2(25.0, 45.0), "ocean": Vector2(16.0, 30.0),
	"rainbow": Vector2(20.0, 35.0), "india": Vector2(16.0, 32.0)
}

var low_memory := false

var _tracks: Array[AudioStreamPlayer] = []
var _air: Array[AudioStreamPlayer] = []
var _end: AudioStreamPlayer
var _accent: AudioStreamPlayer
var _ids: Array[String] = ["", ""]
var _preview_only: Array[bool] = [false, false]
var _resume_points: Dictionary = {}
var _levels := [0.0, 0.0]
var _wanted := "classic"
var _active := -1
var _focused := true
var _music_on := true
var _ambience_on := true
var _effects_on := true
var _duck := 1.0
var _crossfade: Tween
var _duck_fade: Tween
var _accent_timer: Timer
var _started := false
var _env_sync := false


func _ready() -> void:
	for i in 2:
		_tracks.append(_make_player("Music%d" % i))
		_air.append(_make_player("Ambience%d" % i))
	_end = _make_player("Victory")
	_accent = _make_player("Accent")
	_end.finished.connect(_release_cue.bind(_end))
	_accent.finished.connect(_release_cue.bind(_accent))
	_accent_timer = Timer.new()
	_accent_timer.one_shot = true
	_accent_timer.timeout.connect(environmental_accent)
	add_child(_accent_timer)
	_started = true
	_update_mixer()


func _make_player(label: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = label
	player.volume_db = -80.0
	add_child(player)
	return player


func configure(music_on: bool, ambience_on: bool, effects_on: bool) -> void:
	var ambience_changed: bool = _ambience_on != ambience_on
	_music_on = music_on
	_ambience_on = ambience_on
	_effects_on = effects_on
	if not _started:
		return
	if not _effects_on:
		_release_cue(_end)
	if not _ambience_on:
		_release_cue(_accent)
	if ambience_changed:
		_schedule_accent()
	_update_mixer()


## Arts can call this before playback when it sends its own themed animation events.
## Without this hook, the track schedules infrequent optional ambience accents itself.
func use_environment_sync(synced: bool) -> void:
	_env_sync = synced
	if _started:
		_schedule_accent()


## Returns the resolved theme, "classic" when assets are missing. When a preview is
## equipped while playing, passing the same identifier keeps its musical position.
func play_theme(id: String, fade_seconds: float = 1.2, preview: bool = false) -> String:
	if not id in THEMES:
		id = "classic"
	if not _started:
		return "classic"
	if id == _wanted:
		if _active >= 0 and not preview:
			_preview_only[_active] = false # Equipping an audition promotes its live playback.
		return _wanted
	var music: AudioStreamOggVorbis
	var ambience: AudioStreamOggVorbis
	# Check requirements without loading a third set. The old nonactive bank is
	# always released before deserializing a new long compressed stream.
	if id in THEMES and not (ResourceLoader.exists(_path(id, "music")) and ResourceLoader.exists(_path(id, "air"))):
		id = "classic"
	if id == _wanted:
		return _wanted
	if _crossfade and _crossfade.is_running():
		_crossfade.kill()
	# Smaller Android devices fade in the new theme after releasing the old one.
	if low_memory:
		for bank in 2:
			if _ids[bank]!=id: _release_bank(bank)
	var existing: int = _ids.find(id)
	var incoming: int = existing
	if existing == -1:
		incoming = (1 - _active) if _active >= 0 else (0 if _levels[0] <= _levels[1] else 1)
		_release_bank(incoming)
	_release_cue(_end)
	_release_cue(_accent)
	_reset_duck()
	if id in THEMES:
		if existing < 0:
			music = _load(id, "music")
			ambience = _load(id, "air")
			if music == null or ambience == null:
				id = "classic"
			else:
				music.loop = true
				ambience.loop = true
				_ids[incoming] = id
				_preview_only[incoming] = preview
				_tracks[incoming].stream = music
				_air[incoming].stream = ambience
				var start_at := float(PREVIEW_POINT[id]) if preview else float(_resume_points.get(id, 0.0))
				_tracks[incoming].play(start_at)
				_air[incoming].play()
		elif not preview:
			_preview_only[incoming] = false
	_wanted = id
	_active = incoming if id != "classic" else -1
	_schedule_accent()
	_update_mixer()
	var seconds := maxf(0.0, fade_seconds)
	if seconds == 0.0:
		_finish_fade()
	else:
		_crossfade = create_tween()
		_crossfade.set_parallel(true)
		_crossfade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		for i in 2:
			_crossfade.tween_method(_set_level.bind(i), float(_levels[i]), 1.0 if i == _active else 0.0, seconds)
		_crossfade.chain().tween_callback(_finish_fade)
		if not _focused:
			_crossfade.pause()
	return _wanted


func victory() -> void:
	if not _started or _active < 0 or not _focused or not _effects_on:
		return
	_release_cue(_end)
	_end.stream = _load(_wanted, "win")
	if _end.stream == null:
		return
	_end.volume_db = linear_to_db(END_GAIN)
	_end.play()
	_reset_duck(false)
	_duck_fade = create_tween()
	_duck_fade.tween_method(_set_duck, _duck, WIN_DUCK, 0.11)
	_duck_fade.tween_interval(1.00)
	_duck_fade.tween_method(_set_duck, WIN_DUCK, 1.0, 0.42)


func environmental_accent() -> void:
	if not _started or not _ambience_on or not _focused or _active < 0:
		return
	if not _accent.playing:
		_accent.stream = _load(_wanted, "accent")
		if _accent.stream:
			_accent.volume_db = linear_to_db(ACCENT_GAIN)
			_accent.play()
	_schedule_accent()


func set_focused(focused: bool) -> void:
	_focused = focused
	if not _started:
		return
	if not focused:
		# Unheard one-shots should not surprise players after switching back.
		_release_cue(_end)
		_release_cue(_accent)
		_reset_duck()
		if _crossfade:
			_crossfade.pause()
	elif _crossfade and _crossfade.is_valid():
		# Resume only the active theme; do not revive the outgoing scene/audio.
		_crossfade.kill()
		_finish_fade()
	_schedule_accent()
	_update_mixer()


func _schedule_accent() -> void:
	_accent_timer.stop()
	if not _env_sync and _focused and _ambience_on and _active >= 0 and _wanted in ACCENT_GAP:
		var gap: Vector2 = ACCENT_GAP[_wanted]
		_accent_timer.start(randf_range(gap.x, gap.y))


func _release_cue(player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null


func _path(theme: String, stem: String) -> String:
	return "%s%s-%s.ogg" % [BASE, theme, stem]


func _load(theme: String, stem: String) -> AudioStreamOggVorbis:
	var src: String = _path(theme, stem)
	if not ResourceLoader.exists(src):
		return null
	return ResourceLoader.load(src, "AudioStreamOggVorbis", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis


func _set_level(value: float, bank: int) -> void:
	_levels[bank] = value
	_update_mixer()


func _set_duck(value: float) -> void:
	_duck = value
	_update_mixer()


func _reset_duck(restore: bool = true) -> void:
	if _duck_fade:
		_duck_fade.kill()
	if restore:
		_set_duck(1.0)


func _release_bank(bank: int) -> void:
	if not _ids[bank].is_empty() and not _preview_only[bank] and _tracks[bank].playing:
		_resume_points[_ids[bank]] = _tracks[bank].get_playback_position()
	_release_cue(_tracks[bank])
	_release_cue(_air[bank])
	_ids[bank] = ""
	_preview_only[bank] = false
	_levels[bank] = 0.0


func _finish_fade() -> void:
	for i in 2:
		if i == _active:
			_levels[i] = 1.0
		else:
			_release_bank(i)
	_update_mixer()


func _update_mixer() -> void:
	for i in 2:
		var track := _tracks[i]
		var air := _air[i]
		var gain: float = MUSIC_GAIN.get(_ids[i], 0.0)
		track.volume_db = linear_to_db(maxf(0.0001, float(_levels[i]) * gain * _duck))
		air.volume_db = linear_to_db(maxf(0.0001, float(_levels[i]) * AMBIENCE_GAIN))
		track.stream_paused = not _focused or not _music_on
		air.stream_paused = not _focused or not _ambience_on
