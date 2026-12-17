extends SceneTree

const Game = preload("res://main.tscn")
var game: Control
var proof_dir := OS.get_environment("COLOR_ROLL_HEARTS_CAPTURES")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func _shot(name: String) -> void:
	if proof_dir.is_empty() or DisplayServer.get_name()=="headless": return
	await create_timer(.37).timeout
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(proof_dir.path_join(name))==OK,"Capture "+name)

func _blocked() -> Array[int]:
	var result: Array[int]=[]
	for d in range(4):
		if game.transitions[int(game.run.pos)][d].is_empty(): result.append(d)
	return result

func _run() -> void:
	game=Game.instantiate()
	game.set_meta("boot_owns_intro",true)
	root.add_child(game)
	game.intro_active=false
	game.config.chapter_seen={"0":true}
	game.config.sound=false
	game.config.music=false
	game.config.vibration=false
	game.config.reduced=false
	game.config.hint_uses=2
	game.start_level(0)
	var original_pos:=int(game.run.pos)
	var original_mask: Vector4i=game.run.mask
	var blocked:=_blocked()
	_check(blocked.size()>=2,"Level 01 starts against at least two edges")
	if blocked.size()<2:
		quit(1)
		return
	await _shot("01-three-hearts.png")
	_check(game.heart_icons.size()==3 and game.run.hearts==3,"New run has three hearts")
	for button in game.stage.find_children("*","Button",true,false):
		_check(button.accessibility_name!="Undo" and button.text!="Undo" and button.tooltip_text!="Undo","Undo button is absent")
	_check(game.stage.has_node("Hint") and game.stage.has_node("HeartTray"),"Hint and hearts are both present")
	game.move(blocked[0])
	_check(game.run.hearts==3 and game.run.blocked_direction==blocked[0],"First hit warns only")
	game._swipe_to(Vector2(5,2))
	_check(game.run.hearts==3 and game.run.blocked_direction==blocked[0],"A short gesture does not count as another hit")
	game.move(blocked[1])
	_check(game.run.hearts==3,"Different blocked direction starts a new warning")
	game.move(blocked[1])
	_check(game.run.hearts==2 and game.run.blocked_direction==-1,"Repeated blocked direction removes one heart")
	_check(game.run.pos==original_pos and game.run.mask==original_mask and game.run.moves==0,"No puzzle movement on blocked swipe")
	await _shot("02-one-heart-lost.png")
	game.start_level(0,true)
	_check(game.run.hearts==2,"Hearts persist on Continue")
	game.move(blocked[0])
	var legal:=-1
	for d in range(4):
		if not game.transitions[int(game.run.pos)][d].is_empty():
			legal=d
			break
	_check(legal>=0,"Starting tile can move")
	if legal<0:
		quit(1)
		return
	var destination:=int(game.transitions[int(game.run.pos)][legal][-1])
	var queued_edge:=-1
	for d in range(4):
		if game.transitions[destination][d].is_empty():
			queued_edge=d
			break
	game.move(legal)
	if game.busy and queued_edge>=0: game.move(queued_edge)
	while game.busy: await process_frame
	await process_frame
	_check(game.run.moves==1 and game.run.hearts==2 and game.run.blocked_direction==-1,"Successful swipe resets warning and wall stop is harmless")
	var z:=InputEventKey.new()
	z.keycode=KEY_Z
	z.pressed=true
	game._input(z)
	_check(game.run.moves==1,"Undo shortcut does not bypass the challenge")
	var edge:=_blocked()
	_check(not edge.is_empty(),"There is a blocked direction after a move")
	if edge.is_empty():
		quit(1)
		return
	for attempt in range(4): game.move(edge[0])
	_check(game.run.hearts==0 and is_instance_valid(game.heart_fail),"Third lost heart opens failure")
	var failure: Control=game.heart_fail
	game.move(edge[0])
	_check(game.heart_fail==failure and game.run.hearts==0,"Input does not duplicate failure")
	await _shot("03-out-of-hearts.png")
	game.start_level(0,true)
	_check(game.run.hearts==0 and is_instance_valid(game.heart_fail),"Failed run remains failed on reopen")
	var retry:=game.heart_fail.find_child("RetryHearts",true,false) as Button
	retry.pressed.emit()
	_check(game.run.hearts==3 and game.run.moves==0 and not is_instance_valid(game.heart_fail),"Retry restores three hearts for free")
	print("Hearts and Undo QA: ",failures," failure(s)")
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
