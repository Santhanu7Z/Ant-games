extends RefCounted
## The saves Load Game offers: the running one, and one from before each of the
## last few races.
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

## [{path, text}], newest first. A colony with no land left is not offered.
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
			out.append({"path": path, "text": "%s, %d of 9 plots" % [entry[1], campaign.land]})
	return out
