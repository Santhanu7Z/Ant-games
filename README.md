# Ant Games

**Tie a shirt button to an axle and it’s a wheel. Tie it to the side of your cart and it’s a shield.**

Ant Games is a third-person adventure about building and racing homemade carts as Pip, a leafcutter ant just 1.5 cm tall. Rival colonies compete for territory in a single backyard.

Search the patio and clover beds for parts, haul your finds back to Juniper’s workshop and decide what goes where. A ribbed toothpaste cap grips mud better than a smooth button, but it takes more effort to keep it rolling. Once you’re on the starting grid, you’ll find out whether that trade was worth it.

## Play the development build

The game is in development. `main` contains an older build. For the current version, use the [active development branch](https://github.com/Santhanu7Z/Ant-games/tree/claude/gifted-dirac-idorh5).

```sh
git clone --branch claude/gifted-dirac-idorh5 https://github.com/Santhanu7Z/Ant-games.git
```

Import `Ant-games/project.godot` in **Godot 4.3** and press **F5** to run the game. The project uses the Forward+ renderer.

## Development

Start with the [contributor guide](https://github.com/Santhanu7Z/Ant-games/blob/claude/gifted-dirac-idorh5/AGENTS.md) and [project architecture](https://github.com/Santhanu7Z/Ant-games/blob/claude/gifted-dirac-idorh5/docs/ARCHITECTURE.md).

After the initial import, run the test suite from the project root with Godot on your PATH.

```sh
godot --headless --fixed-fps 60 --script tests/run_tests.gd -- --ant-game-test
```
