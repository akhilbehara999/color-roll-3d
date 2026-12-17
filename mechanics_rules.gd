extends RefCounted
## Pure state transition for boards with portals, gates or turn-based traps.
const Puzzle = preload("res://puzzle.gd")
const SAFE := 0
const WARNING := 1
const ACTIVE := 2

static func prepare(level: Dictionary) -> Dictionary:
	var spec: Dictionary = level.get("mechanics", level)
	var portal_pairs: Dictionary = {}
	var gate_edges: Dictionary = {}
	var trap_cells: Dictionary = {}
	var gates: Array = spec.get("gates", [])
	for raw_pair in spec.get("portals", []):
		var a := int(raw_pair[0])
		var b := int(raw_pair[1])
		portal_pairs[a] = b
		portal_pairs[b] = a
	for i in gates.size():
		var gate: Dictionary = gates[i]
		var a := int(gate.a)
		var b := int(gate.b)
		gate_edges[Vector2i(a,b)] = i
		gate_edges[Vector2i(b,a)] = i
	for trap in spec.get("traps", []):
		trap_cells[int(trap.cell)] = int(trap.get("offset", 0))
	return {
		"paths":Puzzle.transitions(level), "gate_edges":gate_edges, "gates":gates,
		"portal_pairs":portal_pairs, "trap_cells":trap_cells, "goal":Puzzle.full(level.cells.size()),
	}

static func gate_open(gate: Dictionary, mask: Vector4i) -> bool:
	var key := int(gate.get("key", -1))
	var paint_switch := int(gate.get("switch", -1))
	return (key>=0 and Puzzle.contains(mask, key)) or (paint_switch>=0 and Puzzle.contains(mask, paint_switch))

static func trap_phase(turn: int, offset: int = 0) -> int:
	return posmod(turn + offset, 3)

static func _active(traps: Dictionary, at: int, turn: int) -> bool:
	return traps.has(at) and trap_phase(turn, int(traps[at])) == ACTIVE

static func step(rules: Dictionary, state: Dictionary, direction: int) -> Dictionary:
	var at := int(state.pos)
	var mask: Vector4i = state.mask
	var turn := int(state.get("turn", 0))
	var hearts := int(state.get("hearts", 3))
	var result := {
		"pos":at, "mask":mask, "turn":turn, "hearts":hearts, "path":[],
		"portal_from":-1, "portal_to":-1, "hit":false, "blocked":false, "moved":false,
		"opened":[], "trap_cell":-1,
	}
	if direction<0 or direction>3 or hearts<=0 or mask==rules.goal:
		return result
	var path: Array = result.path
	var traps: Dictionary = rules.trap_cells
	var gates: Array = rules.gates
	var paint_start := mask
	var previous := at
	for next_tile: int in rules.paths[at][direction]:
		var gate_id := int(rules.gate_edges.get(Vector2i(previous,next_tile), -1))
		if gate_id>=0 and not gate_open(gates[gate_id],paint_start):
			break # A new key or switch applies on the next swipe.
		var remote := int(rules.portal_pairs.get(next_tile,-1))
		if _active(traps,next_tile,turn) or (remote>=0 and _active(traps,remote,turn)):
			result.hit = true
			result.trap_cell = next_tile if _active(traps,next_tile,turn) else remote
			result.hearts = maxi(0,hearts-1)
			break
		path.append(next_tile)
		previous = next_tile
		mask = Puzzle.paint(mask,next_tile)
		if remote>=0:
			result.portal_from = next_tile
			result.portal_to = remote
			previous = remote
			mask = Puzzle.paint(mask,remote)
			break
	result.pos = previous
	result.mask = mask
	result.moved = not path.is_empty()
	result.blocked = path.is_empty() and not result.hit
	if result.moved:
		result.turn = turn+1
	for i in gates.size():
		if not gate_open(gates[i],paint_start) and gate_open(gates[i],mask):
			result.opened.append(i)
	return result

## Return first swipe 0..3; -1 = no surviving route, -2 = search budget exhausted,
## -3 = already complete. Search safe routes first, then offer a surviving route
## if none is safe from the player's actual position, HP and trap phase.
static func hint(rules: Dictionary, state: Dictionary, budget: int = 60000) -> int:
	if state.mask==rules.goal: return -3
	if int(state.get("hearts",3))<=0: return -1
	var answer := _hint_search(rules,state,budget,false)
	if answer!=-1 or rules.trap_cells.is_empty(): return answer
	return _hint_search(rules,state,budget,true)

static func _hint_search(rules: Dictionary, state: Dictionary, budget: int, risk: bool) -> int:
	var masks: Array[Vector4i] = [state.mask]
	var positions := PackedInt32Array([int(state.pos)])
	var turns := PackedByteArray([trap_phase(int(state.get("turn",0)))])
	var hearts := PackedByteArray([int(state.get("hearts",3))])
	var directions := PackedByteArray([4])
	# Keep a separate paint set per position, phase and heart count.
	var seen: Dictionary = {}
	var head := 0
	while head<masks.size() and head<maxi(budget,0):
		var current := {"pos":positions[head],"mask":masks[head],"turn":turns[head],"hearts":hearts[head]}
		for d in 4:
			var next := step(rules,current,d)
			if not next.moved or int(next.hearts)<=0 or (next.hit and not risk):
				continue
			var first := d if head==0 else int(directions[head])
			if next.mask==rules.goal: return first
			var phase := trap_phase(int(next.turn)) if not rules.trap_cells.is_empty() else 0
			var key := Vector3i(int(next.pos),phase,int(next.hearts))
			if not seen.has(key): seen[key] = {}
			var stop_masks: Dictionary = seen[key]
			if stop_masks.has(next.mask): continue
			stop_masks[next.mask] = true
			masks.append(next.mask)
			positions.append(int(next.pos))
			turns.append(phase)
			hearts.append(int(next.hearts))
			directions.append(first)
		head += 1
	return -1 if head==masks.size() else -2
