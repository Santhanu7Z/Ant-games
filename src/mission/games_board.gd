extends CanvasLayer

const Games = preload("res://src/mission/games.gd")
const Contest = preload("res://src/mission/contest.gd")
const Sheet = preload("res://src/ui/games_sheet.gd")
const CHAPTERS := [
	["Firefly lanterns", "At the Great Oak the Queen raises a cup to Pip.\nBefore he can ask Juniper to dance, smoke pours up the stairs.\nEmber breaks the truce. The Queen dies defending her people."],
	["An open window", "Vesper catches Pip, Juniper and Moss on a burning branch.\nThe butterfly carries them into the house. Across the yard,\nEmber tells the other queens that a lantern fell."],
	["Three witnesses", "The friends follow a trail of crumbs back out of the kitchen.\nThey recover the weavers’ supplies, help the carpenters\nand show the trap-jaws Ember’s orders. Three queens join Pip."],
	["The stronghold", "The allies break through. Ember lays down her weapon.\nMoss looks at Pip. The decision is his."],
	["Home again", "The survivors crown Pip. He and Juniper marry, and together\nthey rebuild the settlement. The Games are open to friends."],
]
var world
var sheet := Sheet.new()
var sport := 0
var guest := 0
var choice := 0
var notice := ""
var rival := ""
var canals
var match_game: Contest
var chapter := -1
var friendly := false
var guests := []

func setup(owner_world) -> void:
	world = owner_world
	layer = 4
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.board = self
	hide()

func open(message := "") -> void:
	if world.guide.busy():
		return
	if world.state != "explore" or not world.quest.started or world.campaign.land <= 0:
		return
	world.state = "games"
	world.pip.can_move = false
	world.encounters.set_paused(true)
	world._refresh_hud()
	world._capture_mouse(false)
	world.hud.hush()            # a line still being said would lie over the board
	guests = Games.FRIENDS.filter(func(id): return Games.available(world.campaign, id))
	guest = mini(guest, guests.size() - 1)
	sport = mini(3, Games.sport(world.campaign.land))
	choice = 0
	chapter = -1
	notice = message
	show()
	sheet.queue_redraw()

func close() -> void:
	hide()
	world.state = "explore"
	world._resume()

func rows() -> Array:
	if chapter >= 0:
		return ["Spare Ember", "Execute Ember"] if chapter == 3 else ["Continue"]
	var c = world.campaign
	var id: String = guests[guest]
	var title: String = Games.SPORTS[Games.sport(c.land)]
	var action := "Compete   ·   " + title
	if c.land == 10:
		action = "Read the ending" if c.flags.has("verdict") else "Join the celebration"
	var options := [action,
		"Friendly   ‹   " + Games.SPORTS[sport] + "   ›",
		"Invite   ‹   %s    ·    %d pts  (5 needed)   ›" % [id.capitalize(), Games.points(c, id)],
		"Spend time with " + id.capitalize() + "    +1",
		"Play friendly   ·   no land at stake"]
	if sport == 2 or Games.sport(c.land) == 2:
		options.append("Wing   ‹   " + Contest.WINGS[c.glider[0]] + "   ›")
		options.append("Tail   ‹   " + Contest.TAILS[c.glider[1]] + "   ›")
		options.append("Rubber bands   ‹   " + Contest.BANDS[c.glider[2]] + "   ›")
	options.append("Return to the yard")
	return options

func key(code: int) -> void:
	if canals != null:
		var c = world.campaign
		match canals.key(code):
			"leave":
				_unload_canals()
				close()
			"rescue":
				if not c.flags.has("vesper"):
					c.flags.vesper = true
					c.award("vesper", 4)
					c.note("Juniper steadied the reed while I freed Vesper. She circled us twice before flying home.")
					world._save()
		return
	if world.state == "event":
		if code == KEY_ESCAPE:
			world.menus.set_paused(true)
		return
	var count := rows().size()
	var way := -1 if code in [KEY_LEFT, KEY_A] else 1
	if code == KEY_ESCAPE:
		close()
	elif code in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		choice = posmod(choice + (-1 if code in [KEY_UP, KEY_W] else 1), count)
	elif code in [KEY_ENTER, KEY_SPACE, KEY_E, KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
		var select := code in [KEY_ENTER, KEY_SPACE, KEY_E]
		var c = world.campaign
		if chapter >= 0:
			if select:
				_next_page()
		elif choice == count - 1:
			if select:
				close()
		elif choice == 1:
			sport = posmod(sport + way, mini(3, Games.sport(c.peak)) + 1)
		elif choice == 2:
			guest = posmod(guest + way, guests.size())
			notice = ""
		elif choice in [5, 6, 7]:
			var slot := choice - 5
			c.glider[slot] = posmod(c.glider[slot] + way, 3 if slot == 0 else 2)
			notice = [
				["Leaf balances turn and lift.", "Paper is fast and agile.", "Plastic wrap holds lift longer."][c.glider[0]],
				["Feathers steady turns.", "A folded paper tail adds speed."][c.glider[1]],
				["Flexible bands catch more lift.", "Tight bands turn harder."][c.glider[2]],
			][slot]
			world._save()
		elif select and choice == 3:
			c.award(guests[guest], 1)
			notice = "You shared a picnic with " + guests[guest].capitalize() + "."
			world._save()
		elif select:
			start(choice == 4)
	sheet.queue_redraw()

func _next_page() -> void:
	var c = world.campaign
	if chapter == 3 and not c.flags.has("verdict"):
		c.flags.verdict = "Spared" if choice == 0 else "Executed"
		c.note(c.flags.verdict + " Ember. We began rebuilding together.")
		world._save()
	chapter += 1
	if chapter == 3 and c.flags.has("verdict"):
		chapter += 1
	if chapter == CHAPTERS.size():
		chapter = -1
	choice = 0

func start(practice: bool) -> void:
	var c = world.campaign
	var kind := sport if practice else Games.sport(c.land)
	if kind == 4:
		chapter = 0
		return
	if practice and kind > Games.sport(c.peak):
		return
	if practice and not Games.accepts(c, guests[guest]):
		notice = guests[guest].capitalize() + " declined. Spend time together to reach 5 points."
		return
	if kind == 1 and not world.quest.seaworthy():
		notice = "Fit a hull at Juniper’s bench first  ·  Boat tab (V)"
		return
	if kind == 0 and not world.quest.built:
		notice = "Build your cart at Juniper’s bench first."
		return
	if kind == 0 and not world.quest.hitched and not world.trolley_in_reach():
		notice = "Bring the cart back first."
		return
	if not practice:
		world._checkpoint()
	if not practice and kind == 0 and not world.story.flag("act_one_told"):
		close()
		world.story.begin(world.story.grid_scene())
		return
	friendly = practice
	rival = guests[guest] if practice else "ember"
	if kind == 0:
		close()
		world.race_day.start(rival if practice else "")
		return
	if kind == 1:
		canals = load("res://src/canals/landing.tscn").instantiate()
		sheet.hide()
		add_child(canals)
		if "kit" in world.yard:
			canals.river.kit.quality = world.yard.kit.quality
		canals.setup(clampi((c.peak if practice else c.land)-3, 0, 2), world.quest.boat, Games.FACTORS[c.difficulty], not c.flags.has("vesper") and not practice, rival)
		world.state = "event"
		world._play(&"race")
		return
	match_game = Contest.new(kind, c.glider[0], c.glider[1], c.glider[2]) if kind == 2 else Contest.new(kind)
	world.state = "event"
	world._capture_mouse(true)
	world._play(&"race")

func _physics_process(delta: float) -> void:
	if world.state != "event":
		return
	var steer := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	if absf(Input.get_joy_axis(0, JOY_AXIS_LEFT_X)) > 0.2:
		steer = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var power := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	var guard := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	if canals != null:
		var result: int = canals.tick(delta, steer, power, guard)
		if result != 0:
			_unload_canals()
			finish(result == 1, 1)
		return
	match_game.step(delta, Games.FACTORS[world.campaign.difficulty], steer, power, guard)
	sheet.queue_redraw()
	if match_game.result != 0:
		finish(match_game.result == 1, match_game.sport)

func _unload_canals() -> void:
	canals.hide()
	canals.restore_yard()
	canals.queue_free()
	canals = null
	sheet.show()

func finish(won: bool, kind: int) -> void:
	var c = world.campaign
	var message := "%s  ·  %s won" % [Games.SPORTS[kind], "Pip" if won else rival.capitalize()]
	if friendly:
		c.award(rival, 1)
		message += "  ·  " + rival.capitalize() + " +1 friendship"
	else:
		c.compete(won)
		c.colonies.after_race(["leafcutter", "fire"] if won else ["fire", "leafcutter"], 1 if won else -1)
		message += "  ·  " + c.journal.back().text
		if kind == 1 and won:
			c.note(["Ember took the rapids alone. She wouldn't let us see her shake.", "Ember cut her own towline. Even her crew fell silent.", "Pip! Pip! The river carried their cheers. The Oak was a speck. Ember snapped her paddle."][c.land-4])
		if c.land == 8:
			message = "Moss: Guard when they strike, then release and counter."
	c.note(message)
	world._save()
	match_game = null
	world.state = "explore"
	world._play(&"victory" if won else &"defeat")
	open(message)
	if c.land == 10 and not friendly:
		chapter = 0
