extends RefCounted
## A short text beside the game that says how far starting got, on what machine. If the game is
## closed by the system or the graphics driver, the last line shows where; the next start reads
## it and leaves out the unseen rehearsal if that is where it ended. Nothing personal is in it.
const FILE := "AntGames-report.txt"
const DONE := "playing"
const REHEARSAL := "rehearsal"
static var folder := ""          # tests write elsewhere
static var _before := ""
static var _text := ""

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
	if ended_in(REHEARSAL):
		_text += "The last start ended in the rehearsal.\n"

## Did the start before this one end at `step`?
static func ended_in(step: String) -> bool:
	var lines := _before.strip_edges().split("\n")
	return lines[-1].contains(": " + step)

static func note(step: String) -> void:
	if _text == "":
		return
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
