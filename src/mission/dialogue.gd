extends Node
## Plays a conversation written as data. A scene is a list of steps, read in
## order. Step keys:
##   who, say        speaker id and line        mood, act   face and gesture
##   ask             list of options: {say, to, ...} chosen by the player
##   if              conditions that must all hold, or the step is skipped
##   id, to          a label, and where to go next ("end" closes the scene)
##   set, rel, take, give, note, call, sfx      effects, on steps and options
## An option with `each` is repeated for every part in that list, as {part}.
signal opened(scene: String)
signal line(step: Dictionary, text: String, options: Array)
signal closed(scene: String)

## query(name) -> Variant answers conditions; effect(name, value) applies one.
var query: Callable
var effect: Callable
var scenes: Dictionary = {}
var active: bool = false
var scene_id: String = ""
var step_index: int = 0
var options: Array = []
var values: Dictionary = {}
const EFFECTS := ["set", "rel", "take", "give", "note", "sfx", "call"]

func start(id: String, extra: Dictionary = {}) -> bool:
	if not scenes.has(id):
		push_warning("No such conversation: " + id)
		return false
	if active:
		stop()
	scene_id = id
	values = extra
	active = true
	step_index = -1
	opened.emit(id)
	_next()
	return true

func advance() -> void:
	if active and options.is_empty():
		_leave(_steps()[step_index])

func choose(index: int) -> void:
	if not active or index < 0 or index >= options.size():
		return
	var picked: Dictionary = options[index]
	options = []
	if picked.has("part"):
		values["part"] = picked.part
	var here := scene_id
	_apply(picked)
	# An effect may close this scene or open another; do not talk over it.
	if active and scene_id == here:
		_leave(picked)

func stop() -> void:
	if not active:
		return
	active = false
	options = []
	closed.emit(scene_id)

func holds(conditions: Variant) -> bool:
	for condition in (conditions if conditions is Array else [conditions]):
		if not _holds_one(str(condition)):
			return false
	return true

func _steps() -> Array:
	return scenes[scene_id]

func _leave(from: Dictionary) -> void:
	var target := str(from.get("to", ""))
	if target == "end":
		stop()
		return
	if target != "":
		for i in range(_steps().size()):
			if _steps()[i].get("id", "") == target:
				step_index = i - 1
				_next()
				return
		push_warning("%s has no step called %s" % [scene_id, target])
		stop()
		return
	_next()

func _next() -> void:
	step_index += 1
	while step_index < _steps().size() and _steps()[step_index].has("if") and not holds(_steps()[step_index]["if"]):
		step_index += 1
	if step_index >= _steps().size():
		stop()
		return
	var step: Dictionary = _steps()[step_index]
	var here := scene_id
	_apply(step)
	if not active or scene_id != here:
		return
	if not step.has("say") and not step.has("ask"):
		_leave(step)
		return
	options = _expand(step.get("ask", []))
	line.emit(step, fill(str(step.get("say", ""))), options)

func _expand(source: Array) -> Array:
	var result: Array = []
	for option in source:
		if option.has("if") and not holds(option["if"]):
			continue
		if option.has("each"):
			for part in query.call(option.each):
				var copy: Dictionary = option.duplicate(true)
				copy.part = part
				copy.say = str(copy.say).replace("{part}", _part_name(str(part)))
				result.append(copy)
		else:
			var copy: Dictionary = option.duplicate(true)
			copy.say = fill(str(copy.say))
			result.append(copy)
	return result

func fill(text: String) -> String:
	if not "{" in text:
		return text
	var shown := values.duplicate()
	if shown.has("part"):
		shown.part = _part_name(str(shown.part))
	for name in ["nth", "time", "frame", "wheels", "rumour", "tansy_line"]:
		if "{%s}" % name in text and not shown.has(name):
			shown[name] = query.call(name)
	return text.format(shown)

static func _part_name(kind: String) -> String:
	return str({"Twig": "twigs", "Button": "buttons", "Cap": "bottle caps", "Washer": "washers", "Leaf": "leaf", "Matchstick": "matchstick", "Thread": "thread", "Seed": "winged seeds", "Spring": "spring"}.get(kind, kind.to_lower()))

func _apply(source: Dictionary) -> void:
	for name in EFFECTS:
		if source.has(name):
			var value: Variant = source[name]
			if value is String:
				value = fill(value) if name == "note" else (str(values.get("part", "")) if value == "{part}" else value)
			effect.call(name, value)

func _holds_one(text: String) -> bool:
	if text.begins_with("!"):
		return not _truthy(query.call(text.substr(1)))
	for operator in ["!=", ">=", "<=", "=", "<", ">"]:
		if operator in text:
			var sides := text.split(operator, true, 1)
			var left: Variant = query.call(sides[0])
			match operator:
				"=": return str(left) == sides[1]
				"!=": return str(left) != sides[1]
				">=": return float(left) >= float(sides[1])
				"<=": return float(left) <= float(sides[1])
				"<": return float(left) < float(sides[1])
				_: return float(left) > float(sides[1])
	return _truthy(query.call(text))

static func _truthy(value: Variant) -> bool:
	return value != null and str(value) not in ["", "false", "0", "[]", "{}"]
