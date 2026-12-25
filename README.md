# Ant Games

> **Current development is on the branch [`claude/gifted-dirac-idorh5`](../../tree/claude/gifted-dirac-idorh5).** This branch is an old build. AI assistants: read [AGENTS.md](AGENTS.md).

Semi-serious third-person adventure set in an enormous backyard. Pip, a small leafcutter ant with a forked staff, must earn land for his colony after Elder Thistle proposes the Backyard Games as an alternative to war. Five competing colonies have spent a century fighting over food trails, shelter and territory.

## Play the development build

Use Godot 4.3 or newer, open `project.godot`, press F5. The introduction runs 2:24; Enter or Escape skips it. The first mission:

1. Walk to Juniper and interact to receive the collection trolley.
2. Explore the clover paths and collect a twig, buttons and thread. Additional leaf and cap parts let you choose different builds.
3. Return to the workshop; use keys 1–3 to swap available components, then Enter to assemble.
4. Walk to the race flag and enter the two-lap competition against four rivals.
5. Finishing first grants territory; other finishes lose a plot. The nest is always safe. Four plots unlock the east trail and its seed drive; beware the scorpion.

WASD / arrows move, mouse rotates camera, Shift runs, Space jumps, E interacts. Hold W while racing, A/D to steer, S to brake. Escape releases the mouse. Click to recapture. After gaining 100 experience, F attacks nearby hostile insects.

## Development

`src/world.gd` owns the mission state, `player.gd` handles traversal, `ant_model.gd` builds characters, `yard.gd` generates the world, `cart.gd` builds the physical trolley and racing carts, `build_design.gd` defines component choices, `race.gd` runs the loop, `progress.gd` persists colony results, `hazard.gd` handles predator behaviour and `cinematic.gd` stages the opening narrative. No map/menu is required to move between mission areas. This is an early 3D vertical slice using procedural assets; final sculpted characters, authored environments, voice acting and cinematic animation are future work.

## Validation

    godot --headless --editor --import --path . --quit
    godot --headless --path . --script tests/run_tests.gd -- --ant-game-test

GitHub Actions imports the project and tests the complete mission. Tests run in a disposable campaign (no player save writes).
The previous Claude patch provided the mission sequencing, acceleration reference formula and direct simulation test approach.

## Builds and visual reference

The Actions pipeline also prepares Windows and Linux development builds and captures the real game through a virtual display. Download the artifacts from a successful workflow run. The 3D visuals are still procedural; use [approved Pip concept art](docs/approved-pip.webp) as the visual target for later sculpting and animation.
