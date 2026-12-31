@tool
extends RefCounted
## Detail levels for plants whose leaves are regular grids of points (the generators' sheet()).
## Godot's simplifier will not touch an open edge, and a leaf is nearly all edge: the oak drew
## 80 million triangles and a hedge bush never fell below 165,000, however far away.
## Here a level leaves out rows and columns, and is stored with the furthest any left-out point
## then lies from it, in cm. All other parts are found by what they are:
##   petals: single fans of six points      rest: twigs and closed shapes, simplified by Godot
##
## plan: {rows, columns, leaves: how many there must be, levels: [{strips, columns: which are kept,
## petals: triangles in each, rest: cm the other parts may move}, or {diamond: a leaf as two triangles}]}
const FOOT := 0.98          # the leaf picture beyond this is the row at the stem
const PETAL := 6

static func lean(source: Mesh, plan: Dictionary) -> Mesh:
	assert(source.get_surface_count() == 1)
	var out := ArrayMesh.new()
	out.resource_name = source.resource_name
	var arrays := source.surface_get_arrays(0)
	var lods := levels(source, plan, arrays)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, source.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	out.surface_set_material(0, source.surface_get_material(0))
	out.surface_set_name(0, source.surface_get_name(0))
	return out

## The levels themselves: error in cm -> corners. Points that only a level uses are added to `arrays`.
static func levels(source: Mesh, plan: Dictionary, arrays: Array) -> Dictionary:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var parts := _sort(points, arrays[Mesh.ARRAY_TEX_UV], index, plan)
	var leaves: Array = parts.leaves
	assert(leaves.size() == plan.leaves, "%d leaves" % leaves.size())
	var spare := SurfaceTool.new()
	var others := arrays.duplicate()
	others[Mesh.ARRAY_INDEX] = parts.rest
	if not parts.rest.is_empty():
		spare.create_from_arrays(others)
	var lods := {}
	var told := []
	var last := 0.0
	for level: Dictionary in plan.levels:
		var list := PackedInt32Array()
		var error := 0.0
		for grid: PackedInt32Array in leaves:
			if level.has("diamond"):
				error = maxf(error, _diamond(list, points, normals, grid, plan))
			else:
				var fit := _rows(points, grid, plan, level)
				_strip(list, points, normals, grid, plan, fit[0], level.columns)
				error = maxf(error, fit[1])
		if level.has("one_in"):
			error = maxf(error, _fewer(list, arrays, parts.petals, level.one_in))
		else:
			for fan: PackedInt32Array in parts.petals:
				error = maxf(error, _petal(list, points, fan, level.petals))
		if level.has("rest"):
			error = maxf(error, level.rest)
			list.append_array(spare.generate_lod(level.rest / source.get_aabb().get_longest_axis_size(), 3))
		else:
			list.append_array(parts.rest)
		error = maxf(error, last + 0.001)      # the engine wants them in order
		last = error
		lods[error] = list
		told.append("%d within %.2f cm" % [list.size() / 3, error])
	print("grid_leaves: %s, %d leaves, %d petals, %d triangles, then %s" % [source.resource_name, leaves.size(), parts.petals.size(), index.size() / 3, ", ".join(told)])
	return lods

## Tells leaves, petals and everything else apart. A leaf is a list of its points, row by row.
static func _sort(points: PackedVector3Array, uv: PackedVector2Array, index: PackedInt32Array, plan: Dictionary) -> Dictionary:
	var owner := _islands(points, uv, index)
	var islands := {}
	for t in range(0, index.size(), 3):
		var name := -1
		for k in 3:
			if not _foot(uv[index[t + k]]):
				name = owner[index[t + k]]
		if not islands.has(name):
			islands[name] = PackedInt32Array()
		islands[name].append_array(index.slice(t, t + 3))
	var out := {"leaves": [], "petals": [], "rest": PackedInt32Array()}
	var whole: int = (plan.rows - 1) * (plan.columns - 1) * 6
	for list: PackedInt32Array in islands.values():
		if list.size() == whole and _leafy(uv[list[0]]):
			var grid := PackedInt32Array()
			grid.resize(plan.rows * plan.columns)
			grid.fill(-1)
			for v in list:
				var column := roundi(((uv[v].x - 0.5) * 2.0 - 0.12) / 0.76 * (plan.columns - 1))
				var row := roundi((uv[v].y - 0.01) / 0.98 * (plan.rows - 1))
				grid[row * plan.columns + column] = v
			assert(-1 not in grid)
			out.leaves.append(grid)
		elif list.size() == (PETAL - 2) * 3:
			out.petals.append(list)
		else:
			out.rest.append_array(list)
	return out

## Which piece each point belongs to: points in one triangle, or in one place on a leaf, go
## together, except at the foot, where two leaves may spring from the same spot.
static func _islands(points: PackedVector3Array, uv: PackedVector2Array, index: PackedInt32Array) -> PackedInt32Array:
	var up := PackedInt32Array(range(points.size()))
	var places := {}
	for v in points.size():
		if _foot(uv[v]) or not _leafy(uv[v]):
			continue
		var place := [points[v], uv[v]]
		if places.has(place):
			_join(up, v, places[place])
		else:
			places[place] = v
	for t in range(0, index.size(), 3):
		for k in 3:
			var a := index[t + k]
			var b := index[t + (k + 1) % 3]
			if not _foot(uv[a]) and not _foot(uv[b]):
				_join(up, a, b)
	for v in up.size():
		up[v] = _root(up, v)
	return up

## Stems and petals share one spot at the edge of the leaf picture, so its edge does not count.
static func _foot(at: Vector2) -> bool:
	return _leafy(at) and at.y > FOOT

static func _leafy(at: Vector2) -> bool:
	return at.x > 0.5 and at.x < 0.96 and at.y > 0.0 and at.y < 1.0

static func _root(up: PackedInt32Array, v: int) -> int:
	while up[v] != v:
		up[v] = up[up[v]]
		v = up[v]
	return v

static func _join(up: PackedInt32Array, a: int, b: int) -> void:
	up[_root(up, a)] = _root(up, b)

## A triangle that faces the way the leaf does. Godot's front faces run clockwise.
static func _face(out: PackedInt32Array, points: PackedVector3Array, normals: PackedVector3Array, a: int, b: int, c: int) -> void:
	var away := (points[c] - points[a]).cross(points[b] - points[a])
	if away.dot(normals[a] + normals[b] + normals[c]) < 0.0:
		out.append_array([a, c, b])
	else:
		out.append_array([a, b, c])

static func _strip(out: PackedInt32Array, points: PackedVector3Array, normals: PackedVector3Array, grid: PackedInt32Array, plan: Dictionary, rows: Array, columns: Array) -> void:
	for r in rows.size() - 1:
		for c in columns.size() - 1:
			var a := grid[rows[r] * plan.columns + columns[c]]
			var b := grid[rows[r] * plan.columns + columns[c + 1]]
			var d := grid[rows[r + 1] * plan.columns + columns[c]]
			var e := grid[rows[r + 1] * plan.columns + columns[c + 1]]
			_face(out, points, normals, a, b, d)
			_face(out, points, normals, b, e, d)

## The rows that keep a leaf closest to itself with this many strips, and how far the worst
## of its points then lies from the strips' own lines. The best way to reach each row with
## each number of strips follows from the rows before it.
static func _rows(points: PackedVector3Array, grid: PackedInt32Array, plan: Dictionary, level: Dictionary) -> Array:
	var best := [{0: [0.0, [0]]}]
	var gaps := {}
	for n in range(1, level.strips + 1):
		var reached := {}
		for to in range(n, plan.rows):
			for from: int in best[n - 1]:
				if from >= to:
					continue
				var pair := from * 100 + to
				if not gaps.has(pair):
					gaps[pair] = _gap(points, grid, from, to, plan.columns, level.columns)
				var worst := maxf(best[n - 1][from][0], gaps[pair])
				if not reached.has(to) or worst < reached[to][0]:
					reached[to] = [worst, best[n - 1][from][1] + [to]]
		best.append(reached)
	var found: Array = best[level.strips][plan.rows - 1]
	return [found[1], found[0]]

static func _gap(points: PackedVector3Array, grid: PackedInt32Array, from: int, to: int, wide: int, kept: Array) -> float:
	var worst := 0.0
	for column in wide:
		# A column left out is stood in for by the flat between its neighbours.
		var left := column
		var right := column
		while left not in kept:
			left -= 1
		while right not in kept:
			right += 1
		var share := 0.0 if left == right else float(column - left) / (right - left)
		var a := points[grid[from * wide + left]].lerp(points[grid[from * wide + right]], share)
		var b := points[grid[to * wide + left]].lerp(points[grid[to * wide + right]], share)
		for row in range(from, to + 1):
			var p := points[grid[row * wide + column]]
			worst = maxf(worst, p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)))
	return worst

## A whole leaf as two triangles: foot, tip, and its two edges where it is widest.
static func _diamond(out: PackedInt32Array, points: PackedVector3Array, normals: PackedVector3Array, grid: PackedInt32Array, plan: Dictionary) -> float:
	var wide: int = plan.columns
	var row := 0
	var most := 0.0
	for r in plan.rows:
		var across := points[grid[r * wide]].distance_to(points[grid[r * wide + wide - 1]])
		if across > most:
			most = across
			row = r
	var foot := grid[wide / 2]
	var tip := grid[(plan.rows - 1) * wide + wide / 2]
	var left := grid[row * wide]
	var right := grid[row * wide + wide - 1]
	_face(out, points, normals, foot, left, right)
	_face(out, points, normals, tip, left, right)
	return _off(points, grid, [[foot, left, right], [tip, left, right]])

## One petal in n, as a triangle covering what the n did, for a flower head whose petals are
## smaller than a pixel. The head's own coloured core shows wherever none is left.
static func _fewer(out: PackedInt32Array, arrays: Array, fans: Array, n: int) -> float:
	var worst := 0.0
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var total := points.size()
	var from := PackedInt32Array()
	var at := PackedVector3Array()
	for k in range(0, fans.size(), n):
		var one := PackedInt32Array()
		_petal(one, points, fans[k], 1)
		var middle := (points[one[0]] + points[one[1]] + points[one[2]]) / 3.0
		for v in one:
			out.append(total + from.size())
			from.append(v)
			at.append(middle + (points[v] - middle) * sqrt(n))
			worst = maxf(worst, (points[v] - middle).length() * (sqrt(n) - 1.0))
	for slot in Mesh.ARRAY_INDEX:
		if arrays[slot] == null:
			continue
		var list = arrays[slot]
		var each: int = list.size() / total
		for v in from:
			for w in each:
				list.append(list[v * each + w])
		if slot == Mesh.ARRAY_VERTEX:
			for k in at.size():
				list[total + k] = at[k]
		arrays[slot] = list
	return worst

## Fans of p, 1, 2, 3, 4, 5: whole, as a kite, or as one triangle.
static func _petal(out: PackedInt32Array, points: PackedVector3Array, fan: PackedInt32Array, triangles: int) -> float:
	if triangles >= PETAL - 2:
		out.append_array(fan)
		return 0.0
	# The two points furthest apart are its length; the next furthest from that line its width.
	var all := {}
	for v in fan:
		all[v] = true
	var ring: Array = all.keys()
	var ends := [ring[0], ring[1]]
	for a: int in ring:
		for b: int in ring:
			if points[a].distance_to(points[b]) > points[ends[0]].distance_to(points[ends[1]]):
				ends = [a, b]
	var sides := []
	for sign_ in [1.0, -1.0]:
		var far: int = ends[0]
		var most := -INF
		var axis := points[ends[1]] - points[ends[0]]
		var across := axis.cross((points[fan[1]] - points[fan[0]]).cross(points[fan[2]] - points[fan[0]]))
		for v: int in ring:
			var d: float = sign_ * across.dot(points[v] - points[ends[0]])
			if v not in ends and d > most:
				most = d
				far = v
		sides.append(far)
	var faces := [[ends[0], sides[0], ends[1]], [ends[0], ends[1], sides[1]]]
	if triangles == 1:
		faces = [[ends[0], sides[0], sides[1]]] if points[ends[0]].distance_to(points[sides[0]]) > points[ends[1]].distance_to(points[sides[0]]) else [[ends[1], sides[0], sides[1]]]
	var way := (points[fan[2]] - points[fan[0]]).cross(points[fan[1]] - points[fan[0]])
	for f: Array in faces:
		if (points[f[2]] - points[f[0]]).cross(points[f[1]] - points[f[0]]).dot(way) < 0.0:
			f.reverse()
		out.append_array(f)
	return _off(points, PackedInt32Array(ring), faces)

## The furthest of these points from the triangles that stand in for them.
static func _off(points: PackedVector3Array, some: PackedInt32Array, faces: Array) -> float:
	var worst := 0.0
	for v in some:
		var near := INF
		for f: Array in faces:
			var a := points[f[0]]
			var b := points[f[1]]
			var c := points[f[2]]
			var flat := Plane(a, b, c)
			var w := Geometry3D.get_triangle_barycentric_coords(flat.project(points[v]), a, b, c)
			if w.x >= 0.0 and w.y >= 0.0 and w.z >= 0.0:
				near = minf(near, absf(flat.distance_to(points[v])))
			for side: Array in [[a, b], [b, c], [c, a]]:
				near = minf(near, points[v].distance_to(Geometry3D.get_closest_point_to_segment(points[v], side[0], side[1])))
		worst = maxf(worst, near)
	return worst
