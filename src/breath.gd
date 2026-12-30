extends RefCounted
## Lets a long piece of building work pause between steps, so the loading screen keeps moving
## and the system never thinks the game has hung. Off (tests, tools), everything runs in one go.
##
## In a loop:           if Breath.due(): await Breath.next(self)
## A node that builds in _ready() with pauses calls begin() first and end() last; whoever adds
## it writes  await Breath.add(self, node)  and goes on when it is finished.
const SPELL := 28      # milliseconds of work between pictures
static var on := false
static var share := 0.0      # of the loading done so far, for the screen
static var _open := 0
static var _since := 0

static func due() -> bool:
	return on and Time.get_ticks_msec() - _since > SPELL

static func next(node: Node) -> void:
	await node.get_tree().process_frame
	_since = Time.get_ticks_msec()

static func begin() -> void:
	_open += 1

static func end() -> void:
	_open -= 1

static func add(parent: Node, node: Node) -> void:
	var before := _open
	parent.add_child(node)
	while _open > before:
		await parent.get_tree().process_frame

## The work up to here is `part` of the whole.
static func reach(part: float) -> void:
	share = maxf(share, part)

static func start() -> void:
	on = true
	share = 0.0
	_open = 0
	_since = Time.get_ticks_msec()
