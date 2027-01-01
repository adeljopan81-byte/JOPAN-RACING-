# JOPAN RACING — Three.js migration prototype

This is an isolated Three.js prototype on the `threejs-migration` branch. The original Godot game on `main` remains unchanged.

## Current visual work
- Smooth procedural GT-style body shell with a low canopy, aerodynamic splitter, side skirts, rear diffuser and wing.
- Detailed wheels with tire sidewalls, multi-spoke rims, brake discs and calipers.
- PBR paint/glass/carbon materials, studio environment reflections, ACES tone mapping and shadow-casting lights.
- Procedural asphalt grain and basic painted test-lane markings.
- Touch controls and keyboard controls; responsive layout for Android browsers.

## Run locally
```sh
npm install
npm run dev
``
Open the Vite URL. For a production build run `npm run build`.

## Important limitations
This is still a procedural visual prototype, not a professionally sculpted and UV-mapped production car asset. It does not yet match the fidelity of Drift Max Pro. The handling is an arcade approximation, not a tire model or rigid-body simulation. The optional GLB loader expects `public/assets/hypercar.glb`; no production GLB is bundled. Advanced post-processing such as bloom and motion blur is not enabled yet.

## Next gate
Review the car appearance and touch controls on a real Android phone before adding more tracks, AI opponents, bikes, aircraft or robots.
