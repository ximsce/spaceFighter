extends RefCounted
class_name LevelConfig

const MAX_GENERATED_ENTITIES_PER_LEVEL: int = 14
const REPAIR_KIT_SPAWN_CHANCE: float = 0.35
const REPAIR_KIT_HEAL_AMOUNT: int = 2
const REPAIR_KIT_RADIUS: float = 16.0

const DEBRIS_HEALTH: int = 2
const DEBRIS_ORBIT_SPEED: float = 0.8
const DEBRIS_ORBIT_RADIUS_MIN: float = 54.0
const DEBRIS_ORBIT_RADIUS_MAX: float = 92.0

const BOSS_HEALTH: int = 18
const BOSS_ATTACK_INTERVAL: float = 1.35
const BOSS_TELEGRAPH_TIME: float = 0.72

const TIER_PROFILES: Dictionary = {
	LevelPlan.Tier.EASY: {
		"enemy_ships": Vector2i(1, 1),
		"asteroids": Vector2i(2, 3),
		"debris": Vector2i(0, 1),
	},
	LevelPlan.Tier.MEDIUM: {
		"enemy_ships": Vector2i(1, 2),
		"asteroids": Vector2i(3, 4),
		"debris": Vector2i(1, 2),
	},
	LevelPlan.Tier.HARD: {
		"enemy_ships": Vector2i(2, 3),
		"asteroids": Vector2i(4, 5),
		"debris": Vector2i(1, 3),
	},
}


static func get_profile(tier: LevelPlan.Tier) -> Dictionary:
	return TIER_PROFILES.get(tier, {}).duplicate(true)
