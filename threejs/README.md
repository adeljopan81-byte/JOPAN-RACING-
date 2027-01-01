# JOPAN RACING — Three.js migration prototype

This is an isolated first-stage Three.js prototype on the `threejs-migration` branch. The existing Godot game on `main` is intentionally unchanged.

## Stage 1 scope
- Procedural Le Mans / Hypercar reference model with sculpted silhouette, cockpit, dorsal fin, splitters, diffuser, twin-plane wing, wheels, brake discs, calipers and LED signatures.
- Three.js PBR materials, shadows, ACES tone mapping and dynamic follow camera.
- Basic arcade handling with throttle, brake, steering, drift, speed-sensitive steering and simplified aerodynamic grip.
- Touch controls and keyboard controls; responsive layout for Android browsers.
- Optional `/assets/hypercar.glb` loading with procedural fallback.

## Run locally
```sh
npm install
npm run dev
```
Open the Vite URL. For a production build run `npm run build`.

## Important limitations
The supplied procedural model is a visual prototype, not a substitute for a professionally sculpted and UV-mapped production GLB. The current handling is an arcade approximation, not a tire model or rigid-body simulation. The optional GLB path expects a file at `threejs/public/assets/hypercar.glb`; no external model is bundled. Post-processing bloom and motion blur are not enabled yet.

## Next gate
Do not add wet city tracks, AI opponents, bikes, aircraft or robots until the car and controls are reviewed on a real Android phone.
