extends SceneTree
const Scene = preload("res://main.tscn")
const Layout = preload("res://desktop_layout.gd")
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	if not ok:
		errors+=1
		push_error(detail)

func _frames(count: int) -> void:
	for i in count: await process_frame

func _run() -> void:
	if not Layout.enabled():
		push_error("Run with -- --desktop-layout")
		quit(1)
		return
	root.size=Vector2i(1280,720)
	var game = Scene.instantiate()
	game.set_meta("boot_owns_intro",true)
	root.add_child(game)
	game.intro_active=false
	game.config.reduced=true
	game.config.sound=false
	game.config.music=false
	game.config.chapter_seen={"0":true}
	game.start_level(0)
	await _frames(4)
	var view:=root.get_visible_rect().size
	_check(view.x>=1300. and is_equal_approx(view.y,960.),"Landscape canvas expands logically: "+str(view))
	_check(game.desktop_backdrop.size.x>=1300.,"Full-width background")
	_check(game.board_view.size.x>=1300. and game.board_view.size.y==664.,"Live board uses landscape fit")
	_check(game.desktop_back.get_global_rect().position.x>=0. and game.desktop_pause.get_global_rect().end.x<=view.x,"Window corner buttons are on-screen")

	var arrow:=InputEventKey.new()
	arrow.keycode=KEY_RIGHT
	arrow.pressed=true
	game._input(arrow)
	await _frames(3)
	_check(int(game.run.moves)==1,"Keyboard moves the board")
	var start: Vector2=game.board_view.get_global_rect().get_center()
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	mouse.position=start
	game._input(mouse)
	mouse.pressed=false
	mouse.position=start+Vector2.DOWN*60.
	game._input(mouse)
	await _frames(3)
	_check(int(game.run.moves)==2,"Mouse drag moves the board")
	var pos:=int(game.run.pos)
	var coat: Vector4i=game.run.mask
	var instance: int=game.board_view.get_instance_id()
	game.pause_game()
	_check(is_instance_valid(game.layer) and game.desktop_shades[0].size.x==view.x,"Pause shade covers desktop")
	root.size=Vector2i(900,690)
	await _frames(5)
	_check(game.desktop_shades[0].size.x==root.get_visible_rect().size.x,"Pause shade refits on resize")
	_check(game.board_view.get_instance_id()==instance and game.run.pos==pos and game.run.mask==coat and game.run.moves==2,"Resize preserves the live puzzle")
	game.resume_game()

	var min_width:=10000.
	var angle:=atan2(5.2,11.68)
	for logical in [Vector2(960,960),Vector2(1280,960),Vector2(1706.67,960),Vector2(2240,960)]:
		for level in game.levels:
			var x:=Vector2(INF,-INF)
			var y:=Vector2(INF,-INF)
			for cell in level.cells:
				x=Vector2(minf(x.x,cell[0]),maxf(x.y,cell[0]))
				y=Vector2(minf(y.x,cell[1]),maxf(y.y,cell[1]))
			var w:=x.y-x.x+1.202
			var h:=(y.y-y.x+1.202)*cos(angle)+.86*sin(angle)
			var rect:=Layout.play_area(logical,not level.get("traps",[]).is_empty())
			var span:=maxf(w*rect.size.y/(rect.size.x-34.),h/.94)
			_check(w*rect.size.y/span<rect.size.x and h*rect.size.y/span<rect.size.y,"Board fit "+str(level.get("id"))+" "+str(logical))
			min_width=minf(min_width,w*rect.size.y/span)

	var captures:=OS.get_environment("COLORROLL_DESKTOP_PROOF")
	if not captures.is_empty() and DisplayServer.get_name()!="headless":
		root.size=Vector2i(1280,720)
		game.config.chapter_seen["16"]=true
		game.start_level(99)
		await _frames(6)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(captures.path_join("windows-level-100.png"))
		game.config.ownedBackgroundIds=["classic","ocean"]
		game.wallet.equip_background("ocean")
		game.start_level(99)
		await _frames(6)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(captures.path_join("windows-level-100-ocean.png"))
	print("DESKTOP LAYOUT: ",game.levels.size()," levels × 4 aspect ratios, keyboard, mouse, resize and pause; ",errors," errors.")
	quit(1 if errors else 0)
