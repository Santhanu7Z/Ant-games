extends RefCounted
## Chooses between Vulkan and Windows' own DirectX 12, which the engine only does at its start: the
## game opens itself again with the other one. The owner's laptop closed four versions through
## its old AMD Vulkan driver and opened through DirectX 12.
const Report = preload("res://src/report.gd")
const Settings = preload("res://src/ui/settings.gd")
const CHOICE := "user://graphics.txt"      # what to start with, and whether it has worked
const WORKS := " works"
const LIBRARY := "dxil.dll"                # DirectX 12 needs it beside the game
const OLD := 250                           # Vulkan 1.3.x drivers of built-in AMD graphics before this

## True if another copy of the game is opening in place of this one.
static func hand_over() -> bool:
	if OS.get_name() != "Windows" or not OS.has_feature("template") or "--rendering-driver" in OS.get_cmdline_args() or "--stay" in OS.get_cmdline_user_args():
		return false
	if not FileAccess.file_exists(OS.get_executable_path().get_base_dir().path_join(LIBRARY)):
		return false
	var saved := FileAccess.get_file_as_string(CHOICE).strip_edges() if FileAccess.file_exists(CHOICE) else ""
	var now := name_of(RenderingServer.get_video_adapter_api_version())
	# High on shared graphics is lowered first (src/ui/loading.gd); the driver may be fine.
	var last := "" if Report.last_high() and Settings.shared() else Report.last()
	var next := choose(saved, now, last, Settings.shared(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version())
	if next != saved:
		_save(next)
	next = next.trim_suffix(WORKS)
	if next == now:
		return false
	# --stay: whatever comes of it, that copy never opens a third.
	return OS.create_process(OS.get_executable_path(), ["--rendering-driver", next, "--", "--stay"]) > 0

## DirectX versions read 12_0, Vulkan's 1.3.217.
static func name_of(version: String) -> String:
	return "d3d12" if version.contains("_") else "vulkan"

## The game came to playing: this driver stays, whatever interrupts a later start.
static func worked() -> void:
	if OS.has_feature("template"):
		_save(name_of(RenderingServer.get_video_adapter_api_version()) + WORKS)

static func _save(text: String) -> void:
	var file := FileAccess.open(CHOICE, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()

## `last` is the driver of a start that failed, or empty. The other one is tried after a failure.
static func choose(saved: String, now: String, last: String, shared: bool, vendor: String, version: String) -> String:
	if saved.ends_with(WORKS):
		return saved
	if last != "":
		return "vulkan" if last == "d3d12" else "d3d12"
	if saved != "":
		return saved
	if now == "vulkan" and shared and (vendor.contains("AMD") or vendor.contains("Advanced Micro")) and _old(version):
		return "d3d12"
	return now

static func _old(version: String) -> bool:
	var parts := version.split(".")
	return parts.size() == 3 and (int(parts[1]) < 3 or (int(parts[1]) == 3 and int(parts[2]) < OLD))
