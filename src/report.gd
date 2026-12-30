extends RefCounted
## A short text beside the game that says how far starting got, on what machine. If the game is
## closed by the system or the graphics driver, the last line shows where; the next start reads
## it and, if that start failed, loads the careful way (src/ui/loading.gd). Nothing personal is in it.
const FILE := "AntGames-report.txt"
const DONE := "playing"
const CAREFUL := "careful start"
const REHEARSAL := "rehearsal"
static var folder := ""          # tests write elsewhere
static var _before := ""
static var _text := ""
static var _told := {}
static var _heard := 0
const MOST := 60

static func path() -> String:
	if folder != "":
		return folder.path_join(FILE)
	return OS.get_executable_path().get_base_dir().path_join(FILE) if OS.has_feature("template") else "user://" + FILE

static func start() -> void:
	_before = _read(path()) if FileAccess.file_exists(path()) else _read("user://" + FILE)
	var memory := OS.get_memory_info()
	_text = "Ant Games. If the game closed by itself, please send this file.\n%s, %s\n%s, %s, driver %s\nMemory: %d MB, free %d MB\n" % [
		OS.get_name(), OS.get_processor_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(),
		" ".join(OS.get_video_adapter_driver_info()), memory.physical / 1048576, memory.available / 1048576]
	if failed():
		var last := _before.strip_edges().split("\n")
		_text += "The start before this one ended at: %s\n%s" % [last[-1], _complaints()]

## Did the start before this one end at `step`?
static func ended_in(step: String) -> bool:
	var lines := _before.strip_edges().split("\n")
	return lines[-1].contains(": " + step)

## The start before this one never came to playing.
static func failed() -> bool:
	return _before != "" and not ended_in(DONE)

const HIGH := "picture High"

## Did the last start fail on High?
static func last_high() -> bool:
	return last() != "" and _read(path() if FileAccess.file_exists(path()) else "user://" + FILE).contains(HIGH)

## The driver of the last start, if that start failed.
static func last() -> String:
	var text := _read(path()) if FileAccess.file_exists(path()) else _read("user://" + FILE)
	var lines := text.strip_edges().split("\n")
	if lines.size() < 4 or lines[-1].contains(": " + DONE):
		return ""
	var version := lines[2].get_slice(", ", 1)
	return "d3d12" if version.contains("_") else "vulkan"

## What the engine itself wrote down last time, without the name of the person's folder.
static func _complaints() -> String:
	var logs := Array(DirAccess.get_files_at("user://logs"))
	logs = logs.filter(func(file): return file != "godot.log" and file.begins_with("godot"))
	logs.sort()
	if logs.is_empty():
		return ""
	var lines := Array(_read("user://logs/" + logs[-1]).strip_edges().split("\n"))
	var out := ""
	# Each complaint once: hundreds of the same would push out the one that explains it.
	var told := []
	for line: String in lines:
		if not told.has(line.strip_edges()):
			told.append(line.strip_edges())
	for line: String in told.slice(-40):
		out += "  | " + line.strip_edges().replace(OS.get_data_dir().get_base_dir().get_base_dir(), "~").left(200) + "\n"
	return out

## New lines of the engine's own log that say something went wrong, each told once.
static func _troubles() -> String:
	var log := FileAccess.open("user://logs/godot.log", FileAccess.READ)
	if log == null or _told.size() >= MOST:
		return ""
	log.seek(mini(_heard, log.get_length()))
	var out := ""
	var after := false            # the line below says where in the engine
	while log.get_position() < log.get_length():
		var line := log.get_line().strip_edges()
		var trouble := line.contains("ERROR:")
		if (trouble or after) and not _told.has(line) and _told.size() < MOST:
			_told[line] = true
			out += "  ! " + line.replace(OS.get_data_dir().get_base_dir().get_base_dir(), "~").left(240) + "\n"
			after = trouble
		else:
			after = false
	_heard = log.get_length()
	return out

static func note(step: String) -> void:
	if _text == "":
		return
	_text += _troubles()
	_text += "%.1f s, game %d MB, graphics %d MB, free %d MB: %s\n" % [Time.get_ticks_msec() / 1000.0, OS.get_static_memory_usage() / 1048576,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, OS.get_memory_info().available / 1048576, step]
	# Written out and closed at every step: a crash leaves no time for it.
	for place in [path(), "user://" + FILE]:
		var file := FileAccess.open(place, FileAccess.WRITE)
		if file != null:
			file.store_string(_text)
			file.close()
			return

static func _read(from: String) -> String:
	return FileAccess.get_file_as_string(from) if FileAccess.file_exists(from) else ""
