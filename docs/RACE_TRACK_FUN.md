# Spring bark grand prix

Pip is 1.5 cm tall. A puddle only 13 cm long spans several cart lengths. The 3,528.04 cm lap has four optional flights, four wall rides, two raised hairpin cuts, a narrow mud seam and a passing game that works between them. No new button is needed.

## What made the cut

- [Mushroom Gorge](https://www.mariowiki.com/Wii_Mushroom_Gorge) alternates ordinary road with bouncing routes. Give a driver a visible choice before takeoff and a useful safe line. Our launchers are curled bark with pollen stripes. A miss costs momentum instead of a reset.
- [Jump boosts](https://www.mariowiki.com/Trick) and [CTR power slides](https://www.playstation.com/en-us/games/crash-team-racing-nitro-fueled/) make the exit matter. Reward carrying speed and pointing straight on touchdown. Keep drift release separate and skip trick buttons and unlimited boost reserves.
- [Slipstreaming](https://www.mariowiki.com/Slipstream) makes following a rival interesting. Here the driver must steer out of the wake to collect. No rank lottery, extra weapon slot or magnetic steering.
- [Micro Machines](https://en.wikipedia.org/wiki/Micro_Machines_(video_game)) and [Re-Volt](https://en.wikipedia.org/wiki/Re-Volt) make familiar objects into landmarks through scale. A stain on paving becomes open water. A strip of wood is barely wider than a cart. Keep ant-eye parallax and the real kerb drop. Skip shared-screen elimination.
- [Sonic & All-Stars Racing Transformed](https://en.wikipedia.org/wiki/Sonic_%26_All-Stars_Racing_Transformed) uses surface changes to vary the driving rhythm. Water changes the stakes here without replacing the player's hand-built vehicle or borrowing the separate boat event.

## One lap, measured from the line

| cm | Aim | Payoff and risk |
| --- | --- | --- |
| 210 | Left, patio splash | Learn the striped ramp on a straight in traffic. Stay right for the dry line. |
| 1,080 | Right, amber spill | Use downhill momentum after the hairpin. Dropping into resin cuts entry speed by 46%. |
| 1,640–1,695 | Left, bark seam | A 3.3 cm strip at lane −6.3 cuts 5.9 cm off the centre arc by actual curvature. Hold the grippy plank through the bend or fight the mud at its edge. |
| 1,755 | Left, rain in the mire | Carry the cut's exit speed over shallow water. Landing short costs 32% plus drag while wading. |
| 2,455 | Right, sticky fingers | Last chance to spring over resin before sand. Leave room to settle before turning. |

Each 9 cm run-up rises 1.35 cm. The sprung centre is 4.6 cm wide. The lip converts approach speed to vertical velocity up to 6.2 cm/s under the existing arcade gravity. Clear the far bank and land within 2.4 cm of the line, heading within 0.35 radians, for 1.05 s of thrust. The other lane is always open. Wheels can pass above gum and burrs. A high enough jump clears another chassis.

## Decisions between the jumps

* **Teal arrows** mark four curled bark walls, on the right near 347, 1,220 and 2,660 cm and on the left near 2,010 cm. Climb at 13 cm/s or more. Stay high for 0.6 s and peel back onto the flat above 12 cm/s to earn 1.45 s of boost. The steepest face reaches 60°. The chase lens rolls only partway so the horizon stays readable. Crossing the kerb still kills the charge. Ember and Mint challenge the high line.
* **Gold arrows** mark the raised inside decks at the east and west hairpins. A shallow ridge separates each from traffic. The inside radius cuts actual travel distance through the bend. The ribbed deck adds grip and acceleration with throttle, then pays a 1.2 s exit boost after 45 cm of charge. Vale favours these. Both are within the existing road width. The old mud seam is just a grippy path.
* The section test starts a starter cart at 18 cm/s with fixed lane targets. From 860 to 1,070 the inside line saves 3.20 seconds. From 2,800 to 3,040 it saves 2.98 seconds. These isolated comparisons exclude traffic, pickups and the cost of moving into position.
* **Tap brake on ascent** at 15 cm/s or faster to roll about the cockpit. Choose direction with the steering input. Complete the 0.54 s roll and stick the landing for 2.1 s of boost instead of 1.05. Ember tries it too. Holding brake into the jump cannot trigger it.
* The water now settles into a level patch with a raised irregular lip. The simulation and shader share the same shoreline function. The shader adds fine edge noise, moving highlights, a darker wet margin and visible road grain beneath the shallows.

## In traffic

Above 10 cm/s tuck within 1.65 cm laterally and 3–15 cm behind for 0.55 s. Pull alongside within 12 cm for a 0.75 s surge. The camera lowers and opens in the wake, lifts for sight of the landing and settles through the existing impact spring. Jump and boost cues, gold dust, blue spray and sticky amber puffs reuse the race sound bank and burst pool.

Onyx protects the dry line. Ember commits to either jump and attacks the inside. Vale prefers the bark seam and water. Mint drafts and takes resin jumps at speed. Takeoff offsets separate their wheels. Everyone pays the same physical costs. The guided test driver uses damped steering. Player controls stay manual. Drafting shuts off for the last 420 cm of the scripted race, leaving the original 75 cm shadow, 0.9 s gust and 1.7 s pickup intact.

The existing road mesh, collision and suspension sample the same height function. Only chunks near lips override the road material. Shallows, arrows and pollen are shader work on existing triangles. No new models, lights, post effects or permanent emitters.
