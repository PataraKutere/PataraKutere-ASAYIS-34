# ASAYİŞ 34 — 0.6.1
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

Current assets are original procedural geometry with shared materials and batched static meshes. Realistic art assets, recorded radio audio and real-device performance measurements remain open.

## 0.3.0 Android patrol update
- Six route-driven traffic vehicles, intersection priority, braking near actors; eight walking pedestrians.
- Request vehicle stop; inspect a stopped vehicle, open a visible animated trunk, select the 3D cargo (or accessible inspection button), query fictional record and submit the decision.
- Optional wanted-vehicle pursuit after checkpoint shift: follow the moving marked target with warning light, maintain the game-defined safe distance/progress; timeout or success and XP.
- Turkish radio text and device TTS (when an installed Turkish voice is available); generated notification beep fallback. No network service.
- Additional original street and vehicle geometry, runtime shadows toggle, throttled HUD refresh. Still stylized procedural assets; no production-grade driving AI or device FPS benchmark.
- Android only; desktop controls retained. No web/iOS export.


## 0.4.0 Android incident update
- Three rotating optional incidents after the checkpoint: person record check, lost property and fictional warehouse investigation. All records and items are fictional; report only after checks.
- Three physical vehicle zones: animated trunk and cabin door, dashboard and seat inspection, complete-zone gating with touch or accessible buttons.
- Visible AI companion follows on foot and rides pillion; simple local collision handling and catch-up rather than full city navigation.
- Variable pursuit target speed responds to traffic; progressive throttle and steering, lean and animated wheel spokes.
- Original generated engine, siren and ambient sound loops with separate effects and radio toggles; parameter updates limited to telemetry tick.
- XP level display, saved completed incidents and rotating shift order. Unfinished incidents restart after relaunch.
- Automated integration tests cover old shift and new incident flows. Android ARM64 debug build, offline only; no web or iOS changes.

## 0.5.0 – expanded district and driving fixes
- 328 × 328 metre district (4× previous area), connected avenues and nine junctions; expanded buildings, road markings, textured facades, chamfered cars and procedural sky. Original stylized assets, not photorealistic.
- Two rounded closed lane routes, ten circulating cars, safe spawn, bounded movement substeps and conservative separation checks shared by pursuit and traffic. Target speeds vary; lane switching and full navigation are still pending.
- Mounted rider hands follow exact forward handlebar anchors in the bike's leaning frame; improved pillion pose and visual wheel geometry.
- 20 fictional dispatch scenarios rotate in sets of three per shift. Two interaction templates (person/property and evidence operation), distinct records/places/outcomes.
- Dispatch speech only for short essential messages; repeats suppressed, softer fallback tone, installed Turkish OS voice when available, independent audio controls. No remote backend.
- Android ARM64 only. Real phone FPS, visual inspection and native TTS quality remain unverified by automated tests.

## 0.6.0 – patrol gameplay vertical slice
- Start a patrol and choose checkpoint, dispatch or wanted-vehicle pursuit immediately. Complete three dispatches (or two plus pursuit) to finish without checkpoint; three checkpoint cars are another path.
- Twelve fictional checkpoint cases rotate three per shift. Person and plate checks separate, confirmed wanted records allow immediate reporting, clean records require no search; only an explicit game clue unlocks the applicable zone. Correct and incorrect decisions update shift score, streak, career counters.
- Visible departure and support handoff sequence with an original support car when its spawn area is clear; no real-world legal procedure is represented.
- Four incident interaction types across twenty scenarios: person records, item matching, proximity evidence pickups and roadside warning props. Wrong delivery choices reduce reward. Evidence and warning markers require physical proximity, not repeated remote clicks.
- Live map with roads, moving traffic, player direction and task marker; new street shelters. Pursuit progress needs movement and following position, eight seconds of progress over a 90-second game timer.
- Android-only offline game, with no paid services. Graphics remain stylized; no phone performance or subjective enjoyment measurement.

## 0.6.1 – vehicle inspection and flowing traffic
- Roadside pull-off bay and separate marked motorcycle parking; no checkpoint action from a traffic lane.
- Four optional camera views: rear, open hood/engine bay, side/door and low underbody. Separate hinged trunk and cabin, distinct lighting and chassis. Optional views never gate a report.
- Oriented actor footprints for traffic clearance; through traffic passes the occupied inspection bay, while genuine obstructions still block safely.
- Batch ordinary vehicle meshes by shared material to reduce draw calls. Actual phone graphics/performance QA remains outstanding.
