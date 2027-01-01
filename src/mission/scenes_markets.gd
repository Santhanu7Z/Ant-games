extends RefCounted
## Trading inventory is deliberately deferred. Every counter offers local knowledge.
const SCENES := {
	"market_leafcutter": [
		{"who": "host_leafcutter", "say": "Put your offcuts in the basket. A scrap too small for a roof still feeds the garden.", "ask": [
			{"say": "Why is the table round?", "to": "custom"},
			{"say": "Which way from here?", "to": "road"},
			{"say": "Leave the counter.", "to": "end"}]},
		{"id": "custom", "who": "host_leafcutter", "say": "Every path down the oak ends here. We cut from both sides so the carriers can keep moving.", "to": "end"},
		{"id": "road", "who": "host_leafcutter", "say": "Follow the roots north to the trunk. The stairs wind up to the homes above."},
	],
	"market_weaver": [
		{"who": "host_weaver", "say": "Mind the loose stitch. It opens this awning when the afternoon wind gets up.", "ask": [
			{"say": "Why hang the stalls?", "to": "custom"},
			{"say": "Which way from here?", "to": "road"},
			{"say": "Leave the counter.", "to": "end"}]},
		{"id": "custom", "who": "host_weaver", "say": "A grape bunch can come down without warning. The whole market lifts on six silk lines.", "to": "end"},
		{"id": "road", "who": "host_weaver", "say": "The grape rows run west of the square. Follow the post road south for the low beds."},
	],
	"market_carpenter": [
		{"who": "host_carpenter", "say": "Set your weight on the crossbeam. The deck is soft between the nails.", "ask": [
			{"say": "Who built this square?", "to": "custom"},
			{"say": "Which way from here?", "to": "road"},
			{"say": "Leave the counter.", "to": "end"}]},
		{"id": "custom", "who": "host_carpenter", "say": "Everyone who uses it. See the paired cuts on that lintel? One for the builder, one for the last repair.", "to": "end"},
		{"id": "road", "who": "host_carpenter", "say": "The straight lane runs south to Gravel Run. Stay between the rails to miss the old nail heads."},
	],
	"market_fire": [
		{"who": "host_fire", "say": "Keep the middle clear. If the rain starts, this square is where we count heads.", "ask": [
			{"say": "Why the rings on the posts?", "to": "custom"},
			{"say": "Which way from here?", "to": "road"},
			{"say": "Leave the counter.", "to": "end"}]},
		{"id": "custom", "who": "host_fire", "say": "The bottom band marks the flood. The upper one marks the first night every family slept above it.", "to": "end"},
		{"id": "road", "who": "host_fire", "say": "The radishes grow west of here. Take the south road to reach the pollinators."},
	],
	"market_trapjaw": [
		{"who": "host_trapjaw", "say": "One strike opens a bout. Two strikes end it. At this counter, we leave the jaws shut.", "ask": [
			{"say": "Why the empty seats?", "to": "custom"},
			{"say": "Which way from here?", "to": "road"},
			{"say": "Leave the counter.", "to": "end"}]},
		{"id": "custom", "who": "host_trapjaw", "say": "Four stones for Mint’s sisters. Nobody takes their places, even on a crowded night.", "to": "end"},
		{"id": "road", "who": "host_trapjaw", "say": "Head north for the deck. South takes you to the long turn into the bee garden."},
	],
	"market_bee": [
		{"who": "host_bee", "say": "A message pressed into wax reads, ‘Leave the flight lane clear. Visitors gather by the comb.’", "ask": [
			{"say": "Read the dance marks.", "to": "custom"},
			{"say": "Which way from here?", "to": "road"},
			{"say": "Leave the counter.", "to": "end"}]},
		{"id": "custom", "who": "host_bee", "say": "The scoring fans out towards the flower beds. Each return stroke ends at the same little hexagon.", "to": "end"},
		{"id": "road", "who": "host_bee", "say": "West leads to the low beds. East follows the gravel. The central path points back to the race loop."},
	],
}
