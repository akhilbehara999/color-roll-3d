extends SceneTree
const Board = preload("res://board.gd")
var failures := 0
var board: Board
var crossings: Array[int] = []

func _initialize() -> void:
	run_qa.call_deferred()

func check(condition: bool, desc: String) -> void:
	if not condition:
		failures+=1
		push_error(desc)

func roll(cells: Array) -> void:
	crossings.clear()
	await board.roll_path(cells,func(i: int): crossings.append(i))

func run_qa() -> void:
	board=Board.new()
	root.add_child(board)
	board.size=Vector2(394,592)
	var cells: Array=[[1,1],[2,1],[3,1],[3,0],[3,2],[2,2]]
	board.build(cells,[4],0,Vector4i(1,0,0,0),false)
	check(board._has_coat(Vector4i(0,0,0,1<<18),108),"fourth lane cannot represent tile 109")
	check(not board._has_coat(Vector4i(0,0,0,1<<18),107),"fourth lane did not isolate its bit")
	check(board._has_coat(Vector3i(0,0,1<<4),64) and board._has_coat(1<<61,61),"legacy coat lane regressions")

	for name: String in ["pearl","kai","nova","pip","bolt","moss"]:
		board.place(cells[0])
		board.set_character_facing(Vector2.DOWN)
		board.set_character(name)
		check(board.character_id==name,"character name not selected: "+name)
		check(board.ball.visible==(name=="pearl"),"Pearl visible alongside other runner, or missing")
		check(is_instance_valid(board.runner)==(name!="pearl"),"runner presence did not match selection")
		await roll([cells[1],cells[2]])
		check(crossings==[0,1] and board.ball.position.is_equal_approx(board.point(cells[2],board.BALL_Y)),"long east route changed under "+name)
		check(board.get_character_facing().is_equal_approx(Vector2.RIGHT),"east did not face right")
		await roll([cells[3]])
		check(crossings==[0] and board.get_character_facing().is_equal_approx(Vector2.UP),"north changed path or facing")
		await roll([cells[2],cells[4]])
		check(crossings==[0,1] and board.get_character_facing().is_equal_approx(Vector2.DOWN),"south reversal changed path or facing")
		await roll([cells[5]])
		check(crossings==[0] and board.get_character_facing().is_equal_approx(Vector2.LEFT),"west changed path or facing")
		var resting:=board.ball.position
		await roll([])
		check(crossings.is_empty() and board.ball.position.is_equal_approx(resting) and board.get_character_facing().is_equal_approx(Vector2.LEFT),"blocked route changed facing or position")
		await board.roll(cells[4],.16)
		check(board.ball.position.is_equal_approx(board.point(cells[4],board.BALL_Y)) and board.get_character_facing().is_equal_approx(Vector2.LEFT),"Undo did not reverse travel while retaining pre-restore facing")
		board.set_character_facing(Vector2.DOWN)
		if is_instance_valid(board.runner):
			check(board.runner.position.is_equal_approx(board.point(cells[4],board.SHADOW_Y)),"runner's feet were not at the tile center")
			check(not board._speck_meshes.any(func(m): return m.visible),"Undo left stray shoe specks")
		board.character_victory()

	board.reduced=true
	board.place(cells[0])
	await roll([cells[1]])
	check(board.get_character_facing().is_equal_approx(Vector2.RIGHT) and board.ball.position.is_equal_approx(board.point(cells[1],board.BALL_Y)),"reduced mode failed exact placement")
	board.hide()
	check(board.sv.render_target_update_mode==SubViewport.UPDATE_DISABLED and not board.is_processing(),"hidden render still ticking")
	board.show()

	var big: Array=[]
	for row in range(16):
		for col in range(10):
			if row==0 or row==15 or col==0 or col==9 or big.size()<93: big.append([col,row])
	while big.size()>109: big.remove_at(22)
	board.size=Vector2(365,480)
	board.build(big,[108],108,Vector4i(0,0,0,1<<18),false,"game",[],Color("#0089f5"),false,"bolt")
	check(big.size()==109 and float(board.mats[-1].get_shader_parameter("filled"))==1.,"cannot build and coat a 109-tile tray")
	for cell in big:
		for dy in [.22,1.37]:
			var px:=board.camera.unproject_position(board.point(cell,dy))
			check(px.x>0. and px.x<float(board.sv.size.x) and px.y>0. and px.y<float(board.sv.size.y),"actor clipped in largest-board camera fit")
	check(not board.ball.visible and is_instance_valid(board.runner),"largest board requested runner missing")
	board.set_character("unknown")
	check(board.character_id=="pearl" and board.ball.visible,"unknown selection did not fall back to Pearl")
	if failures==0:
		print("PASS: 6 avatars, exact stops and Undo, blocked and reduced motion, facing, 109 tiles and short-board camera")
	quit(failures)
