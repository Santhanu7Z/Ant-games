# What the owner wants

Decisions so far, newest last. Later ones win.

1. A polished vertical slice of the full brief: Pip, five colonies, open backyard, first mission, cart building, racing, combat, and an automatic 2-3 minute opening with no button presses, floating names or intrusive interface.
2. Work is split between reusable agents running in parallel. Nothing runs on the owner's computer. All progress goes to GitHub.
3. A command room shows each agent as a worker at a desk with its latest output: `tools/command_room/index.html`, published as a Claude artifact that only Claude can update. Astra records progress in the area notes and Claude copies it over.
4. The old look was rejected outright. Visuals must be stunning, without compromise, and pass a strict judge who does nothing else.
5. Target: **It Takes Two, at least as good.** References are a floor. Improve on them and never copy characters or places.
6. Pip must look seriously cool, and every named character needs a unique design.
7. **The music is approved. Do not change it.**
8. Narration script and voice rejected three times: first as bad, then as "too AI, too rhyming and poetic", then as needing more polish. The owner gave the opening of Avatar: The Last Airbender as inspiration (identified from a fan page; the video could not be opened). The current script is version 4 in `docs/NARRATION.md`. **Accepted for now** (26 December): leave it alone until a build is done, then the owner will update it. Its writing rules cover all dialogue.
9. Claude and ChatGPT Astra take turns and must not collide. See `AGENTS.md`.
10. Vehicles are built from things found in a backyard. The owner's examples (plastic spoon base, broken toy parts, plastic wrap as a sail) are **only examples; do not limit finds to them**. Collected parts and how they are assembled both shape the vehicle, with a lot of variation. Design: `docs/VEHICLES.md`. This replaces the fixed three-slot carts.
11. Only run an agent while it has work. Start it when a task is ready, let it stop when done or waiting, and never keep one running to wait or poll.
12. The size of everything must make sense and stay consistent. 1 unit = 1 cm: `docs/SCALE.md`.
13. Narrator voice (Juniper): **Bella, "for now"** (26 December). Heart and Sarah remain as auditions.
14. Some ants may have hair and facial hair (26 December), where it suits the character and does not hurt the look. Optional, never a rule for everyone; it is there to make characters more interesting and distinct.
15. Always prefer visual quality over simple savings (26 December). The garden's cost, 3.6 million triangles in the opening view, is accepted as it is: do not cut it. Triangle budgets elsewhere are guides, not limits.
16. Give Pip a distinctive tuft of hair in addition to his bristle brows (26 December). Keep his antennae and expression readable.

17. Expand the playable backyard to at least ten times its previous area while keeping centimetre scale. Remove the picnic ice cream. Matchstick walls, posts and substantial leaves should have physical presence. Pip’s cloth must clear his body throughout third-person movement.
18. Give the race a wide, original cross-country course through varied surfaces and uneven ground. An ideal single lap should take at least two minutes. Vehicle builds should handle terrain differently. Allow racers on both sides to sabotage rivals. Give the player a way to unequip the cart.
19. When Pip is leading near the first finish, a pigeon swoops down, blows him off course, eats a rival and flies away. Pip loses that race. Losing all territory ends the game.
20. Start on a main menu with New Game and Load Game. Play the opening cinematic when the player chooses New Game. Allow for future Pip appearance customization.
21. Use procedural instancing, PBR textures, planar reflections, volumetric light, color grading and emissive bloom where they improve the scene. Verify changes against the judge and previously approved views.
22. After Game Over the player returns to the main menu and chooses which save to load (27 December).
23. The pigeon eats the big black ant, Onyx. He is dead and there is no coming back (27 December; replaces the earlier "returns for now").
24. The first race is one lap. Lap counts for later races have not been decided.
25. Race tracks should take after distinctive real circuits: long straights, hairpins, chicanes and S-bends (27 December, reference maps attached in chat). Inspiration only; never copy one.
26. No matchstick barriers along the race course; they look ugly (27 December).
27. The menu backdrop is the picture the owner supplied (27 December).
28. **The full story is decided: `docs/STORY.md`** (27 December). It replaces the older lore wherever they disagree. Conversion plan and conflicts: `docs/STORY_PLAN.md`.
29. This answers who leads the carpenters after Onyx is eaten: Sergeant Burl.
30. **Opening script version 6 is approved** (27 December): `docs/NARRATION.md`, recorded with Bella. It replaces version 4 (item 8). Version 5 was rejected: "too rhyming poetic, people should clearly get the picture of what happens".
31. **Clarity comes first in all writing** (27 December). Say plainly who did what and why, in full sentences. No atmospheric asides, clever understatement or hints the player has to decode.
32. Creature fights stay as they are for now; Pip can still kill creatures (27 December). May change later.
33. Owner-approved without a full judge pass (29 December): the pigeon, Onyx's cart, Ember's cart, the pencil and maple-key finds. The race view is accepted as it is for now.
34. The pigeon is a white rock dove, true size: about 33 cm long, 62 to 68 cm wingspan. Spend as many triangles on it as it needs (29 December).
35. No ice cream anywhere, the opening included (29 December; replaces the fallen scoop of the older script).
36. All areas are merged for an Act I playtest on Windows (29 December). Windows only; no Mac or Linux builds for now.
37. Background ants must hold up beside the leads: real character models in their colony's own design, never placeholder balls and tubes (29 December). What is on screen must match what the narrator is saying at that moment.
38. The dark Commander is owner-approved without a judge pass (29 December). He is the one in the opening, and he must read dark there.
39. Driving is never steered for the player (29 December). Holding straight must run off the road and never win; over the edge the cart falls and is set back. Driving should be somewhat harder overall, but winnable.
40. What stops Pip must be visible, and what looks solid must be solid: lily pads, stairs, walls (29 December).
41. The film shows the very thing being said: the tree when she says tree, the branches when they fight in the branches. War means blows that land, not ants standing about. Nobody clips through anything or floats (29 December).

42. Leafcutters live in the oak. Keep the workshop a spacious supply stop, with clear room for towing and some distance between destinations. Allow assembled carts to drive in the yard. Race prizes and hazards belong only in races (30 December).

## Campaign decisions

These rules supersede earlier competition roadmaps. See [the story](../STORY.md) and [the progression table](../STORY_PLAN.md#territory-progression). They describe the approved design, including future work.

43. There are **10 territories**. Pip starts with **2**, the Great Oak and the ground settlement at Clover Commons. The scripted Race 1 pigeon ambush kills Onyx and gives Ember the win. Pip loses the ground settlement and keeps **1**, the Great Oak, for the last stand. Zero still ends the run.
44. Choose **Easy, Normal or Hard** at run start or in the pause menu. Difficulty scales rivals, creatures and patrols. The first loss and competition thresholds stay fixed.
45. Switch territory bouts as soon as the player holds **3, 6 or 8**. Holding **10** triggers the planned endgame. Prior activities remain permanently unlocked for free play, even after territory losses.
46. **Act I · 1 → 3.** Land Cart Races use the 3,528 cm backyard course.
47. **Act II · 3 → 6.** Paddy Canal Boat Races use a separate map through the Great Oak root tunnel under the rear fence. The stream flows through terraced rice paddies in all weather. Build at Lotus Landing and rescue Vesper with Juniper in the Reed Maze before racing. Three one-way runs finish at the reeds, beyond the sluices and wheel, then below the Long Drop at the river (2,120 / 4,440 / 6,480 cm, about six minutes for the full run). Plots 4–6 are settlement rights on the far bank. The canals remain neutral.
48. **Act III · 6 → 8.** Aerial Creature-Riding Races pair Pip with Vesper the Monarch butterfly, Ember with a wasp, and rival colonies with flyers such as dragonflies, bumblebees and moths. Customize Vesper’s humane, lightweight gear at Juniper’s bench. Options include spider-silk harness and reins, bark chest and wing guards, a leaf wind-visor and pollen pouches. Keep wings and breathing free. Follow [SCALE.md](../SCALE.md) for every creature, fitting and course. One unit equals one centimetre.
49. **Tree Gliding** from the Great Oak is a free-roam toy only. Let Pip make custom leaf, feather, plastic-wrap and paper gliders. Moss remains his loyal scout friend and mentor for yard combat and deflects.
50. **Act IV · 8 → 10.** The 3-Stage Backyard Triathlon is one continuous finale, Land Cart → Waterways Boat → Aerial Creature Mount. Bring all three builds, upgrades and skills into a single result. At ten territories the Games end and the celebration starts the remaining [story](../STORY.md), including exile, the alliances and the final choice.
51. Outside territory bouts, invite friends to any unlocked activity. Moss, Juniper, Mint, Vale, Vesper and other friends accept according to their individual relationship points with Pip. Fire Ants are excluded. Friendly results never change holdings.

## Open questions
- Whether co-op split screen is wanted. Assumed no.

- 31 December: running and jumping must work with the trolley on the rope too. A full screen option.

## Reference pictures
Not in the repository, because they are other people's work. Ask the owner to attach them: five It Takes Two frames (characters close up, frog taxi, spider riders, toy castle, garden path) and two others (bug-scale daylight, backyard sunset). Pip's concept is `docs/approved-pip.webp`.
- 31 December: far things must look good, not blurred; walls must be solid from every side; make it faster without losing looks or gameplay.
- 1 January: the pigeon is approved as a model, but its scene was "trash, rushed". It must be a very cinematic moment with time to take it in: Pip blasted by the gust, Onyx terrified, Ember blitzing past, each given their own time. No new Windows build until asked.
