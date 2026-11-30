extends RefCounted
class_name LevelPlan

enum Tier { EASY, MEDIUM, HARD, BOSS }
enum Kind { COMBAT, BOSS }
enum EntityKind { ENEMY, ASTEROID, DEBRIS, BOSS, REPAIR_KIT }

var level_index: int = 0
var tier: Tier = Tier.EASY
var kind: Kind = Kind.COMBAT
var seed: int = 0
var composition: Dictionary = {}
var spawns: Array[Dictionary] = []
var has_repair_kit: bool = false


func is_boss_level() -> bool:
	return kind == Kind.BOSS
