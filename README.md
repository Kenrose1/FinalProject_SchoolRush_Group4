<h1 align="center">
  <img src="docs/images/school-rush-logo.png" width="460" alt="School Rush">
</h1>

It’s 7:28 AM. The bell rings in two minutes. Help Elias get from home to school in this three-lane arcade runner. Dodge obstacles, collect school supplies, and stay ahead of the tanod.

![Elias on the street course, with three lanes of hazards and school items ahead](docs/images/gameplay.png)

## How to play

- **Run to School** — Race through Home, Street, and School to reach the finish.
- **Endless Mode** — See how far you can go as the pace picks up and the gaps between hazards shrink.

Collect school items to build your score and combo. Spend coins in the School Store on upgrades for future runs.

| Action | Keyboard |
| --- | --- |
| Move up a lane | W or ↑ |
| Move down a lane | S or ↓ |
| Jump | Space |
| Slide | Ctrl or Shift |
| Pause | Esc |

## Run the project

Open `project.godot` in **Godot 4.7.2** (standard edition) and press **F5** to launch the main menu. If Godot is on your PATH, you can also launch it from the project root:

```sh
godot --path .
```

## Run the tests

From the project root, import the assets and run the headless suite:

```sh
godot --headless --path . --import
godot --headless --path . res://tests/test_runner.tscn
```

The suite covers gameplay rules, hazard spawning, collisions, saves, and UI flow. A passing run prints `ALL TESTS PASSED`.
