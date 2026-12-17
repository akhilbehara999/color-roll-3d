extends SceneTree

const Rules = preload("res://mechanics_rules.gd")
const Puzzle = preload("res://puzzle.gd")
var errors := 0

func require(ok: bool, reason: String) -> void:
	if not ok:
		errors+=1
		push_error(reason)

func run_state(at: int = 0, turn: int = 0) -> Dictionary:
	return {"pos":at,"mask":Puzzle.initial(at),"turn":turn,"hearts":3}

func _initialize() -> void:
	var board := {"cells":[[0,0],[1,0],[0,2],[1,2]],"pads":[],"walls":[],"portals":[[1,2]]}
	var portals := Rules.prepare(board)
	var start := run_state()
	var jump := Rules.step(portals,start,1)
	require(jump.path==[1] and jump.pos==2 and jump.portal_from==1 and jump.portal_to==2,
		"Portal paints entry and exit, ends at remote tray without a teleport loop")
	require(Puzzle.contains(jump.mask,1) and Puzzle.contains(jump.mask,2) and jump.turn==1,
		"One teleport swipe paints both locations and advances one turn")
	var next := Rules.step(portals,jump,1)
	require(next.pos==3 and next.mask==portals.goal and next.portal_from==-1,
		"Leaving an exit portal doesn't teleport")
	require(start.pos==0 and start.turn==0 and start.mask==Puzzle.initial(0),
		"Previewing a swipe does not mutate the saved input")
	require(Rules.hint(portals,start)==1 and Rules.hint(portals,next)==-3,
		"Hint searches across isolated trays and recognizes completed boards")
	require(Rules.hint(portals,start,0)==-2,"Search budget exhaustion is distinguishable")
	var isolated := Rules.prepare({"cells":[[0,0],[0,2]],"pads":[],"walls":[]})
	require(Rules.hint(isolated,start)==-1,"No surviving route is distinguishable")

	for trigger in ["key","switch"]:
		var door := {"a":1,"b":2,trigger:1}
		var gates := Rules.prepare({"cells":[[0,0],[1,0],[2,0]],"pads":[],"walls":[],
			"gates":[door]})
		var unlock := Rules.step(gates,start,1)
		require(unlock.path==[1] and unlock.pos==1 and unlock.opened==[0],
			"Trigger opens its gate after the current swipe: "+trigger)
		require(Rules.gate_open(door,unlock.mask) and Rules.step(gates,unlock,1).mask==gates.goal,
			"Linked open gate is traversable on the next swipe: "+trigger)
		var locked := Rules.step(gates,run_state(2),3)
		require(locked.blocked and not locked.hit and locked.hearts==3 and locked.turn==0,
			"A gate blocks movement bidirectionally and is not a trap")

	var traps := Rules.prepare({"cells":[[0,0],[1,0],[2,0],[3,0]],"pads":[],"walls":[],
		"traps":[{"cell":2,"offset":0}]})
	var active := Rules.step(traps,run_state(0,2),1)
	require(active.hit and active.trap_cell==2 and active.hearts==2 and active.path==[1]
		and active.pos==1 and active.turn==3 and not Puzzle.contains(active.mask,2)
		and not active.blocked, "Crossing an active trap stops on last safe tile and damages once")
	var immediate := Rules.step(traps,run_state(1,2),1)
	require(immediate.hit and immediate.hearts==2 and not immediate.moved and not immediate.blocked
		and immediate.turn==2 and immediate.pos==1,"Adjacent active trap neither advances nor stacks a wall penalty")
	var wall := Rules.step(traps,run_state(0,1),0)
	var warning := Rules.step(traps,run_state(0,1),1)
	require(wall.blocked and wall.turn==1 and wall.hearts==3,
		"Rejected zero-distance wall swipe does not advance traps")
	require(not warning.hit and warning.pos==3 and warning.turn==2,
		"Trap state is latched at swipe start; Warning is safe")
	var atop := Rules.step(traps,run_state(2,2),1)
	require(atop.hearts==3 and atop.pos==3, "A trap under the marble doesn't damage it as it leaves")
	var detour := Rules.prepare({"cells":[[0,0],[1,0],[0,1],[1,1]],"pads":[],"walls":[],
		"traps":[{"cell":1,"offset":0}]})
	require(Rules.hint(detour,run_state(0,0))==1 and Rules.hint(detour,run_state(0,2))==2,
		"Same board produces a different safe hint when the trap phase changes")
	print("MECHANICS RULES: ", "PASS" if errors==0 else "FAIL ("+str(errors)+")")
	quit(0 if errors==0 else 1)
