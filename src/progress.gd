extends RefCounted
## Campaign state and save format. Losing the last plot ends the game.
## Version 1 held land, races, wins and xp. Version 2 adds choices, colony
## relations, the journal and the state of the mission in hand. Version 3 is
## extended with optional Games fields for existing campaigns.
const VERSION: int = 3
const SAVE_PATH: String = "user://ant_games_campaign_v2.json"
const LEGACY_PATH: String = "user://ant_games_campaign_v1.json"
const JOURNAL_LIMIT: int = 60
const Finds = preload("res://src/mission/finds.gd")
const Rules = preload("res://src/rules.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Games = preload("res://src/mission/games.gd")
var land: int = 2
var peak := 2
var difficulty := 1
var hour := 8.0
var bonds := {}
# Wing, tail and rubber-band tension. These are Games workshop supplies.
var glider := [0, 0, 0]
var races: int = 0
var wins: int = 0
var marks := 0
var xp: int = 0
var best_time: float = 0.0
var flags: Dictionary = {}
var colonies = Colonies.new()
var journal: Array = []
## started, built, inventory, cargo, design: owned by the quest script.
var mission: Dictionary = {}

func award(id: String, amount: int) -> void:
	if id in Games.FRIENDS:
		bonds[id] = mini(100, bonds.get(id, 0) + amount)

func compete(won: bool) -> void:
	if land <= 0 or land >= Games.PLOTS.size():
		return
	var plot: String = Games.PLOTS[land if won else land - 1]
	land += 1 if won else -1
	peak = maxi(peak, land)
	note(("Won " if won else "Lost ") + plot + ".")
	if land >= 3:
		flags.carts_won = true

func apply_result(rank: int) -> void:
	var won := races > 0 and rank == 1
	if land < 3:
		compete(won)
	races += 1
	if won:
		wins += 1
		xp += 35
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
		"marks": marks, "hour": hour, "glider": glider, "peak": peak, "difficulty": difficulty, "bonds": bonds,
		"version": VERSION, "land": land, "races": races, "wins": wins, "xp": xp, "best_time": best_time,
		"flags": flags, "colonies": colonies.to_data(), "journal": journal, "mission": mission
	}

func save_campaign(path: String = SAVE_PATH) -> bool:
	var target := ProjectSettings.globalize_path(path)
	var temp := target + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var bytes := JSON.stringify(to_data()).to_utf8_buffer()
	file.store_buffer(bytes)
	file.flush()
	var written := file.get_error() == OK
	file.close()
	# Godot 4.3 store_buffer has no byte-count result. Check the closed file.
	if written and FileAccess.get_file_as_bytes(temp) == bytes and DirAccess.rename_absolute(temp, target) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false

func load_campaign(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return load_campaign(LEGACY_PATH) if path == SAVE_PATH else false
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()
	if error != OK or not json.data is Dictionary:
		return false
	var data := migrate(json.data)
	if data.is_empty():
		return false
	land = clampi(int(data.get("land", 2)), 0, 10)
	races = maxi(0, int(data.get("races", 0)))
	wins = clampi(int(data.get("wins", 0)), 0, races)
	xp = maxi(0, int(data.get("xp", 0)))
	marks = maxi(0, int(data.marks)) if _number(data.get("marks")) else 0
	best_time = maxf(0.0, float(data.get("best_time", 0.0)))
	if races == 0 and not data.has("peak") and land > 0:
		land = 2
	peak = clampi(int(data.peak), land, 10) if _number(data.get("peak")) else maxi(2, land)
	hour = fposmod(float(data.hour), 24.0) if _number(data.get("hour")) else 8.0
	difficulty = clampi(int(data.difficulty), 0, 2) if _number(data.get("difficulty")) else 1
	glider = [0, 0, 0]
	if data.get("glider") is Array and data.glider.size() == glider.size():
		for i in glider.size():
			if _number(data.glider[i]):
				glider[i] = clampi(int(data.glider[i]), 0, 2 if i == 0 else 1)
	bonds.clear()
	var saved_bonds := _dictionary(data.get("bonds"))
	for id in Games.FRIENDS:
		if _number(saved_bonds.get(id)):
			award(id, maxi(0, int(saved_bonds[id])))
	flags = _dictionary(data.get("flags"))
	if not flags.get("carts_won") is bool:
		flags.erase("carts_won")
	if not flags.get("remarks") is Array:
		flags.erase("remarks")
	var politics := _dictionary(data.get("colonies"))
	for field in ["relations", "holdings"]:
		var values := _dictionary(politics.get(field))
		for key in values.keys():
			if not _number(values[key]):
				values.erase(key)
		politics[field] = values
	if not _number(politics.get("turn")):
		politics.erase("turn")
	colonies.from_data(politics)
	journal = []
	var saved_journal: Variant = data.get("journal", [])
	if saved_journal is Array:
		for entry in saved_journal.slice(-JOURNAL_LIMIT):
			if entry is Dictionary and entry.get("text") is String:
				journal.append({"text": str(entry.text), "kind": str(entry.get("kind", "pip")), "race": int(entry.race) if _number(entry.get("race")) else 0})
	mission = _clean_mission(_dictionary(data.get("mission")))
	return true

## Bring any older save up to the current shape. Empty when it cannot be read.
static func migrate(source: Dictionary) -> Dictionary:
	var data := source.duplicate(true)
	for field in ["version", "land", "races", "wins", "xp", "best_time"]:
		if not _number(data.get(field, 0)):
			return {}
	var version := int(data.get("version", 0))
	if version < 1 or version > VERSION or version != data.version:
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

static func _number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value))

static func _clean_mission(saved: Dictionary) -> Dictionary:
	for key in ["started", "built", "hitched"]:
		if not saved.get(key) is bool:
			saved.erase(key)
	var spot: Variant = saved.get("parked")
	if not spot is Array or (not spot.is_empty() and (spot.size() != 2 or not _number(spot[0]) or not _number(spot[1]))):
		saved.erase("parked")
	# Preserve old slot names and wheel counts for Quest.modernise.
	var owned := _dictionary(saved.get("inventory"))
	for key in owned.keys():
		if not Finds.known(Finds.Build.id_of(key)) or Finds.Build.count_part(owned, key) == 0:
			owned.erase(key)
	if saved.has("inventory"):
		saved.inventory = owned
	if saved.has("cargo"):
		var cargo: Variant = saved.cargo
		saved.cargo = []
		if cargo is Array:
			for id in cargo:
				if id is String and Finds.known(Finds.Build.id_of(id)):
					saved.cargo.append(id)
	var plan: Variant = saved.get("design", {})
	if not plan is Dictionary or not _valid_plan(plan):
		saved.erase("design")
		if saved.has("built"):
			saved.built = false
	if saved.has("boat"):
		saved.boat = Finds.Boats.clean(saved.boat, owned, Finds.Build.Assembly.bill(saved.get("design",{})))
	return saved

static func _valid_plan(plan: Dictionary) -> bool:
	if plan.is_empty() or Finds.Build.is_old(plan):
		return true
	if not plan.get("base") is String or not Finds.is_base(plan.base) or not plan.get("parts") is Array:
		return false
	if not plan.get("lashing") is String or not Finds.is_lashing(plan.lashing):
		return false
	for part in plan.parts:
		if not part is Dictionary or not part.get("mount") is String:
			return false
		if not part.get("id") is String or not Finds.Catalogue.has(part.id):
			return false
		if not _number(part.get("slide", 0)) or not _number(part.get("turn", 0)):
			return false
	return true
