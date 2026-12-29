extends RefCounted
## Campaign state and save format. Losing the last plot ends the game.
## Version 1 held land, races, wins and xp. Version 2 adds choices, colony
## relations, the journal and the state of the mission in hand. Version 3 is
## the owner's Act I: three plots, one after the first race, three again.
const VERSION: int = 3
const SAVE_PATH: String = "user://ant_games_campaign_v2.json"
const LEGACY_PATH: String = "user://ant_games_campaign_v1.json"
const JOURNAL_LIMIT: int = 60
const Rules = preload("res://src/rules.gd")
const Colonies = preload("res://src/mission/colonies.gd")
var land: int = 3
var races: int = 0
var wins: int = 0
var xp: int = 0
var best_time: float = 0.0
var flags: Dictionary = {}
var colonies = Colonies.new()
var journal: Array = []
## started, built, inventory, cargo, design: owned by the quest script.
var mission: Dictionary = {}

func apply_result(rank: int) -> void:
	var settled: bool = flags.get("carts_won", false)
	land = Rules.territory_after(land, rank == 1, races, settled)
	races += 1
	if rank == 1:
		wins += 1
		xp += 35
		flags.carts_won = true
	else:
		xp += 10

func region_open(required_land: int) -> bool:
	return land >= required_land

## kind: "pip" for something Pip did, "world" for news from elsewhere.
func note(text: String, kind: String = "pip") -> void:
	if text == "":
		return
	journal.append({"text": text, "kind": kind, "race": races})
	if journal.size() > JOURNAL_LIMIT:
		journal.pop_front()

func to_data() -> Dictionary:
	return {
		"version": VERSION, "land": land, "races": races, "wins": wins, "xp": xp, "best_time": best_time,
		"flags": flags, "colonies": colonies.to_data(), "journal": journal, "mission": mission
	}

func save_campaign(path: String = SAVE_PATH) -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_data()))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) == OK

func load_campaign(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return load_campaign(LEGACY_PATH) if path == SAVE_PATH else false
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return false
	data = migrate(data)
	if data.is_empty():
		return false
	land = clampi(int(data.get("land", 3)), 0, 9)
	races = maxi(0, int(data.get("races", 0)))
	wins = clampi(int(data.get("wins", 0)), 0, races)
	xp = maxi(0, int(data.get("xp", 0)))
	best_time = maxf(0.0, float(data.get("best_time", 0.0)))
	flags = _dictionary(data.get("flags"))
	colonies.from_data(_dictionary(data.get("colonies")))
	journal = []
	var saved_journal: Variant = data.get("journal", [])
	if saved_journal is Array:
		for entry in saved_journal:
			if entry is Dictionary and entry.has("text"):
				journal.append({"text": str(entry.text), "kind": str(entry.get("kind", "pip")), "race": int(entry.get("race", 0))})
	mission = _dictionary(data.get("mission"))
	return true

## Bring any older save up to the current shape. Empty when it cannot be read.
static func migrate(source: Dictionary) -> Dictionary:
	var data := source.duplicate(true)
	var version := int(data.get("version", 0))
	if version < 1 or version > VERSION:
		return {}
	if version == 1:
		var raced: int = maxi(0, int(data.get("races", 0)))
		data.flags = {}
		data.journal = []
		if raced > 0:
			# They have met everyone; do not make them sit through introductions.
			data.flags = {"met_juniper": true, "met_moss": true, "confronted": true, "first_race": true}
			data.journal = [{"text": "I drove in %d race%s for the leafcutters before I started this journal." % [raced, "" if raced == 1 else "s"], "kind": "pip", "race": raced}]
		data.colonies = {}
		data.mission = {}
		data.version = 2
	if int(data.version) == 2:
		_into_act_one(data)
		data.version = 3
	return data

## Races used to be worth one plot each, up to nine. Whoever has won one is
## past Act I and holds its three plots; whoever has only lost has one left.
static func _into_act_one(data: Dictionary) -> void:
	var held := int(data.get("land", 3))
	var raced := int(data.get("races", 0))
	if raced <= 0 or held <= 0:
		return
	var flags := _dictionary(data.get("flags"))
	if int(data.get("wins", 0)) > 0:
		data.land = Rules.CARTS_WIN
		flags.carts_won = true
		flags.act_one_told = true
	else:
		data.land = Rules.LAST_PLOT
	data.flags = flags

static func _dictionary(value: Variant) -> Dictionary:
	return value.duplicate(true) if value is Dictionary else {}
