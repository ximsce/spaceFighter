# Level Generation Specification

## Purpose

Generate reproducible, bounded combat levels that form a short escalating run, vary encounter composition between runs, and culminate in a playable final boss.

## Requirements

### Requirement: Generate a finite difficulty-ordered route
The game SHALL generate each run with 4–6 regular levels followed by exactly one final boss level. Regular levels SHALL appear in nondecreasing tier order—Easy, then Medium, then Hard—with at least one level in each tier. The default tier schedules SHALL be Easy/Medium/Hard/Hard for four regular levels, Easy/Medium/Medium/Hard/Hard for five, and Easy/Easy/Medium/Medium/Hard/Hard for six. A locally generated run seed SHALL determine the route and its random choices.

#### Scenario: Start a generated route
- **WHEN** a new run begins
- **THEN** the game creates 4–6 regular levels containing at least one Easy, one Medium, and one Hard level in that order, followed by exactly one boss level

#### Scenario: Assign tier schedules by route length
- **WHEN** the generated run contains four, five, or six regular levels
- **THEN** the regular tier schedule is respectively Easy/Medium/Hard/Hard, Easy/Medium/Medium/Hard/Hard, or Easy/Easy/Medium/Medium/Hard/Hard

#### Scenario: Reproduce a route from its seed
- **WHEN** the level generator receives a seed used for an earlier run
- **THEN** it produces the same regular-level count and tier sequence

### Requirement: Compose regular levels from tier configuration
Each regular level SHALL use its difficulty tier to select configured, bounded counts of hostile ships, asteroids, and non-firing moving debris. Every regular level SHALL contain at least one hostile ship, and configured entity limits SHALL prevent unbounded encounter growth.

#### Scenario: Build an Easy, Medium, or Hard encounter
- **WHEN** a regular level is generated for a tier
- **THEN** its hostile-ship, asteroid, and debris counts fall within the named configuration for that tier

#### Scenario: Reproduce encounter composition
- **WHEN** a regular level is generated again with the same run seed and level position
- **THEN** it uses the same composition and generation parameters

### Requirement: Place generated content within a playable arena
Generated player, enemy, asteroid, debris, and pickup positions SHALL remain inside the bounded arena. Initial placements SHALL keep the player start area clear and avoid overlapping entities.

#### Scenario: Start a generated level
- **WHEN** a generated level is entered
- **THEN** the player can begin moving without overlapping an enemy, asteroid, debris object, or repair kit

#### Scenario: Generate content near arena limits
- **WHEN** the generator places any level entity
- **THEN** that entity remains within the playable arena boundaries

### Requirement: Advance when hostile ships are defeated
The game SHALL complete a regular level when all hostile ships in that level are defeated; asteroids and debris SHALL remain optional hazards and SHALL NOT block progression. Player survivability SHALL carry between levels in the same run.

#### Scenario: Advance after defeating hostiles
- **WHEN** the player defeats the last hostile ship in a regular level while asteroids or debris remain
- **THEN** the game advances to the next level in the generated route

#### Scenario: Preserve survivability between levels
- **WHEN** the player advances from one level to another
- **THEN** the player's current health is preserved and the HUD continues to show the remaining health

#### Scenario: Enter the boss level
- **WHEN** the final Hard level is completed
- **THEN** the game enters the route's final boss level

### Requirement: Provide destructible moving debris
Regular levels MAY contain non-firing debris that moves according to a configured pattern distinct from asteroid drift, including circular or orbital motion. Debris SHALL collide with and damage the player under configured impact rules, and player fire SHALL be able to damage and destroy it.

#### Scenario: Move debris on a configured path
- **WHEN** a level containing circular or orbital debris begins
- **THEN** the debris follows its configured path without firing at the player

#### Scenario: Collide with debris
- **WHEN** the player collides with debris with sufficient relative impact speed
- **THEN** the player receives configured impact damage without repeated damage being applied continuously for the same sustained contact

#### Scenario: Destroy debris
- **WHEN** player fire hits debris
- **THEN** the debris shows a hit response and is removed when its configured durability is depleted

### Requirement: Offer run-local repair kits
The generator SHALL place zero or one repair kit in each level after the first, including the boss level, according to a seeded, tunable random chance; the first level SHALL contain no repair kit. A repair kit SHALL restore a configured amount of player health when collected, without exceeding maximum health, and SHALL be removed after collection.

#### Scenario: Exclude a repair kit from the first level
- **WHEN** the first level of a run is generated
- **THEN** no repair kit is placed in that level

#### Scenario: Randomly place at most one repair kit
- **WHEN** any later level is generated
- **THEN** it contains either zero or one repair kit according to the configured chance and run seed

#### Scenario: Collect a repair kit
- **WHEN** the player collides with a repair kit
- **THEN** the player's health increases by the configured amount up to maximum health, the HUD updates, and the kit is removed

### Requirement: End the route with a playable boss
The final boss level SHALL contain a distinct, destructible boss that can attack the player with a readable telegraph. Defeating the boss SHALL complete the run. The initial boss SHALL use a single attack pattern and SHALL NOT require multi-phase mechanics.

#### Scenario: Fight the final boss
- **WHEN** the player enters the final level
- **THEN** the game presents a recognizable boss encounter with a readable attack telegraph and a boss durable enough to distinguish it from a regular hostile ship

#### Scenario: Defeat the final boss
- **WHEN** player fire depletes the boss's configured durability
- **THEN** the game completes the run and presents the run-victory state

### Requirement: Bound generated encounter workload
The generator SHALL enforce configured maximum entity counts for each level so generated encounters remain within the project's desktop performance budget.

#### Scenario: Run at maximum configured composition
- **WHEN** the game runs a level using the maximum configured regular-level composition on the target M1 baseline
- **THEN** the encounter remains playable at no less than 30 FPS at 1080p-equivalent rendering
