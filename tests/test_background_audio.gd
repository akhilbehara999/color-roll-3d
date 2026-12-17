extends SceneTree

const THEMES := ["jungle", "space", "ocean", "rainbow", "india"]
const SECONDS := [80.0, 80.0, 80.0, 71.111111, 91.428571]

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var audio: Node = load("res://background_audio.gd").new()
	root.add_child(audio)
	for i in THEMES.size():
		var id: String = THEMES[i]
		assert(audio.play_theme(id, 0.0, true) == id)
		var use_bank: int = audio._active
		var stream: AudioStreamOggVorbis = audio._tracks[use_bank].stream
		assert(stream != null and stream.loop and absf(stream.get_length() - SECONDS[i]) < 0.02)
		assert(audio._air[use_bank].stream.loop)
		assert(audio.play_theme(id, 1.2, false) == id)
		assert(audio._tracks[audio._active].stream == stream)
		assert(audio._ids.count("") == 1)
		audio.victory()
		assert(audio._end.stream != null and not audio._end.stream.loop)
		audio.environmental_accent()
		assert(audio._accent.stream != null)
	audio.play_theme("jungle", 0.0)
	audio._tracks[audio._active].seek(14.0)
	await create_timer(.10).timeout
	var old_playhead: float = audio._tracks[audio._active].get_playback_position()
	assert(old_playhead >= 14.0)
	audio.play_theme("space", 0.0, true)
	await create_timer(.07).timeout
	assert(audio._tracks[audio._active].get_playback_position() >= 13.30)
	audio.play_theme("jungle", 0.0)
	await create_timer(.07).timeout
	assert(absf(audio._tracks[audio._active].get_playback_position()-old_playhead) < .22)
	for count in 20:
		assert(audio.play_theme(THEMES[count % THEMES.size()], .05, true) == THEMES[count % THEMES.size()])
		assert(audio._tracks.size() == 2 and audio._air.size() == 2 and audio.get_child_count() == 7)
		assert(audio.play_theme("classic", .05) == "classic")
		await process_frame
	assert(audio.play_theme("jungle", 1.2) == "jungle")
	await create_timer(.025).timeout
	audio.set_focused(false)
	assert(audio._tracks[audio._active].stream_paused and not audio._accent.playing)
	audio.set_focused(true)
	assert(audio._ids.count("") == 1 and not audio._tracks[audio._active].stream_paused)
	audio.configure(false, true, false)
	assert(audio._tracks[audio._active].stream_paused and not audio._air[audio._active].stream_paused)
	audio.configure(true, false, false)
	assert(not audio._tracks[audio._active].stream_paused and audio._air[audio._active].stream_paused)
	audio.victory()
	assert(audio._end.stream == null)
	assert(audio.play_theme("not-a-skin", 0.0) == "classic" and audio._ids.count("") == 2)
	audio.queue_free()
	await create_timer(.30).timeout
	print("Background audio passed: five intact loops, preview/equip and audition-cancel playhead continuity, 20 rapid preview cycles, independent mute, focus/resume and fallback.")
	quit()
