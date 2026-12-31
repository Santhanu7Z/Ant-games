@tool
extends RefCounted
## Puts the detail levels made by tools/lods/make.mjs on a model as it is imported.
## Godot's own levels stop early at open edges and painted seams, so small plants and props
## stayed far heavier than their size on screen. The model's own vertices are never moved.
##
## To remake them after a model changes, see tools/lods/make.sh. If a model no longer matches
## its levels, it keeps Godot's own and says so.
const HOME := "res://tools/import/levels/%s.bin"
const DUMP := "ANT_LODS_DUMP"      # a folder: write the models there and leave them as they are

static func apply(scene: Node, source: String, skip: Array) -> void:
	var name := source.get_base_dir().get_file() + "__" + source.get_file().get_basename()
	var nodes := scene.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.mesh is ArrayMesh and not _skipped(n.name, skip))
	var folder := OS.get_environment(DUMP)
	if folder != "":
		_dump(nodes, "%s/%s.bin" % [folder, name])
		return
	if not FileAccess.file_exists(HOME % name):
		return
	var levels: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(HOME % name).decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE))
	for node: MeshInstance3D in nodes:
		node.mesh = dress(node.mesh, str(node.name), levels)

static func _skipped(name: String, skip: Array) -> bool:
	return skip.any(func(part): return name.begins_with(part))

## The same mesh with new levels. Where the list has a "base", that stands in for the full mesh:
## it is closer to it than the eye can tell at any distance the game allows.
static func dress(mesh: ArrayMesh, name: String, levels: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in mesh.get_blend_shape_count():
		out.add_blend_shape(mesh.get_blend_shape_name(i))
	out.blend_shape_mode = mesh.blend_shape_mode
	var surfaces: Array = mesh.get("_surfaces")
	var based := false
	for i in surfaces.size():
		var made: Dictionary = levels.get("%s.%d" % [name, i], {})
		if made.is_empty():
			continue
		if made.points != surfaces[i].vertex_count:
			push_warning("levels.gd: %s has changed; run tools/lods/make.sh" % name)
			return mesh
		if made.has("base"):
			based = true
			continue
		var wide: bool = surfaces[i].vertex_count > 65536
		var list := []
		for k in made.errors.size():
			list.append(made.errors[k])
			list.append(_pack(made.lists[k], wide))
		surfaces[i].lods = list
	if not based:
		out.set("_surfaces", surfaces)
	else:
		for i in surfaces.size():
			_leaner(out, mesh, i, levels.get("%s.%d" % [name, i], {}))
	out.resource_name = mesh.resource_name
	return out

static func _pack(list: PackedInt32Array, wide: bool) -> PackedByteArray:
	if wide:
		return list.to_byte_array()
	var out := PackedByteArray()
	out.resize(list.size() * 2)
	for k in list.size():
		out.encode_u16(k * 2, list[k])
	return out

## Only the points the base uses are kept.
static func _leaner(out: ArrayMesh, mesh: ArrayMesh, i: int, made: Dictionary) -> void:
	var arrays := mesh.surface_get_arrays(i)
	var lods := {}
	if made.has("base"):
		if made.has("extra"):
			_append(arrays, made.extra)
		var total: int = arrays[Mesh.ARRAY_VERTEX].size()
		var place := PackedInt32Array()
		place.resize(total)
		place.fill(-1)
		var order := PackedInt32Array()
		for list: PackedInt32Array in [made.base] + made.lists:
			for v in list:
				if place[v] < 0:
					place[v] = order.size()
					order.append(v)
		for slot in Mesh.ARRAY_INDEX:
			if arrays[slot] == null:
				continue
			var from = arrays[slot]
			var each: int = from.size() / total
			var to = from.duplicate()
			to.resize(order.size() * each)
			for k in order.size():
				for w in each:
					to[k * each + w] = from[order[k] * each + w]
			arrays[slot] = to
		arrays[Mesh.ARRAY_INDEX] = _renumber(made.base, place)
		for k in made.errors.size():
			lods[made.errors[k]] = _renumber(made.lists[k], place)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	out.surface_set_material(i, mesh.surface_get_material(i))
	out.surface_set_name(i, mesh.surface_get_name(i))

## Points of their own for the wide blades of far levels (tools/lods/strands.mjs).
static func _append(arrays: Array, extra: Dictionary) -> void:
	var total: int = arrays[Mesh.ARRAY_VERTEX].size()
	for slot in Mesh.ARRAY_INDEX:
		if arrays[slot] == null:
			continue
		var list = arrays[slot]
		var each: int = list.size() / total
		for v: int in extra.from:
			for w in each:
				list.append(list[v * each + w])
		if slot == Mesh.ARRAY_VERTEX:
			for k in extra.from.size():
				list[total + k] = Vector3(extra.at[k * 3], extra.at[k * 3 + 1], extra.at[k * 3 + 2])
		arrays[slot] = list

static func _renumber(list: PackedInt32Array, place: PackedInt32Array) -> PackedInt32Array:
	var out := list.duplicate()
	for k in out.size():
		out[k] = place[out[k]]
	return out

## For make.mjs: each surface's name, sizes, points, normals, colours, texture places, corners.
static func _dump(nodes: Array, path: String) -> void:
	var out := FileAccess.open(path, FileAccess.WRITE)
	for node: MeshInstance3D in nodes:
		for i in node.mesh.get_surface_count():
			var a: Array = node.mesh.surface_get_arrays(i)
			if a[Mesh.ARRAY_INDEX] == null or a[Mesh.ARRAY_NORMAL] == null:
				continue
			var count: int = a[Mesh.ARRAY_VERTEX].size()
			var colours: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var places: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			colours.resize(count)
			places.resize(count)
			out.store_pascal_string("%s.%d" % [node.name, i])
			out.store_32(count)
			out.store_32(a[Mesh.ARRAY_INDEX].size())
			for part in [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], colours, places, a[Mesh.ARRAY_INDEX]]:
				out.store_buffer(part.to_byte_array())
