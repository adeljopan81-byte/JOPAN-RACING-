# JOPAN RACING

A lightweight 3D arcade racing prototype built with **Godot 4** and **GDScript**, targeting Android phones first.

## Current playable prototype

- Procedurally generated 3D desert-city road and roadside buildings.
- Third-person chase camera.
- Arcade acceleration, braking, steering and nitro boost.
- Touch controls for Android, plus keyboard controls for desktop testing.
- Seven moving rival cars, three checkpoint gates, a finish gate, live race position, speedometer, distance display and nitro meter.
- Restart-race control that resets the player, nitro, checkpoints and rival starting positions.
- Approximate rival impact detection with speed loss, lateral knockback and a short collision cooldown.
- Mobile-friendly Compatibility renderer and lightweight geometry.

## Open the project

1. Install Godot Engine 4.3 or newer.
2. Download or clone this repository.
3. Open the folder containing `project.godot` in Godot.
4. Press **F6** to run the main scene or **F5** to run the project.

## Controls

| Action | Android | Desktop |
|---|---|---|
| Steer | ◀ / ▶ | A / D or arrows |
| Accelerate | GO | W / Up |
| Brake | BRAKE | S / Down |
| Nitro | N₂O | Space / Shift |

## Project status

This is an evolving prototype, not a finished commercial racing game. The current car and environment are procedural blockout art. The current branch includes arcade driving, touch controls, a basic drift mode, moving rival traffic, side barrier colliders, three checkpoints, live position ranking, race restart, and a GitHub Actions headless validation workflow. The latest workflow run passed; the game has not yet been manually launched in Godot or tested on a physical Android device. Advanced opponent AI, vehicle-grade physics, final 3D assets, sound/VFX, Android device profiling, and APK export remain future work.

## Design and engineering references

The implementation follows Godot 4 scene-tree, physics-step, typed GDScript, mobile-rendering and performance guidance. Reference skill sources reviewed during development:

- [Godot skill — j4flmao/agent-skills](https://github.com/j4flmao/agent-skills/tree/bee4cfce58544ee4cb602cd12a4be61ee8956886/skills/game/godot)
- [Godot GDScript skill — j4flmao/agent-skills](https://github.com/j4flmao/agent-skills/tree/bee4cfce58544ee4cb602cd12a4be61ee8956886/skills/game/game-development/godot-gdscript)

The referenced skill repository declares an MIT license. This project is independently authored; the links are included as engineering references, not as a claim of endorsement.

## License

The JOPAN RACING prototype code is released under the MIT License. See [LICENSE](LICENSE).
