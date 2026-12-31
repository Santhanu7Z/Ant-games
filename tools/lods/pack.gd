extends SceneTree
## Last step of make.sh: turns make.mjs's lists into the files levels.gd reads.
## godot --headless --path . --script tools/lods/pack.gd -- <folder of .json>
func _initialize() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".json"):
			continue
		var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + file))
		for name in read:
			var made: Dictionary = read[name]
			made.points = int(made.points)
			for k in made.lists.size():
				made.lists[k] = PackedInt32Array(made.lists[k])
			made.errors = PackedFloat32Array(made.errors)
			if made.has("base"):
				made.base = PackedInt32Array(made.base)
			if made.has("extra"):
				made.extra = {"from": PackedInt32Array(made.extra.from), "at": PackedFloat32Array(made.extra.at)}
		var out := FileAccess.open("res://tools/import/levels/%s.bin" % file.get_basename(), FileAccess.WRITE)
		out.store_buffer(var_to_bytes(read).compress(FileAccess.COMPRESSION_DEFLATE))
	quit()
