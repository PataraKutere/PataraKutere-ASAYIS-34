# ASAYİŞ 34 — 0.2.0
Android-first, offline original 3D motorcycle policing game. Fictional characters, city and registry. Not affiliated with a public institution.

## First playable shift
Start at the station, accept the patrol, mount the motorcycle, drive to the marked checkpoint, review five fictional records and items, decide whether to report to the centre, return to the station and finish the shift. Correct decisions gain experience, unjustified reports lose points. Each shift rotates case order. Progress and XP are saved locally.

## Controls
- Android: drag the left side to steer/walk; right side to look. Use the interaction button, camera and warning-light controls.
- Desktop: WASD/arrow keys, right mouse drag, E for interaction, C for camera, H for warning lights, Escape for menu.
- Bike: forward is throttle, back is brake/reverse; steer left/right. Stop before dismounting.

## Run/test
Open project.godot in Godot 4.4 or newer.
```sh
godot --headless --path . --editor --quit
godot --headless --path . --script tests/smoke.gd -- --self-test
```
GitHub Actions imports, runs integration tests, exports and verifies a debug-signed ARM64 APK. Debug keys are generated per runner; this is NOT a production/update-compatible signing setup.

Current assets are original procedural geometry with shared materials and batched static meshes. No realistic art assets, moving traffic, recorded radio audio, chase missions or real-device performance measurements yet.
