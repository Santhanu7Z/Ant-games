extends RefCounted
## The evenings of Act I at Juniper's bench. Pip loves her and is afraid to
## say so. `evening` opens the rebuilding after the lost race, `evening_late`
## follows it, `act_one` closes the act once the races are won.

const SCENES := {
	"evening": [
		{"who": "juniper", "say": "Dad's gone to bed. He left some food for you, and he said you shouldn't blame yourself.", "mood": "neutral"},
		{"who": "pip", "say": "He's always been kind to me. He took me in when my dad died, and he didn't have to."},
		{"who": "juniper", "say": "Of course he did. You're part of our family.", "mood": "happy"},
		{"who": "pip", "say": "I lost the settlement today, Juniper. If I lose the next race, we lose the tree.", "mood": "sad"},
		{"if": ["onyx_dead"], "who": "juniper", "say": "You were winning until that pigeon blew you off the track. You can beat Ember. You nearly did it today."},
		{"if": ["!onyx_dead"], "who": "juniper", "say": "You drove well. The cart was too slow, and that's something we can fix. You can beat Ember."},
		{"id": "menu", "who": "pip", "ask": [
			{"say": "I keep thinking about the pigeon.", "to": "bird", "if": ["onyx_dead", "!asked_bird"]},
			{"say": "What will we do if I lose?", "to": "lose", "if": ["!asked_lose"]},
			{"say": "Would my dad be ashamed of me?", "to": "dad", "if": ["!asked_dad"]},
			{"say": "Is the Queen angry with me?", "to": "queen", "if": ["!asked_queen"]},
			{"say": "Let's rebuild the cart.", "to": "work"}]},
		{"id": "bird", "who": "juniper", "say": "So do I. It ate Onyx right in front of us. I was scared that it would take you as well.", "mood": "sad", "set": {"asked_bird": true}},
		{"who": "pip", "say": "I'm all right. I'm glad you were there.", "to": "menu"},
		{"id": "lose", "who": "juniper", "say": "The whole colony would have to leave and find somewhere else to live. It would be very hard on the children.", "mood": "sad", "set": {"asked_lose": true}},
		{"who": "juniper", "say": "I'm scared too, Pip. But I'd rather have you driving for us than anyone else.", "mood": "neutral", "to": "menu"},
		{"id": "dad", "who": "juniper", "say": "No. My dad knew him well, and he says your dad hated the war. He only fought because Ember attacked our home.", "set": {"asked_dad": true}},
		{"who": "juniper", "say": "You're protecting the same home, and you're doing it without killing anyone. I think he'd be proud of you.", "mood": "happy", "to": "menu"},
		{"id": "queen", "who": "juniper", "say": "No. She came to see me this evening to ask how you were. She still believes that you can win this.", "mood": "happy", "set": {"asked_queen": true}, "to": "menu"},
		{"id": "work", "who": "juniper", "say": "Good. We've got all night, and I've got some ideas for making it faster. Come and help me.", "mood": "happy", "set": {"evening_told": true}, "to": "end"},
	],
	"evening_late": [
		{"who": "juniper", "say": "It's finished. This is much better than the first cart. I think it's fast enough to beat Ember.", "mood": "happy"},
		{"who": "pip", "say": "I couldn't have done any of this without you.", "mood": "happy"},
		{"who": "juniper", "say": "I like building things with you. We've done it since we were little."},
		{"who": "pip", "ask": [
			{"say": "[Tell Juniper that you love her]", "to": "tell", "set": {"nearly": "tell"}},
			{"say": "[Don't say anything yet]", "to": "quiet", "set": {"nearly": "quiet"}}]},
		{"id": "tell", "who": "pip", "say": "Juniper, there's something I've wanted to tell you for a long time."},
		{"who": "juniper", "say": "What is it?", "mood": "surprised"},
		{"who": "pip", "say": "I... I think the back wheel's a bit loose.", "mood": "sad"},
		{"who": "juniper", "say": "Oh. I'll check it before the race. Was that really what you wanted to tell me?"},
		{"who": "pip", "say": "Yes. That was it.", "mood": "sad", "note": "We rebuilt the cart tonight. I tried to tell Juniper that I love her, but I was too scared. If she doesn't feel the same, I could lose my best friend.", "to": "bed"},
		{"id": "quiet", "who": "juniper", "say": "You've gone quiet. Are you worried about the race?", "mood": "neutral"},
		{"who": "pip", "say": "Yes. It's just the race.", "mood": "sad", "note": "We rebuilt the cart tonight. I wanted to tell Juniper that I love her, but I didn't dare. If she doesn't feel the same, I could lose my best friend."},
		{"id": "bed", "who": "juniper", "say": "Get some sleep, Pip. You have to win our land back in the morning.", "mood": "happy", "to": "end"},
	],
	"act_one": [
		{"who": "moss", "shot": "party", "say": "You did it, Pip! You beat Ember, and we hold three plots now!", "act": "cheer", "mood": "happy"},
		{"who": "juniper", "say": "The seven workers are home too. Their families are up in the tree with them now.", "mood": "happy"},
		{"who": "dock", "say": "Pip, I owe you an apology. I said you were a coward because you wouldn't fight.", "mood": "sad"},
		{"who": "dock", "say": "I was wrong. You saved our home, and nobody had to die for it.", "mood": "happy"},
		{"who": "pip", "ask": [
			{"say": "Thank you, Dock.", "to": "queen"},
			{"say": "Juniper did as much as I did.", "to": "credit"}]},
		{"id": "credit", "who": "dock", "say": "Then I thank you both.", "mood": "happy"},
		{"id": "queen", "who": "moss", "say": "The Queen wants to thank you herself. She's holding a dinner for you up in the tree tonight.", "mood": "happy"},
		{"who": "moss", "say": "Boats next. Ember says even a flood won't scare her off. After what happened to her people…", "mood": "neutral"},
		{"who": "pip", "say": "We haven't got a boat."},
		{"who": "juniper", "say": "Remember racing leaves as kids? Bring some curled bark to my bench. We'll build a boat, then take the root tunnel to Lotus Landing.", "mood": "happy"},
		{"who": "moss", "say": "I'll go up and tell the Queen that you're coming.", "act": "wave", "mood": "happy"},
		{"who": "juniper", "say": "I'm really proud of you, Pip. I was so scared during that race that I forgot to breathe.", "mood": "happy"},
		{"who": "pip", "ask": [
			{"say": "[Tell Juniper that you love her]", "to": "tell"},
			{"say": "Will you sit with me at dinner?", "to": "sit"}]},
		{"id": "tell", "who": "pip", "say": "Juniper, I... I'm really glad you're my friend.", "mood": "sad"},
		{"who": "juniper", "say": "I'm glad too. Come on, they're waiting for us.", "mood": "happy", "to": "last"},
		{"id": "sit", "who": "juniper", "say": "Of course I will. I always sit with you. Come on, they're waiting for us.", "mood": "happy"},
		{"id": "last", "set": {"act_one_told": true}, "note": "We beat Ember and got our land back. The next races are in the paddy canals. I still haven't told Juniper that I love her.", "to": "end"},
	],
}
