# Ant Games

Semi-serious third-person adventure set in an enormous backyard. Pip, a small leafcutter ant with a forked staff, must earn land for his colony after Elder Thistle proposes the Backyard Games as an alternative to war. Five competing colonies have spent a century fighting over food trails, shelter and territory.

## Play the development build

Use Godot 4.3 or newer, open `project.godot`, press F5. The introduction runs 2:24; Enter or Escape skips it. The first mission:

1. Find Juniper, hear what is at stake and take the collection trolley.
2. Search the garden for a frame, wheels and a drive. Each part has its own small situation: a patrol to talk round or slip past, a trade, a scorpion's lunch. The trolley holds four parts, so choose what to haul.
3. At Juniper's bench, swap parts with 1, 2 and 3 and watch what each does to the seven measures of the cart. Enter builds it.
4. Beside a built cart, use E or gamepad Y to drive. Steer with WASD, the arrow keys or the left stick. Hold back to brake and reverse. Use E or Y to get out. Approach the grid on foot with the cart hitched to enter a race.
5. A win gains a plot; anything else costs one, though the nest is always safe. Leaders remember what you said and where you finished, and they quarrel among themselves. Four plots open the east trail and its winged seeds.

WASD or arrows walk and steer, the mouse looks, Shift runs, Space jumps, E talks and picks up, C follows the scent to the next goal, J opens the journal and Escape pauses. The pause menu lists every control and the settings.

## Development

AI assistants and new contributors: start with [AGENTS.md](AGENTS.md).

`src/world.gd` coordinates the game. The mission lives in `src/mission/`: `quest.gd` (parts and cargo), `story.gd` with the `scenes_*.gd` conversations, `colonies.gd` (who hates whom), `encounters.gd`, `workshop.gd`, `race_day.gd` and `guide.gd`. The interface lives in `src/ui/`; its artwork is built by `tools/assets/ui/build.mjs`. See [the architecture](docs/ARCHITECTURE.md) for the other areas and [the lore](docs/LORE.md) for the war behind it.

## Validation

    godot --headless --editor --import --path . --quit
    godot --headless --path . --script tests/run_tests.gd -- --ant-game-test

Interface stills: `xvfb-run -a -s '-screen 0 1280x720x24' godot --audio-driver Dummy --path . --script tests/shots_ui.gd -- --ant-game-test`, written to `build/ui/`.

GitHub Actions imports the project and tests the complete mission. Tests run in a disposable campaign (no player save writes).
The previous Claude patch provided the mission sequencing, acceleration reference formula and direct simulation test approach.

## Builds and visual reference

The Actions pipeline also prepares Windows and Linux development builds and captures the real game through a virtual display. Download the artifacts from a successful workflow run. The 3D visuals are still procedural; use [approved Pip concept art](docs/approved-pip.webp) as the visual target for later sculpting and animation.
