extends SceneTree
const ScenicView = preload("res://background_scene.gd")
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func _check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		failures += 1
func _run() -> void:
	var view := ScenicView.new()
	root.add_child(view)
	for viewport_size in [Vector2(420,960), Vector2(372,404), Vector2(360,640)]:
		view.size = viewport_size
		for theme in ["jungle","space","ocean","rainbow","india"]:
			for layout in ["game","home","preview","chapter","win"]:
				view.configure(theme,layout,false,false)
				var safe := Rect2(.06,.22,.88,.68)
				view.set_safe_rect(safe)
				_check(view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Scenery must not intercept input")
				_check(view._gradient != null and view._obstacle == safe, "Configure " + theme + "/" + layout)
				view.victory()
				_check(view._celebration >= 0., "Victory can animate")
				await process_frame
	view.configure("ocean","game",false,true)
	view.set_focused(false)
	_check(not view.is_processing(), "Animation pauses on focus loss")
	view.set_focused(true)
	_check(view.is_processing(), "Animation resumes on focus gain")
	view.configure("space","preview",true)
	var stopped := view._clock
	view.victory()
	await process_frame
	_check(not view.is_processing() and view._clock == stopped and view._celebration < 0., "Reduced motion stays static")
	view.configure("classic","game",false)
	_check(view._gradient == null and not view.is_processing(), "Classic has no override")
	view.queue_free()
	await process_frame
	print("BACKGROUND SCENE CHECKS: ", "PASS" if failures == 0 else str(failures) + " failures")
	quit(failures)
