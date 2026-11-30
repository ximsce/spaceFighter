## Why

The current game starts a single fixed encounter, so it cannot deliver the agreed short, replayable run with escalating levels and a final boss. A seeded level-generation framework will make encounter composition vary between runs while keeping difficulty progression legible and reproducible.

## What Changes

- Replace the fixed encounter as the default game flow with a finite route of 4–6 generated regular levels followed by a final boss level.
- Keep regular-level difficulty ordered Easy, then Medium, then Hard, with at least one level in each tier. Select tier-based, tunable counts of enemy ships, asteroids, and non-firing moving debris.
- Generate bounded spawn layouts from a run seed so a seed reproduces a route and its encounter composition; keep placements readable and clear of the player start.
- Add destructible debris that follows non-asteroid movement patterns (including circular/orbital motion), collides with and damages the player, and can be destroyed by player fire.
- Carry player health between levels and allow a randomly generated repair kit in eligible levels after the first; spawn no more than one kit per level and restore health when collected.
- Advance regular levels when all hostile ships are defeated; asteroids and debris remain optional hazards.
- Include a minimal playable final boss encounter without multi-phase mechanics.
- Preserve the prototype's existing movement, aiming, firing, damage, and restart behavior within the generated run.

## Capabilities

### New Capabilities
- `level-generation`: Generate and play a seeded, finite, difficulty-ordered route of regular levels and a final boss, with tier-based encounter composition, moving debris, and repair-kit pickups.

### Modified Capabilities
- `single-level-combat-prototype`: Evolve the fixed encounter's default launch flow into generated bounded levels while retaining the established combat behaviors as the basis for each encounter.

## Impact

- Affects the game/run controller, arena setup, HUD and encounter transitions, player health, combat entity scenes/scripts, and smoke tests.
- Adds level/route composition data, moving debris, and a repair-kit pickup; no new engine, external service, or third-party dependency is required.
