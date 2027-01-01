extends RefCounted
## Automatic recovery, paged manual files and rotating quicksaves.
const Campaign = preload("res://src/progress.gd")
const DIR := "user://"
const KEPT := 5
const PREFIX := "ant_games_before_race_"

static func latest(dir: String = DIR) -> String:
	return dir.path_join(Campaign.SAVE_PATH.get_file())

static func _before(race: int, dir: String) -> String:
	return dir.path_join("%s%d.json" % [PREFIX, race])

static func _races(dir: String) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for file in DirAccess.get_files_at(dir):
		if file.begins_with(PREFIX) and file.ends_with(".json"):
			var race := file.trim_prefix(PREFIX).to_int()
			if race > 0 and file == _before(race, dir).get_file():
				out.append(race)
	out.sort()
	return out

## Written at the grid. Saves from a timeline that has been replayed are dropped.
static func checkpoint(campaign, dir: String = DIR) -> void:
	var race: int = campaign.races + 1
	if not campaign.save_campaign(_before(race, dir)):
		return
	for other in _races(dir):
		if other > race or other <= race - KEPT:
			DirAccess.remove_absolute(_before(other, dir))

## [{path, name, land}], newest first. A colony with no land left is not offered.
static func listed(dir: String = DIR) -> Array:
	var names := [[latest(dir), "Latest save"]]
	var races := _races(dir)
	races.reverse()
	for race in races:
		names.append([_before(race, dir), "Before race %d" % race])
	var out: Array = []
	for entry in names:
		var campaign := Campaign.new()
		# The latest save may still be in the old version's file.
		var path: String = entry[0]
		if dir == DIR and path == latest(dir):
			path = Campaign.SAVE_PATH
		if campaign.load_campaign(path) and campaign.land > 0:
			out.append({"path": path, "name": entry[1], "land": campaign.land})
	return out

const SLOTS_PER_PAGE := 6
const MANUAL_PAGES := 9
const AUTO := 0
const QUICK := 1
const FIRST := 2

static func slot(page: int, index: int, dir := DIR) -> String:
	assert(page >= QUICK and page < FIRST + MANUAL_PAGES and index >= 0 and index < SLOTS_PER_PAGE)
	var kind := "quick" if page == QUICK else "manual"
	var number := maxi(page - FIRST, 0) * SLOTS_PER_PAGE + index + 1
	return dir.path_join("ant_games_%s_%02d.json" % [kind, number])

static func has_slots(dir := DIR) -> bool:
	for page in range(QUICK, FIRST + MANUAL_PAGES):
		for i in SLOTS_PER_PAGE:
			if FileAccess.file_exists(slot(page, i, dir)):
				return true
	return false

static func inspect_slot(path: String, title: String) -> Dictionary:
	var entry := {"path": path, "name": title, "valid": false, "occupied": false, "stamp": 0.0, "locked": false}
	var game := Campaign.new()
	entry.occupied = FileAccess.file_exists(path)
	entry.locked = FileAccess.file_exists(path + ".lock")
	if not game.load_campaign(path) or game.land <= 0:
		return entry
	var physical := path if entry.occupied else Campaign.LEGACY_PATH
	var stamp = game.mission.get("timestamp", FileAccess.get_modified_time(physical))
	entry.stamp = float(stamp) if Campaign._number(stamp) and stamp >= 0 and stamp < 253402300800 else 0.0
	entry.valid = true
	entry.occupied = true
	entry.land = game.land
	entry.races = game.races
	entry.image = game.mission.get("preview", "")
	return entry

static func page_entries(page: int, dir := DIR) -> Array:
	var result := []
	if page == AUTO:
		for item in listed(dir):
			result.append(inspect_slot(item.path, item.name))
		return result
	for i in SLOTS_PER_PAGE:
		var title := "Quick save" if page == QUICK else "File %02d" % ((page - FIRST) * SLOTS_PER_PAGE + i + 1)
		result.append(inspect_slot(slot(page, i, dir), title))
	if page == QUICK:
		result.sort_custom(func(a, b): return a.stamp > b.stamp)
	return result

static func quick_target(dir := DIR) -> String:
	var entries := page_entries(QUICK, dir)
	entries.reverse()
	for entry in entries:
		if not entry.locked:
			return entry.path
	return ""

static func lock_slot(path: String, locked: bool) -> bool:
	if not FileAccess.file_exists(path):
		return false
	if not locked:
		return DirAccess.remove_absolute(path + ".lock") == OK
	var marker := FileAccess.open(path + ".lock", FileAccess.WRITE)
	if marker == null:
		return false
	marker.close()
	return true

static func erase_slot(path: String) -> bool:
	return not FileAccess.file_exists(path + ".lock") and DirAccess.remove_absolute(path) == OK

## Keep the preview in the same atomic JSON write as the progress it depicts.
static func write_slot(game, path: String, preview: String, position: Vector3, travel := {}) -> bool:
	if path.is_empty() or game.land <= 0 or FileAccess.file_exists(path + ".lock"):
		return false
	var original: Dictionary = game.mission
	game.mission = original.duplicate()
	game.mission.timestamp = Time.get_unix_time_from_system()
	game.mission.preview = preview
	game.mission.travel = travel
	game.mission.resume_at = [position.x, position.y, position.z]
	var ok: bool = game.save_campaign(path)
	game.mission = original
	return ok

static func snapshot(view: Viewport) -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var image := view.get_texture().get_image()
	if image == null or image.is_empty():
		return ""
	image.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	return Marshalls.raw_to_base64(image.save_jpg_to_buffer(0.82))
