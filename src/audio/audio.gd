extends RefCounted
## Static audio facade. Safe to call from anywhere, including headless tests:
## unknown ids are ignored. Ids are listed in docs/ARCHITECTURE.md.

static func music(_id: StringName, _fade: float = 1.5) -> void:
	pass

static func stop_music(_fade: float = 1.5) -> void:
	pass

static func ambience(_id: StringName, _fade: float = 2.0) -> void:
	pass

## Play a one-shot; pass a world position (Vector3) for positional sound.
static func sfx(_id: StringName, _at: Variant = null, _volume_db: float = 0.0) -> void:
	pass
