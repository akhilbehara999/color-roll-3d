extends Control
## Plays the approved ident, then uncovers the actual live Home, never the video's mockup.
signal handoff
signal ended
const IDENT: VideoStream=preload("res://assets/ak-games-revised.ogv")
const CREAM_PLATE: Texture2D=preload("res://assets/ak-cream-background.png")
var sound_on:=true
var with_skip:=true
var handoff_sent:=false
var ended_sent:=false
var clock:=0.0
var film: VideoStreamPlayer
var plate: TextureRect

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	plate=TextureRect.new()
	plate.texture=CREAM_PLATE
	plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode=TextureRect.STRETCH_SCALE
	plate.size=size
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	film=VideoStreamPlayer.new()
	film.stream=IDENT
	film.expand=true
	film.size=size
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.volume_db=0.0 if sound_on else -80.0
	add_child(film)
	film.play()

func _process(delta: float) -> void:
	clock+=delta
	if clock>=2.70 and not handoff_sent:
		film.hide()
		film.stop()
		handoff_sent=true
		handoff.emit()
	if handoff_sent: plate.modulate.a=1.-smoothstep(2.70,3.00,clock)
	if clock>=3.00: _end()

func _input(event: InputEvent) -> void:
	if ended_sent: return
	if with_skip and ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER])):
		get_viewport().set_input_as_handled()
		_end()
	else:
		get_viewport().set_input_as_handled()

func _end() -> void:
	if ended_sent: return
	ended_sent=true
	set_process(false)
	set_process_input(false)
	if not handoff_sent:
		handoff_sent=true
		handoff.emit()
	if is_instance_valid(film): film.stop()
	hide()
	ended.emit()
	queue_free()
