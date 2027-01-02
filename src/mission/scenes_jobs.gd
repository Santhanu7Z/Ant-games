extends RefCounted

const SCENES := {
	"job_moss_0": [
		{"who":"moss", "say":"Pip. How fast can your cart get to yesterday?"},
		{"who":"pip", "say":"Depends. What did you forget?"},
		{"who":"moss", "say":"Suncomb's leaf crafts and clothes. I slept on the parcel last night. Thought it was my pillow."},
		{"who":"moss", "say":"Get it to Ezra at the Wax Window before our Queen checks the ledger? I'll pay 25 marks.", "ask":[
			{"say":"Load it up. I'll bring his receipt.", "call":"job_moss", "to":"end"},
			{"say":"Give me a minute.", "to":"end"}]},
	],
	"job_moss_1": [
		{"who":"ezra", "say":"Ezra, Suncomb guard. Leaf baskets, six jackets… all here. Where's Moss? Why are you doing his work?"},
		{"who":"pip", "say":"He's guarding the Oak. I'm making sure your jackets get here before the rain."},
		{"who":"ezra", "say":"Good answer. Here's his receipt. Come back when you're free. I've got work for a driver who can keep a secret.", "call":"job_moss"},
	],
	"job_moss_2": [
		{"who":"pip", "say":"Signed by Ezra. You owe me a pillow."},
		{"who":"moss", "say":"And my hide. Here's 25 marks and my scout braid. Ezra sent word he's hiring at Suncomb.", "mood":"happy", "call":"job_moss"},
	],
	"job_ezra_0": [
		{"who":"ezra", "say":"Our guards' cuffs leak. Can Juniper seal a sample with this beeswax? Bring it back and I'll pay 35 marks.", "ask":[
			{"say":"I'll take the wax to her.", "call":"job_ezra", "to":"end"},
			{"say":"Another day.", "to":"end"}]},
	],
	"job_ezra_1": [
		{"who":"juniper", "say":"Warm the wax, pinch the seam… there. See how the water beads up? Take this cuff back to Ezra.", "call":"job_ezra"},
	],
	"job_ezra_2": [
		{"who":"ezra", "say":"I dipped it right up to my elbow. Dry as pollen! Here are your 35 marks. Thank Juniper for me.", "call":"job_ezra"},
	],
	"job_dock_0": [
		{"who":"dock", "say":"Is the path above the pond dry enough for the little ones? I'll pay 15 marks if you check.", "ask":[
			{"say":"I'll walk the trail.", "call":"job_dock", "to":"end"},
			{"say":"Maybe later.", "to":"end"}]},
	],
	"job_dock_2": [
		{"who":"dock", "say":"Dry already? I'll fetch the children. Here's your 15 marks.", "call":"job_dock"},
	],
}
