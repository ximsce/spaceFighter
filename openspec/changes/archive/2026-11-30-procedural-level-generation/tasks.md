## 1. Run and Level Generation

- [x] 1.1 Define typed run/level plan data and named Easy, Medium, and Hard composition profiles with conservative tunable counts and entity caps.
- [x] 1.2 Implement seeded route generation for 4–6 regular levels, the specified tier schedules, one final boss, and isolated deterministic per-level random streams.
- [x] 1.3 Implement seeded composition and bounded spawn placement with a clear player start, overlap checks, bounded retries, and deterministic fallback positions.
- [x] 1.4 Add generator tests for route lengths and schedules, same-seed reproducibility, tier composition limits, placement bounds, safe starts, and entity caps.

## 2. Encounter Content

- [x] 2.1 Add destructible non-firing debris with configured circular/orbital movement, player collision damage, and player-projectile hit behavior.
- [x] 2.2 Add a repair-kit pickup with tunable seeded spawn chance and heal amount; enforce zero kits in the first level and at most one in later levels, including the boss level.
- [x] 2.3 Add a distinct minimal final boss with greater durability than a regular hostile, one readable telegraphed attack pattern, and a defeat signal.
- [x] 2.4 Add focused tests for debris movement/collision/destruction, repair-kit spawn and capped healing, and boss damage/defeat behavior.

## 3. Run Progression and Presentation

- [x] 3.1 Adapt arena setup to instantiate a generated level plan while preserving the existing movement, aiming, firing, and combat behavior.
- [x] 3.2 Implement run progression: advance after all regular hostiles are defeated, preserve player health between levels, enter the boss after Hard, and finish on boss defeat or player defeat.
- [x] 3.3 Update HUD and transitions to show level/tier, objectives, health, repair-kit healing, and clear run victory/defeat states.
- [x] 3.4 Change the default game launch and outcome restart flow to start a new seeded run; retain focused tests for the existing single-encounter combat behaviors.

## 4. Validation and Project Context

- [x] 4.1 Extend smoke/integration tests to exercise complete seeded routes of 4, 5, and 6 regular levels plus the boss, including progression, health persistence, and restart.
- [x] 4.2 Measure the maximum configured encounter composition on the target M1 baseline and confirm at least 30 FPS at 1080p-equivalent rendering.
- [x] 4.3 Update `docs/game-design.md` and `docs/open-questions.md` to record the approved route, debris, repair-kit, and boss baseline and resolve the corresponding route-generation questions.
- [x] 4.4 Run the Godot test suite and OpenSpec validation, then manually play-test seeded Easy-to-Medium-to-Hard runs through the final boss.
