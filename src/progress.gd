extends RefCounted
## Campaign state and save format. The player's home zone is never forfeited.
const SAVE_PATH: String = "user://ant_games_campaign_v1.json"
const Rules = preload("res://src/rules.gd")
var land: int = 3
var races: int = 0
var wins: int = 0
var xp: int = 0

func apply_result(rank: int) -> void:
	races += 1
	if rank == 1:
		wins += 1
		land = Rules.territory_after(land, true)
		xp += 35
	else:
		land = Rules.territory_after(land, false)
		xp += 10

func region_open(required_land: int) -> bool:
	return land >= required_land

func save_campaign(path: String = SAVE_PATH) -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": 1, "land": land, "races": races, "wins": wins, "xp": xp}))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) == OK

func load_campaign(path: String = SAVE_PATH) -> void:
	if not FileAccess.file_exists(path):
		return
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or data.get("version") != 1:
		return
	land = clampi(int(data.get("land", 3)), 1, 9)
	races = maxi(0, int(data.get("races", 0)))
	wins = clampi(int(data.get("wins", 0)), 0, races)
	xp = maxi(0, int(data.get("xp", 0)))
