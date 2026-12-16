extends SceneTree
const Board = preload("res://board.gd")
const RADIUS := .425
var failures := 0
var board: Board
var crossing: Array[int] = []
var in_motion := false

func _initialize() -> void:
	run_tests.call_deferred()

func expect(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures+=1

func same_rotation(a: Quaternion, b: Quaternion) -> bool:
	return absf(a.normalized().dot(b.normalized()))>.99998

func expected(from: Vector3, to: Vector3, original: Quaternion) -> Quaternion:
	var displacement:=to-from
	return (Quaternion(Vector3.UP.cross(displacement.normalized()),displacement.length()/RADIUS)*original).normalized()

func drive(path: Array, offset_to_tile: Array, direction: Vector2) -> void:
	in_motion=true
	await board.roll_path(path,func(i: int):
		crossing.append(i)
		board.wet_paint(offset_to_tile[i],direction,false))
	in_motion=false

func run_tests() -> void:
	board=Board.new()
	root.add_child(board)
	board.size=Vector2(410,580)
	var cells: Array=[[0,0],[1,0],[2,0],[3,0],[2,1],[2,-1]]
	board.build(cells,[2],1,Vector3i(2,0,0),false)
	assert(board._has_coat(Vector3i(0,0,1<<4),64))
	assert(not board._has_coat(Vector3i(0,0,1<<3),64))
	assert(board._has_coat(1<<61,61))
	assert(not board._has_coat(1,64))
	assert(not board._has_coat(Vector3i.ONE,90))
	board.set_paint_color(Color("#0089f5"))
	var pigment: Vector3=board.mats[0].get_shader_parameter("paint_tint")
	expect(pigment.z>pigment.x and board.ball.material_override.get_shader_parameter("pigment_reflection")==pigment,"paint change must reach all board materials and pearl reflection")

	board.set_paint_color(Color("#0089f5"),true)
	expect(bool(board.mats[0].get_shader_parameter("rainbow_mode")),"rainbow selection did not reach the material")
	board.set_paint_color(Color("#0089f5"))
	expect(not bool(board.mats[0].get_shader_parameter("rainbow_mode")),"unequipping rainbow left the old material")

	var original_q:=board.ball.quaternion
	var from:=board.ball.position
	var to:=board.point(cells[3],board.BALL_Y)
	drive([cells[2],cells[3]],[2,3],Vector2.RIGHT)
	var observed:=false
	var painted_when_under_ball:=false
	while in_motion:
		await process_frame
		var point:=board.ball.position
		if point.distance_to(from)>.005:
			observed=true
			expect(same_rotation(board.ball.quaternion,expected(from,point,original_q)),"east quaternion drifted during movement")
			expect(is_equal_approx(point.z,from.z),"swipe slid sideways")
			if point.x-from.x<.58:
				expect(float(board.mats[2].get_shader_parameter("filled"))==0.,"paint appeared before contact")
			if point.x-from.x>.64 and point.x-from.x<1.5 and float(board.mats[2].get_shader_parameter("filled"))>0.:
				painted_when_under_ball=true
	expect(observed and painted_when_under_ball,"paint did not follow the east contact")
	expect(crossing==[0,1],"east waypoint callbacks were duplicated or skipped")
	expect(board.ball.position.is_equal_approx(to) and same_rotation(board.ball.quaternion,expected(from,to,original_q)),"east stop pose disagrees with path length/radius")

	var orientation:=board.ball.quaternion
	var still:=board.ball.position
	await board.roll_path([],func(_i): expect(false,"blocked swipe reported contact"))
	expect(same_rotation(orientation,board.ball.quaternion) and board.ball.position==still,"blocked swipe rotated the marble")

	await board.roll(cells[1],.21)
	expect(same_rotation(board.ball.quaternion,original_q) and board.ball.position.is_equal_approx(from),"Undo failed to exactly reverse the east roll")

	for step: Array in [[2,Vector2.RIGHT],[4,Vector2.DOWN],[2,Vector2.UP],[5,Vector2.UP],[2,Vector2.DOWN],[1,Vector2.LEFT]]:
		var old:=board.ball.position
		var old_q:=board.ball.quaternion
		var id: int=step[0]
		crossing.clear()
		await drive([cells[id]],[id],step[1])
		expect(crossing==[0],"a direction duplicated or skipped its destination")
		expect(same_rotation(expected(old,board.ball.position,old_q),board.ball.quaternion),"one of the four directions did not obey distance/radius")
	expect(same_rotation(board.ball.quaternion,original_q),"exact backtracks did not cancel their rotations")
	await create_timer(.2).timeout
	expect(float(board.mats[1].get_shader_parameter("filled"))==1.,"paint never settled")

	board.reduced=true
	orientation=board.ball.quaternion
	crossing.clear()
	await drive([cells[2],cells[3]],[2,3],Vector2.RIGHT)
	expect(crossing==[0,1] and same_rotation(orientation,board.ball.quaternion),"reduced motion did not complete instantly without rotation")
	expect(float(board.mats[3].get_shader_parameter("filled"))==1.,"reduced motion did not use its static fill")
	if failures==0:
		print("PASS: four directions, contact paint, exact inverse/Undo, blocked and reduced motion")
	quit(failures)
