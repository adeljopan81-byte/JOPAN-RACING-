# JOPAN RACING — Agent Instructions

Before changing gameplay or rendering code:

1. Read `.agents/skills/jopan-racing-godot/SKILL.md`.
2. Keep the project on Godot 4 + typed GDScript unless a deliberate migration is documented.
3. Prefer composition and small scenes/scripts over a single growing gameplay script.
4. Keep mobile performance as a first-class constraint: Compatibility renderer, limited dynamic lights, simple collision shapes, and measured frame time.
5. Never claim that an APK, Android export, or runtime test succeeded unless it was actually built and tested.
6. Keep generated assets and editor cache out of Git.
7. Preserve the JOPAN visual identity: deep navy, electric cyan, warm desert accents, bold readable racing HUD.

External engineering references reviewed:
- https://github.com/j4flmao/agent-skills/tree/bee4cfce58544ee4cb602cd12a4be61ee8956886/skills/game/godot
- https://github.com/j4flmao/agent-skills/tree/bee4cfce58544ee4cb602cd12a4be61ee8956886/skills/game/game-development/godot-gdscript
