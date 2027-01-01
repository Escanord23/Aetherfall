# Stage 47 Test Report: Sunken Ruins

## Automated Testing
- Godot headless compile: PASS (no script parse/compile errors).
- tools/world_audit.py: PASS (0 errors, 0 warnings).
- tools/stage41_audit.py: PASS (0 errors, 0 warnings).
- Stage 46 regression tests: 120 passed, 0 failed.
- Stage 47 tests (Stage47Tests): 4 passed, 0 failed.

## Stage 47 Test Coverage
- Region and area registration: 26 areas registered; key areas exist.
- Quest registration: 27 quests registered.
- NPC registration: Nerathis NPCs present.
- Dungeon/boss: tideking wiring verified by compile and World boss-down handling; not physically played.

## Physical-Device Testing
- Not performed. Android input compatibility was not validated on a physical device. Only automated headless checks and a signed APK build were completed.

## Notes
- Automated tests run headless with State.use_memory = true.
- No physical-device or emulator testing was performed.
