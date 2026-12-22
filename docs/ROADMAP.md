# ASAYİŞ 34 — 15 phases
1. Core Android Godot architecture and debug APK
2. Character movement/camera/animations
3. Rideable motorcycle and physics
4. Fictional district and station
5. NPC traffic and pedestrians
6. Station dispatch/radio
7. Checkpoint searches, item inspection
8. Fictional plate/identity lookups
9. Pedestrian interactions and justified decisions
10. Vehicle pursuits and support dispatch
11. Non-tactical mission scenes and evidence tracking
12. Dynamic calls and incident reports
13. Career, XP and progression
14. Professional visuals/audio and optimization
15. Mobile device QA, safety/legal review and publishing

## Quality gates
No misleading official police branding. No real personal data. No evidence-free detentions rewarded. Test performance on physical Android devices; FPS targets are aspirational. v0.1 is a primitive interactive prototype, not a finished game.

## 0.2.0 vertical slice
- Core: Godot native project and automated Android QA/export; pending successful CI output.
- Character/camera: walking, limb animation, TPS/FPS and camera wall avoidance; professional models pending.
- Motorcycle: arcade acceleration, brake, turn, lean, collisions, mounting; simulation-grade handling pending.
- District: original roads, buildings, station forecourt, props and static mesh batching; detailed art and active traffic pending.
- Dispatch and inspections: one repeatable station-to-checkpoint-to-station shift, five fictional cases, XP and save. Real audio, broader missions and moving NPCs pending.
- Tests: scene smoke test and full shift logic. Physical Android touch/FPS test is a separate quality gate.

## 0.3.0
- Phase 5: basic moving traffic and sidewalk walkers, route-based behavior; full navigation and obstacle avoidance pending.
- Phase 6: station text dispatch, offline-capable OS Turkish TTS and notification tone. Native Android voice availability must be tested.
- Phase 7–8: vehicle stop request, moving arrival, trunk lid and 3D cargo, fictional record decision and score.
- Phase 10: optional wanted-vehicle pursuit with moving target, distance progress, timeout and XP.
- Phase 14: original vehicle and environment detail, shadow option, throttled HUD; advanced art and phone profiling still pending.
- Phase 15: expanded automated integration tests and Android APK CI. Keep signed debug artifacts distinct from production signing.


## 0.4.0
- Phase 3: smoother throttle/steering, lean and rotating wheels; arcade rather than simulation-grade handling.
- Phases 7–9: three search zones with animated door/trunk, fictional person checks and item-based decisions.
- Phase 10: traffic-aware variation of target speed and companion walking/pillion behavior. Full city routing and support AI remain pending.
- Phases 11–12: initial warehouse evidence mission and rotating optional calls, distinct completion/reward checks; no real tactical procedures.
- Phase 13: visible level and XP progress, saved incident completion.
- Phase 14: cabin, companion and wheel geometry, synthesized local audio, throttled audio parameters.
- Phase 15: expanded scene integration suite and Android-only CI; physical-device touch, FPS and sound validation remain open.
