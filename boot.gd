extends Node
## The real Godot boot splash is handled by Project Settings before this scene appears.
## The studio stays visible while the full game loads underneath on the desktop/mobile renderer.
const DesktopLayout = preload("res://desktop_layout.gd")
const Studio = preload("res://revised_studio.gd")
const GAME_PATH := "res://main.tscn"
const SAVE_PATH := "user://color-roll-save.json"
var game: Node
var waiting_for_handoff:=true
var studio_intro: Node

func _ready() -> void:
	DesktopLayout.configure(get_window())
	var args:=OS.get_cmdline_user_args()
	var direct:=DisplayServer.get_name()=="headless" or args.has("--campaign-video") or args.has("--victory-video") or args.has("--short-screen")
	for arg in args: direct=direct or arg.begins_with("--motion-qa=") or arg.begins_with("--qa=")
	if direct:
		_open_direct.call_deferred()
		return
	var save:Variant=JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH)) if FileAccess.file_exists(SAVE_PATH) else {}
	if not save is Dictionary: save={}
	if save.get("reduced",false)==true and not args.has("--intro-video"):
		_open_direct.call_deferred(true)
		return
	var layer:=CanvasLayer.new()
	layer.layer=9
	add_child(layer)
	var intro:=Studio.new()
	studio_intro=intro
	intro.size=Vector2(420,960)
	intro.sound_on=bool(save.get("sound",true))
	intro.with_skip=not args.has("--intro-video")
	layer.add_child(intro)
	if DesktopLayout.enabled():
		get_viewport().size_changed.connect(_center_intro)
		_center_intro()
	intro.handoff.connect(_handoff)
	intro.ended.connect(_finish)
	_preload_game.call_deferred()

func _notification(what: int) -> void:
	if not is_instance_valid(game) and what in [NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST]:
		_show_exit_after_boot.call_deferred()

func _show_exit_after_boot() -> void:
	if not is_instance_valid(game): _finish()
	game.call("_show_exit_confirmation")

func _center_intro() -> void:
	if is_instance_valid(studio_intro):
		studio_intro.position.x=(get_viewport().get_visible_rect().size.x-420.)*.5

func _open_direct(suppress_intro:=false) -> void:
	var scene: PackedScene=load(GAME_PATH)
	game=scene.instantiate()
	if suppress_intro: game.set_meta("boot_owns_intro",true)
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	if suppress_intro:
		game.set("intro_active",false)
		game.call("_sync_music")
	queue_free()

func _preload_game() -> void:
	# Leave the video decoder alone during the opening roll. Use the still hold for Home's IO.
	await get_tree().create_timer(1.03).timeout
	if not waiting_for_handoff or not is_instance_valid(studio_intro): return
	var started:=ResourceLoader.load_threaded_request(GAME_PATH,"PackedScene",false)
	if started!=OK:
		push_warning("Could not start loading Home in the background.")
		return
	while waiting_for_handoff and ResourceLoader.load_threaded_get_status(GAME_PATH)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if waiting_for_handoff and is_instance_valid(studio_intro) and float(studio_intro.get("clock"))<1.90 and ResourceLoader.load_threaded_get_status(GAME_PATH)==ResourceLoader.THREAD_LOAD_LOADED:
		_mount_game()
		var home: Control=game.get("stage")
		if is_instance_valid(home):
			var motion_node:=home.get_node_or_null("HomeMotion")
			if motion_node: motion_node.hide()

func _mount_game() -> void:
	if is_instance_valid(game): return
	var scene: PackedScene
	match ResourceLoader.load_threaded_get_status(GAME_PATH):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED:
			scene=ResourceLoader.load_threaded_get(GAME_PATH)
		_: scene=load(GAME_PATH)
	game=scene.instantiate()
	game.set_meta("boot_owns_intro",true)
	get_tree().root.add_child(game)
	get_tree().current_scene=game

func _handoff() -> void:
	if not waiting_for_handoff: return
	waiting_for_handoff=false
	_mount_game()
	var home: Control=game.get("stage")
	if is_instance_valid(home):
		var motion_node:=home.get_node_or_null("HomeMotion")
		if motion_node: motion_node.show()
		home.position.y=8.
		home.create_tween().tween_property(home,"position:y",0.,.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _finish() -> void:
	_handoff()
	game.set("intro_active",false)
	game.call("_sync_music")
	queue_free()
