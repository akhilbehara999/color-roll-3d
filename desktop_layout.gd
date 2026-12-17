extends RefCounted
## Windows-only presentation. The campaign and all puzzle states stay shared.

static func enabled() -> bool:
	return OS.has_feature("windows_desktop") or OS.get_cmdline_user_args().has("--desktop-layout")

static func configure(window: Window) -> void:
	if not enabled() or window.has_meta("landscape_configured"): return
	window.set_meta("landscape_configured",true)
	window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	if DisplayServer.get_name()=="headless": return
	window.min_size=Vector2i(640,420)
	if OS.get_cmdline_user_args().has("--desktop-layout"): return
	var usable:=DisplayServer.screen_get_usable_rect()
	var height:=mini(765,roundi(float(usable.size.y)*.86))
	window.size=Vector2i(mini(roundi(height*16./9.),roundi(usable.size.x*.90)),height)
	window.position=usable.position+(usable.size-window.size)/2

static func bounds(view: Vector2) -> Rect2:
	return Rect2((420.-view.x)*.5,0.,view.x,view.y)

static func play_area(view: Vector2, has_traps: bool) -> Rect2:
	var width:=maxf(390.,view.x-90.)
	return Rect2((420.-width)*.5,164.,width,600. if has_traps else 664.)

static func toggle_fullscreen(window: Window) -> void:
	if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode=int(window.get_meta("before_fullscreen",Window.MODE_WINDOWED))
	else:
		window.set_meta("before_fullscreen",window.mode)
		window.mode=Window.MODE_FULLSCREEN
