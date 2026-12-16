extends RefCounted
## Pure puzzle rules and hint search. The same swipe table drives gameplay and hints.
## A paint mask holds four 30-bit words, so all 120 bits survive exact JSON round trips.

const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const WORD_BITS := 30
const WORD_MASK := (1 << WORD_BITS) - 1

static func initial(tile: int) -> Vector4i:
	return paint(Vector4i.ZERO, tile)

static func contains(mask: Vector4i, tile: int) -> bool:
	return (mask[tile / WORD_BITS] & (1 << (tile % WORD_BITS))) != 0

static func paint(mask: Vector4i, tile: int) -> Vector4i:
	mask[tile / WORD_BITS] |= 1 << (tile % WORD_BITS)
	return mask

static func full(count: int) -> Vector4i:
	return Vector4i(
		(1 << clampi(count, 0, WORD_BITS)) - 1,
		(1 << clampi(count - WORD_BITS, 0, WORD_BITS)) - 1,
		(1 << clampi(count - 2 * WORD_BITS, 0, WORD_BITS)) - 1,
		(1 << clampi(count - 3 * WORD_BITS, 0, WORD_BITS)) - 1
	)

static func encode(mask: Vector4i) -> Array[int]:
	return [mask.x, mask.y, mask.z, mask.w]

static func decode(value: Variant) -> Vector4i:
	if value is Vector4i:
		return value
	if value is Vector3i:
		return Vector4i(value.x, value.y, value.z, 0)
	if value is Array and value.size() in [3, 4]:
		return Vector4i(int(value[0]) & WORD_MASK, int(value[1]) & WORD_MASK, int(value[2]) & WORD_MASK, (int(value[3]) & WORD_MASK) if value.size() == 4 else 0)
	if value is int or value is float:
		var legacy := int(value)
		return Vector4i(legacy & WORD_MASK, (legacy >> WORD_BITS) & WORD_MASK, (legacy >> (2 * WORD_BITS)) & WORD_MASK, 0)
	return Vector4i.ZERO

static func _intersect(a: Vector4i, b: Vector4i) -> Vector4i:
	return Vector4i(a.x & b.x, a.y & b.y, a.z & b.z, a.w & b.w)

static func _union(a: Vector4i, b: Vector4i) -> Vector4i:
	return Vector4i(a.x | b.x, a.y | b.y, a.z | b.z, a.w | b.w)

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
		var edges: Array = []
		for path: Array in row:
			var mask := Vector4i.ZERO
			for tile: int in path:
				mask = paint(mask, tile)
			edges.append([-1 if path.is_empty() else path.back(), mask])
		result.append(edges)
	return result

## Run on a worker Thread. The caller must discard results for a changed board state.
## 0–3: direction. -1: already complete or impossible. -2: search limit without proof.
static func solve(edges: Array, pos: int, mask: Vector4i, count: int, limit := 160000) -> int:
	var goal := full(count)
	if mask == goal or pos < 0 or pos >= count:
		return -1
	var needed := Vector4i(goal.x & ~mask.x, goal.y & ~mask.y, goal.z & ~mask.z, goal.w & ~mask.w)
	var reachable := _reachable(edges, pos)
	goal = _essential_goal(edges, reachable, needed, count)
	if goal == Vector4i.ZERO:
		return -1
	# Store position separately so a high paint bit never overlaps a position bit.
	var queue: Array[Vector4i] = [Vector4i.ZERO]
	var stops := PackedInt32Array([pos])
	var first_direction := PackedByteArray([4])
	var seen: Array[Dictionary] = []
	for _stop in count:
		seen.append({})
	seen[pos][Vector4i.ZERO] = true
	var head := 0
	while head < queue.size() and head < limit:
		var state := queue[head]
		var origin := stops[head]
		for d in 4:
			var edge: Array = edges[origin][d]
			var dest: int = edge[0]
			if dest < 0:
				continue
			var next := _union(state, _intersect(edge[1], goal))
			if seen[dest].has(next):
				continue
			var direction := d if head == 0 else int(first_direction[head])
			if next == goal:
				return direction
			seen[dest][next] = true
			queue.append(next)
			stops.append(dest)
			first_direction.append(direction)
		head += 1
	if head == queue.size():
		return -1

	# Check reachability proof before offering a potentially nonoptimal hint.
	# Every remaining tile must be collectible from every reachable stop.
	for stop: int in reachable:
		var coverage := Vector4i.ZERO
		for origin: int in _reachable(edges, stop):
			for edge: Array in edges[origin]:
				coverage = _union(coverage, edge[1])
		if _intersect(needed, coverage) != needed:
			return -2
	var walk: Array[int] = [pos]
	var first := PackedByteArray([4])
	var visited := {pos: true}
	head = 0
	while head < walk.size():
		for d in 4:
			var edge: Array = edges[walk[head]][d]
			var dest: int = edge[0]
			if dest < 0:
				continue
			var direction := d if head == 0 else int(first[head])
			if _intersect(edge[1], needed) != Vector4i.ZERO:
				return direction
			if not visited.has(dest):
				visited[dest] = true
				walk.append(dest)
				first.append(direction)
		head += 1
	return -1

# A tile need not have its own search bit if collecting another unpainted
# tile guarantees it. Swipes that paint the harder tile are a subset of
# those that paint the redundant one; equivalent tiles keep one shared bit.
static func _essential_goal(edges: Array, reachable: Array[int], needed: Vector4i, count: int) -> Vector4i:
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
				for edge: Array in edges[origin]:
					if contains(edge[1], tile):
						signature[edge_id / 60] |= 1 << (edge_id % 60)
						found = true
					edge_id += 1
			if not found:
				return Vector4i.ZERO
			targets.append(tile)
			signatures.append(signature)
	var result := Vector4i.ZERO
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
		for edge: Array in edges[result[head]]:
			if edge[0] >= 0 and not visited.has(edge[0]):
				visited[edge[0]] = true
				result.append(edge[0])
		head += 1
	return result
