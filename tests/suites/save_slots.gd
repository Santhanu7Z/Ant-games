extends RefCounted
const Saves = preload("res://src/saves.gd")
const Campaign = preload("res://src/progress.gd")
const Browser = preload("res://src/ui/save_browser.gd")

func run(t, tree) -> void:
	var dir := "user://test_slots_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var game := Campaign.new()
	game.mission = {"started": true, "inventory": {"button": 4}}
	game.flags.met_moss = true
	var at := Vector3(12, 3, -5)
	var manual := Saves.slot(Saves.FIRST, 0, dir)
	var last := Saves.slot(Saves.FIRST + 8, 5, dir)
	t.check(not Saves.has_slots(dir) and manual != last, "empty manual library spans nine distinct pages")
	t.check(Saves.write_slot(game, manual, "preview", at, {"health": 54.0}) and Saves.has_slots(dir), "first manual save enables Load Game without autosave")
	t.check(not game.mission.has("resume_at") and not game.mission.has("preview"), "snapshot metadata stays out of the active campaign")
	var copy := Campaign.new()
	t.check(copy.load_campaign(manual) and copy.mission.travel.health == 54.0 and copy.flags.met_moss and copy.mission.inventory.button == 4 and copy.mission.resume_at == [12.0, 3.0, -5.0], "manual save round-trips position, inventory and story")
	var entries := Saves.page_entries(Saves.FIRST, dir)
	t.check(entries.size() == 6 and entries[0].image == "preview" and entries[0].stamp > 0 and not entries[1].occupied, "file cards have dates, previews and empty spaces")
	t.check(Saves.lock_slot(manual, true) and not Saves.erase_slot(manual) and not Saves.write_slot(game, manual, "", at), "locked manual files resist both delete and overwrite")
	game.flags.met_moss = false
	game.save_campaign(Saves.latest(dir))
	Saves.checkpoint(game, dir)
	t.check(Saves.page_entries(Saves.AUTO, dir).size() == 2 and copy.load_campaign(manual) and copy.flags.met_moss, "autosaves and race checkpoints never overwrite manual files")
	var used := []
	for i in 6:
		var target := Saves.quick_target(dir)
		used.append(target)
		game.xp = i
		Saves.write_slot(game, target, "", at)
	var quick := Saves.page_entries(Saves.QUICK, dir)
	t.check(quick.all(func(row): return row.valid) and copy.load_campaign(quick[0].path) and copy.xp == 5, "six quicksaves ordered newest first")
	t.check(Saves.quick_target(dir) == used[0] and Saves.lock_slot(used[0], true) and Saves.quick_target(dir) == used[1], "rotation skips a locked oldest quicksave")
	for path in used:
		Saves.lock_slot(path, true)
	t.check(Saves.quick_target(dir) == "" and not Saves.write_slot(game, "", "", at), "all locked quicksaves stop rotation safely")
	t.check(Saves.lock_slot(manual, false) and Saves.erase_slot(manual) and not FileAccess.file_exists(manual), "unlock permits deletion")
	var view := Browser.new()
	view.directory = dir
	tree.root.add_child(view)
	view.open(null)
	view.display(Saves.QUICK)
	t.check(view.page == Saves.QUICK and view.layout.is_visible_in_tree(), "title browser presents quicksave cards")
	var requested := []
	view.load_requested.connect(func(path): requested.append(path))
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	view._input(pad)
	t.check(requested == [quick[0].path], "controller A activates the focused quicksave exactly once")
	Saves.lock_slot(used[0], false)
	view._request("Delete", Saves.inspect_slot(used[0], "Quick save"))
	t.check(view.dialog != null and FileAccess.file_exists(used[0]), "deletion waits for confirmation")
	view._cancel()
	t.check(view.dialog == null and FileAccess.file_exists(used[0]), "cancel preserves the file")
	view.queue_free()
	await tree.process_frame
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
