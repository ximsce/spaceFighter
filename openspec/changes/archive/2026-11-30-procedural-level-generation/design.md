## Context

See `proposal.md` for motivation and the level-generation spec for player-visible behavior. The current Godot prototype starts a single arena with one regular hostile ship and two asteroids. `game.gd` owns encounter start/end/restart, while the arena and existing ship/asteroid entities use a shared custom physics step. There is no run state, level catalog, debris entity, pickup, or boss.

The new flow must stay data-driven and testable, preserve health over a short run, provide a deterministic seed path for bugs/tests, and keep the generated entity count bounded for the M1 performance target.

## Goals / Non-Goals

**Goals:**
- Separate run routing, level composition, spawn placement, and scene instantiation so each can be tested independently.
- Reuse the current arena and combat model while adding the smallest complete progression loop, moving debris, a repair pickup, and a final boss.
- Keep tier counts, spawn limits, repair chance/heal amount, and entity tuning in named configuration rather than scattered constants.

**Non-Goals:**
- Between-level upgrade choices, persistent progression, route maps, mid-run bosses, or infinite mode.
- Multiple boss phases, a large boss roster, or a large set of debris behaviors.
- Exact final balance values; initial tuning values are provisional and should be play-tested.

## Decisions

### Generate a run plan before instantiating arenas

Use a run controller to own the run seed, selected route, current level index, and persistent player health. A level generator produces plain level-plan data (tier/kind, configured content counts, seed-derived spawn positions, debris parameters, and optional repair-kit placement); the arena remains responsible for instantiating and running that plan. This keeps random selection out of entity scenes and makes generator output testable without running a full game scene.

**Alternative considered:** let the arena spawn random content directly. This is simpler initially, but couples random choices to scene lifecycle and makes a seed difficult to reproduce when unrelated scene code consumes randomness.

### Use isolated deterministic random streams

Choose a fresh local run seed for ordinary new runs and allow tests/debugging to supply a known seed. Derive per-level random streams from the run seed and level index. Route length, composition, placements, asteroid trajectories, debris paths, and repair-kit selection use those streams. This means a given seed and level position reproduce their output without requiring all gameplay systems to share one global RNG call order.

For the default route policy, choose 4, 5, or 6 regular levels with equal initial probability. Include at least one level from each tier, keep tier blocks ordered Easy → Medium → Hard, and distribute any extra levels as evenly as possible with extras assigned to later tiers. Thus 4 regular levels use E/M/H/H, 5 use E/M/M/H/H, and 6 use E/E/M/M/H/H. Keep this policy configurable rather than embedding it in arena logic.

**Alternative considered:** make the number and order of tiers fully random. That would weaken the user's requested predictable ramp and make pacing less legible.

### Drive composition and limits from tier profiles

Represent Easy, Medium, and Hard as named Godot configuration resources or equivalent centralized data. Each profile supplies bounded counts/ranges for hostile ships, asteroids, and debris; a separate global cap constrains total instantiated entities. Use conservative initial values based on the existing prototype, then tune through play-testing. The route generator selects counts; the placement step validates the actual layout.

**Alternative considered:** encode counts in the generator script. This is quick for a spike but makes balancing and adding content more error-prone.

### Keep spawn placement bounded and reject unsafe layouts

Use the level seed to choose candidate positions inside the existing arena bounds. Reject positions that overlap the player start, violate a minimum clearance, or exceed entity caps. Bound the number of placement attempts and fall back to deterministic authored positions so generation cannot loop indefinitely. Moving paths must also begin clear of the player start.

**Alternative considered:** unrestricted random positions. This can produce immediate spawn damage, overlaps, or layouts that are not playable.

### Reuse the physical-body system for patterned debris

Add a non-firing debris entity that participates in the existing physical-body and projectile hit/damage conventions. A configured movement pattern supplies a time-varying target velocity; the initial pattern is a seeded circular/orbital path, distinct from asteroid initial drift. Existing contact rules provide momentum exchange and tunable impact damage, including their sustained-contact protection. Keep the pattern parameterized so additional paths can be added without changing run generation.

**Alternative considered:** make debris purely visual and use no collision physics. That would not meet the requested collision and damage behavior.

### Make the repair kit a seeded, non-hazard pickup

The level plan may include zero or one repair-kit placement after level one, including the boss level. Use a named probability and heal amount. The kit is an overlap pickup rather than a physical hazard: player contact applies a heal clamped to maximum health, updates the HUD, and consumes the kit. The spawn roll is seed-driven; numeric probability and heal values remain tuning parameters.

**Alternative considered:** restore health automatically between levels. That would remove the requested in-level pickup and weaken the value of carrying survivability across the run.

### Keep progression based on hostile defeat and use a minimal boss variant

When all regular hostile ships are destroyed, tear down that arena and instantiate the next level plan while preserving player health. Asteroids and debris do not gate progression. After the final Hard level, instantiate one distinct, single-phase boss using the existing readable telegraph/attack conventions, with higher durability than a regular hostile. Boss defeat triggers run victory; player defeat triggers run defeat, and either outcome can start a fresh run with a new seed.

**Alternative considered:** require clearing every hazard. That would turn optional obstacles into cleanup objectives and could stall the run; hostile defeat provides a clear, consistent transition condition.

## Risks / Trade-offs

- [Random layouts may create unfair openings] → Keep the player start clear, validate minimum separation, bound retries, and add deterministic placement tests.
- [More entities may exceed the target frame budget] → Enforce per-level caps and measure the maximum configured composition on the M1 baseline.
- [A circular movement pattern may be perturbed by physical impacts] → Drive it with a configured target velocity and play-test its readability; keep impact parameters tunable.
- [A repair kit can be missed if the last hostile is defeated first] → Place it during the level with a clear pickup cue; progression remains based on hostiles as requested.
- [The minimal boss may feel too similar to a regular hostile] → Give it a distinct presentation and durability while keeping the first version to one readable attack pattern.

## Migration Plan

There is no save-data migration. Change the default game entry point from the fixed prototype encounter to a new generated run, reusing the existing arena and combat entities where possible. Keep the current single-encounter behavior available to focused tests or a prototype scene if needed. Update the smoke test to cover a seeded full route as well as movement/combat basics. Rollback is limited to restoring the fixed encounter as the default entry point; no persistent data needs conversion.

## Open Questions

Exact tier count ranges, debris durability/movement tuning, repair-kit probability/heal amount, and boss health/attack timing are balance values rather than architecture decisions. Supply conservative named defaults during implementation and tune them through play-testing; keep them configurable.
