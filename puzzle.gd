extends RefCounted
## Pure puzzle rules and hint search. The same swipe table drives gameplay and hints.
## A paint mask holds three 30-bit words, so all 90 bits survive exact JSON round trips.

const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const WORD_BITS := 30
const WORD_MASK := (1 << WORD_BITS) - 1

static func initial(tile: int) -> Vector3i:
	return paint(Vector3i.ZERO, tile)

static func contains(mask: Vector3i, tile: int) -> bool:
	return (mask[tile / WORD_BITS] & (1 << (tile % WORD_BITS))) != 0

static func paint(mask: Vector3i, tile: int) -> Vector3i:
	mask[tile / WORD_BITS] |= 1 << (tile % WORD_BITS)
	return mask

static func full(count: int) -> Vector3i:
	return Vector3i(
		(1 << clampi(count, 0, WORD_BITS)) - 1,
		(1 << clampi(count - WORD_BITS, 0, WORD_BITS)) - 1,
		(1 << clampi(count - 2 * WORD_BITS, 0, WORD_BITS)) - 1
	)

static func encode(mask: Vector3i) -> Array[int]:
	return [mask.x, mask.y, mask.z]

static func decode(value: Variant) -> Vector3i:
	if value is Vector3i:
		return value
	if value is Array and value.size() == 3:
		return Vector3i(int(value[0]) & WORD_MASK, int(value[1]) & WORD_MASK, int(value[2]) & WORD_MASK)
	if value is int or value is float:
		var legacy := int(value)
		return Vector3i(legacy & WORD_MASK, (legacy >> WORD_BITS) & WORD_MASK, (legacy >> (2 * WORD_BITS)) & WORD_MASK)
	return Vector3i.ZERO

static func transitions(level: Dictionary) -> Array:
	var cells: Array = level.cells
	var pads: Array = level.pads
	var lookup := {}
	var blocked := {}
	for index in cells.size():
		var cell: Array = cells[index]
		lookup[Vector2i(int(cell[0]), int(cell[1]))] = index
	for pair in level.walls:
		var a := int(pair[0])
		var b := int(pair[1])
		blocked[Vector2i(a, b)] = true
		blocked[Vector2i(b, a)] = true
	var result := []
	for index in cells.size():
		var cell: Array = cells[index]
		var row := []
		for direction: Vector2i in DIRECTIONS:
			var point := Vector2i(int(cell[0]), int(cell[1])) + direction
			var last := index
			var path := []
			while lookup.has(point):
				var next: int = lookup[point]
				if blocked.has(Vector2i(last, next)):
					break
				path.append(next)
				if pads.has(next):
					break
				last = next
				point += direction
			row.append(path)
		result.append(row)
	return result

static func build_edges(paths: Array) -> Array:
	var result := []
	for row: Array in paths:
		var edges: Array[Vector4i] = []
		for path: Array in row:
			var mask := Vector3i.ZERO
			for tile: int in path:
				mask = paint(mask, tile)
			edges.append(Vector4i(-1 if path.is_empty() else path.back(), mask.x, mask.y, mask.z))
		result.append(edges)
	return result

## Run on a worker Thread. The caller must discard results for a changed board state.
## 0–3: direction. -1: already complete or impossible. -2: search limit without proof.
static func solve(edges: Array, pos: int, mask: Vector3i, count: int, limit := 160000) -> int:
	var goal := full(count)
	if mask == goal or pos < 0 or pos >= count:
		return -1
	var needed := Vector3i(goal.x & ~mask.x, goal.y & ~mask.y, goal.z & ~mask.z)
	var reachable := _reachable(edges, pos)
	goal = _essential_goal(edges, reachable, needed, count)
	if goal == Vector3i.ZERO:
		return -1
	var first_state := Vector4i(pos, 0, 0, 0)
	var queue: Array[Vector4i] = [first_state]
	var first_direction := PackedByteArray([4])
	var seen := {first_state: true}
	var head := 0
	while head < queue.size() and head < limit:
		var state := queue[head]
		for d in 4:
			var edge: Vector4i = edges[state.x][d]
			if edge.x < 0:
				continue
			var next := Vector4i(edge.x, state.y | (edge.y & goal.x), state.z | (edge.z & goal.y), state.w | (edge.w & goal.z))
			if seen.has(next):
				continue
			var direction := d if head == 0 else int(first_direction[head])
			if next.y == goal.x and next.z == goal.y and next.w == goal.z:
				return direction
			seen[next] = true
			queue.append(next)
			first_direction.append(direction)
		head += 1
	if head == queue.size():
		return -1

	# For very large paint-state graphs, prove every remaining tile is collectible
	# from every reachable stop. Then the nearest new paint cannot dead-end the run.
	# This fallback is not necessarily optimal; it never sells speculative advice.
	for stop: int in reachable:
		var coverage := Vector3i.ZERO
		for origin: int in _reachable(edges, stop):
			for edge: Vector4i in edges[origin]:
				coverage = Vector3i(coverage.x | edge.y, coverage.y | edge.z, coverage.z | edge.w)
		if (needed.x & coverage.x) != needed.x or (needed.y & coverage.y) != needed.y or (needed.z & coverage.z) != needed.z:
			return -2
	var walk: Array[int] = [pos]
	var first := PackedByteArray([4])
	var visited := {pos: true}
	head = 0
	while head < walk.size():
		for d in 4:
			var edge: Vector4i = edges[walk[head]][d]
			if edge.x < 0:
				continue
			var direction := d if head == 0 else int(first[head])
			if (edge.y & needed.x) or (edge.z & needed.y) or (edge.w & needed.z):
				return direction
			if not visited.has(edge.x):
				visited[edge.x] = true
				walk.append(edge.x)
				first.append(direction)
		head += 1
	return -1

# A tile need not have its own search bit if collecting another unpainted
# tile guarantees it. Swipes that paint the harder tile are a subset of
# those that paint the redundant one; equivalent tiles keep one shared bit.
static func _essential_goal(edges: Array, reachable: Array[int], needed: Vector3i, count: int) -> Vector3i:
	var words: int = (reachable.size() * 4 + 59) / 60
	var targets: Array[int] = []
	var signatures: Array[PackedInt64Array] = []
	for tile in count:
		if contains(needed, tile):
			var signature := PackedInt64Array()
			signature.resize(words)
			var edge_id := 0
			var found := false
			for origin in reachable:
				for edge: Vector4i in edges[origin]:
					if (edge[1 + tile / WORD_BITS] & (1 << (tile % WORD_BITS))) != 0:
						signature[edge_id / 60] |= 1 << (edge_id % 60)
						found = true
					edge_id += 1
			if not found:
				return Vector3i.ZERO
			targets.append(tile)
			signatures.append(signature)
	var result := Vector3i.ZERO
	for i in targets.size():
		var redundant := false
		var current := signatures[i]
		for j in targets.size():
			if i == j:
				continue
			var other := signatures[j]
			if j > i and current == other:
				continue
			var subset := true
			for word in words:
				if (other[word] & ~current[word]) != 0:
					subset = false
					break
			if subset:
				redundant = true
				break
		if not redundant:
			result = paint(result, targets[i])
	return result

static func _reachable(edges: Array, pos: int) -> Array[int]:
	var result: Array[int] = [pos]
	var visited := {pos: true}
	var head := 0
	while head < result.size():
		for edge: Vector4i in edges[result[head]]:
			if edge.x >= 0 and not visited.has(edge.x):
				visited[edge.x] = true
				result.append(edge.x)
		head += 1
	return result
