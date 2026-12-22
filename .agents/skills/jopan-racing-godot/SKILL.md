---
name: jopan-racing-godot
description: Build, extend, review, and optimize the JOPAN RACING Godot 4 mobile 3D arcade racing game.
license: MIT
---

# JOPAN RACING — Godot 4 Project Skill

## Goal
Develop a real-time 3D arcade racing game for Android first. The project must remain a Godot game project, not a website mockup or a static visual demo.

## Technical baseline
- Godot 4.x, GDScript, text-based scenes/resources.
- Compatibility renderer as the initial mobile baseline.
- Physics and vehicle movement belong in `_physics_process(delta)`.
- Use typed variables and function signatures where practical.
- Use signals for UI/gameplay events; avoid unnecessary per-frame scene-tree lookups.
- Keep the first playable build dependency-free and free of paid APIs/services.

## Gameplay standards
- Responsive touch steering, acceleration, braking, and nitro.
- A chase camera that stays readable on a phone screen.
- Driving feel should combine accessible arcade handling with controllable drift.
- Race state, distance, speed, nitro, checkpoints, opponents, and finish conditions must be explicit systems.
- Add features in playable increments; do not fake interactivity with buttons that do nothing.

## Visual direction
- JOPAN identity: deep navy, electric cyan, metallic details, and warm desert light.
- Avoid generic flat web-dashboard styling.
- Replace blockout meshes with optimized, original 3D assets in later milestones.
- Keep HUD text large, high contrast, and safe from mobile screen edges.

## Mobile performance
- Prefer low-poly geometry, shared materials, limited real-time shadows, and simple collision shapes.
- Profile on a real Android device before increasing effects or draw calls.
- Do not add heavy post-processing by default.
- Record target device, renderer, resolution, FPS, and any known bottleneck when reporting performance.

## Quality gate before marking a feature complete
1. Confirm the scene and referenced resources exist.
2. Check GDScript syntax with the target Godot version.
3. Run the project in Godot headless/editor where available.
4. Test touch and keyboard input separately.
5. Check that HUD and controls fit portrait/landscape layouts.
6. State clearly which checks were run and which remain unverified.

## Engineering references
This project skill is an original project-specific guide informed by the Godot and GDScript skill references listed in the repository README and AGENTS.md. It does not vendor or reproduce those third-party skill files.
