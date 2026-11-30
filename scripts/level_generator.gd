extends RefCounted
class_name LevelGenerator

const MIN_REGULAR_LEVELS: int = 4
const MAX_REGULAR_LEVELS: int = 6
const SEED_MODULUS: int = 2147483646
const PLAYER_START_CLEARANCE: float = 112.0
const PLACEMENT_ATTEMPTS: int = 48
const FALLBACK_GRID_SPACING: float = 86.0
const INVALID_POSITION := Vector2(-1.0, -1.0)
const ENTITY_RADII: Dictionary = {
	LevelPlan.EntityKind.ENEMY: 22.0,
	LevelPlan.EntityKind.ASTEROID: 24.0,
	LevelPlan.EntityKind.DEBRIS: 22.0,
	LevelPlan.EntityKind.BOSS: 42.0,
	LevelPlan.EntityKind.REPAIR_KIT: LevelConfig.REPAIR_KIT_RADIUS,
}


static func generate_run(run_seed: int, regular_level_count: int = -1) -> RunPlan:
	var route_rng := RandomNumberGenerator.new()
	route_rng.seed = _normalize_seed(run_seed)
	var selected_count := regular_level_count
	if selected_count < 0:
		selected_count = route_rng.randi_range(MIN_REGULAR_LEVELS, MAX_REGULAR_LEVELS)
	assert(
		selected_count >= MIN_REGULAR_LEVELS and selected_count <= MAX_REGULAR_LEVELS,
		"Regular level count must be between 4 and 6"
	)

	var run := RunPlan.new()
	run.seed = run_seed
	run.regular_level_count = selected_count
	var schedule := _tier_schedule(selected_count)
	for index in range(selected_count):
		var level := LevelPlan.new()
		level.level_index = index
		level.tier = schedule[index]
		level.kind = LevelPlan.Kind.COMBAT
		level.seed = _derive_level_seed(run_seed, index)
		run.levels.append(level)

	var boss := LevelPlan.new()
	boss.level_index = selected_count
	boss.tier = LevelPlan.Tier.BOSS
	boss.kind = LevelPlan.Kind.BOSS
	boss.seed = _derive_level_seed(run_seed, selected_count)
	run.levels.append(boss)
	return run


static func populate_level_plan(
	level: LevelPlan,
	arena_bounds: Rect2,
	player_start: Vector2
) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = _normalize_seed(level.seed)
	level.spawns.clear()
	level.composition.clear()
	level.has_repair_kit = false

	if level.is_boss_level():
		level.composition = {"boss": 1}
		if not _append_spawn(level, LevelPlan.EntityKind.BOSS, arena_bounds, player_start, rng, 42.0):
			return false
	else:
		var profile := LevelConfig.get_profile(level.tier)
		if profile.is_empty():
			return false
		var enemy_count := _pick_count(rng, profile["enemy_ships"])
		var asteroid_count := _pick_count(rng, profile["asteroids"])
		var debris_count := _pick_count(rng, profile["debris"])
		level.composition = {
			"enemy_ships": enemy_count,
			"asteroids": asteroid_count,
			"debris": debris_count,
		}
		for index in range(enemy_count):
			if not _append_spawn(level, LevelPlan.EntityKind.ENEMY, arena_bounds, player_start, rng):
				return false
		for index in range(asteroid_count):
			var asteroid := _append_spawn(level, LevelPlan.EntityKind.ASTEROID, arena_bounds, player_start, rng)
			if not asteroid:
				return false
			level.spawns.back()["drift_seed"] = rng.randi()
		for index in range(debris_count):
			var orbit_radius := rng.randf_range(
				LevelConfig.DEBRIS_ORBIT_RADIUS_MIN,
				LevelConfig.DEBRIS_ORBIT_RADIUS_MAX
			)
			if not _append_spawn(
				level,
				LevelPlan.EntityKind.DEBRIS,
				arena_bounds,
				player_start,
				rng,
				ENTITY_RADII[LevelPlan.EntityKind.DEBRIS],
				orbit_radius
			):
				return false
			var debris_spawn: Dictionary = level.spawns.back()
			debris_spawn["health"] = LevelConfig.DEBRIS_HEALTH
			debris_spawn["orbit_radius"] = orbit_radius
			debris_spawn["orbit_speed"] = LevelConfig.DEBRIS_ORBIT_SPEED * (1.0 if rng.randi_range(0, 1) == 0 else -1.0)
			debris_spawn["orbit_phase"] = rng.randf_range(0.0, TAU)
			debris_spawn["position"] = debris_spawn["orbit_center"] + Vector2.RIGHT.rotated(debris_spawn["orbit_phase"]) * orbit_radius
			level.spawns[level.spawns.size() - 1] = debris_spawn

	if level.level_index > 0 and rng.randf() < LevelConfig.REPAIR_KIT_SPAWN_CHANCE:
		if level.spawns.size() >= LevelConfig.MAX_GENERATED_ENTITIES_PER_LEVEL:
			return false
		if not _append_spawn(level, LevelPlan.EntityKind.REPAIR_KIT, arena_bounds, player_start, rng):
			return false
		level.has_repair_kit = true
		level.composition["repair_kits"] = 1
	else:
		level.composition["repair_kits"] = 0

	return level.spawns.size() <= LevelConfig.MAX_GENERATED_ENTITIES_PER_LEVEL


static func _tier_schedule(level_count: int) -> Array[LevelPlan.Tier]:
	match level_count:
		4:
			return [LevelPlan.Tier.EASY, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.HARD, LevelPlan.Tier.HARD]
		5:
			return [LevelPlan.Tier.EASY, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.HARD, LevelPlan.Tier.HARD]
		6:
			return [LevelPlan.Tier.EASY, LevelPlan.Tier.EASY, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.HARD, LevelPlan.Tier.HARD]
	return []


static func _derive_level_seed(run_seed: int, level_index: int) -> int:
	return posmod(run_seed * 48271 + (level_index + 1) * 69621, SEED_MODULUS) + 1


static func _normalize_seed(value: int) -> int:
	return posmod(value, SEED_MODULUS) + 1


static func _pick_count(rng: RandomNumberGenerator, bounds: Vector2i) -> int:
	return rng.randi_range(bounds.x, bounds.y)


static func _append_spawn(
	level: LevelPlan,
	kind: LevelPlan.EntityKind,
	arena_bounds: Rect2,
	player_start: Vector2,
	rng: RandomNumberGenerator,
	entity_radius: float = -1.0,
	orbit_radius: float = 0.0
) -> bool:
	if level.spawns.size() >= LevelConfig.MAX_GENERATED_ENTITIES_PER_LEVEL:
		return false
	var radius: float = entity_radius if entity_radius > 0.0 else ENTITY_RADII[kind]
	var position := _find_position(level.spawns, arena_bounds, player_start, radius, orbit_radius, rng)
	if position == INVALID_POSITION:
		return false
	var spawn: Dictionary = {
		"kind": kind,
		"position": position,
		"radius": radius,
	}
	if kind == LevelPlan.EntityKind.DEBRIS:
		var phase := rng.randf_range(0.0, TAU)
		spawn["orbit_center"] = position
		spawn["orbit_radius"] = orbit_radius
		spawn["orbit_speed"] = LevelConfig.DEBRIS_ORBIT_SPEED
		spawn["orbit_phase"] = phase
		spawn["position"] = position + Vector2.RIGHT.rotated(phase) * orbit_radius
	level.spawns.append(spawn)
	return true


static func _find_position(
	spawns: Array[Dictionary],
	arena_bounds: Rect2,
	player_start: Vector2,
	entity_radius: float,
	orbit_radius: float,
	rng: RandomNumberGenerator
) -> Vector2:
	var inset: float = entity_radius + orbit_radius + 4.0
	var minimum := arena_bounds.position + Vector2(inset, inset)
	var maximum := arena_bounds.end - Vector2(inset, inset)
	for attempt in range(PLACEMENT_ATTEMPTS):
		var candidate := Vector2(
			rng.randf_range(minimum.x, maximum.x),
			rng.randf_range(minimum.y, maximum.y)
		)
		if _position_is_valid(candidate, entity_radius, orbit_radius, spawns, player_start):
			return candidate

	var y := minimum.y
	while y <= maximum.y:
		var x := minimum.x
		while x <= maximum.x:
			var candidate := Vector2(x, y)
			if _position_is_valid(candidate, entity_radius, orbit_radius, spawns, player_start):
				return candidate
			x += FALLBACK_GRID_SPACING
		y += FALLBACK_GRID_SPACING
	return INVALID_POSITION


static func _position_is_valid(
	candidate: Vector2,
	entity_radius: float,
	orbit_radius: float,
	spawns: Array[Dictionary],
	player_start: Vector2
) -> bool:
	var player_clearance: float = PLAYER_START_CLEARANCE + entity_radius + orbit_radius
	if candidate.distance_to(player_start) < player_clearance:
		return false
	for spawn in spawns:
		var other_position: Vector2 = spawn["position"]
		var other_radius: float = spawn["radius"]
		if candidate.distance_to(other_position) < entity_radius + other_radius + orbit_radius + 12.0:
			return false
	return true
