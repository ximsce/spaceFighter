## MODIFIED Requirements

### Requirement: Play one bounded combat encounter
The game SHALL launch into a finite generated run rather than only one fixed arena encounter. Each level SHALL remain a bounded arena with a clearly presented objective and controls understandable without a separate tutorial.

#### Scenario: Start the prototype
- **WHEN** the user launches the desktop game or starts a new run after an outcome
- **THEN** the game presents the player ship in the first Easy level of a newly generated run, with its objective and controls understandable without a separate tutorial

#### Scenario: Stay within the arena
- **WHEN** the player steers toward an arena boundary
- **THEN** the ship remains within the playable area and the boundary is visually legible

### Requirement: Communicate survivability and encounter outcomes
The game SHALL communicate player survivability during a run and provide distinct run victory and defeat states with a fast path to start a new run.

#### Scenario: Complete the encounter
- **WHEN** the player defeats the final boss
- **THEN** the game presents a clear run-victory state and an option to start a new run

#### Scenario: Lose the encounter
- **WHEN** incoming damage depletes the player ship's survivability during any level
- **THEN** the game stops active combat, presents a clear defeat state, and offers a new run

#### Scenario: Restart after an outcome
- **WHEN** the player chooses to start a new run from a victory or defeat state
- **THEN** the game resets the player, route, hazards, enemies, and survivability and begins at the first level of a newly generated run
