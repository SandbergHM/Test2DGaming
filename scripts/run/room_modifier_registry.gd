class_name RoomModifierRegistry
extends RefCounted

const LOW_GRAVITY := "low_gravity"
const HEAVY_GRAVITY := "heavy_gravity"
const CRATE_YARD := "crate_yard"
const REINFORCED := "reinforced"
const HORDE := "horde"
const SWIFT_FOES := "swift_foes"
const ELITE_ASSAULT := "elite_assault"

static var _definitions: Dictionary = {}


static func get_definition(modifier_id: String) -> RoomModifierDefinition:
	if modifier_id.is_empty():
		return null
	_ensure_loaded()
	return _definitions.get(modifier_id) as RoomModifierDefinition


static func roll_for_room(room_index: int, tier: RunDifficulty.DifficultyTier = RunDifficulty.DifficultyTier.NORMAL) -> String:
	if room_index <= 0 or EnemyRegistry.is_boss_room(room_index):
		return ""
	_ensure_loaded()
	var pool: Array[String] = []
	for modifier_id in _definitions.keys():
		var def: RoomModifierDefinition = _definitions[modifier_id]
		if def.forces_elite and EnemyRegistry.is_elite_room(room_index):
			continue
		var weight := maxi(1, int(round(float(def.pick_weight) * RunDifficulty.get_room_modifier_weight_multiplier(modifier_id, tier))))
		for _i in weight:
			pool.append(modifier_id)
	if pool.is_empty():
		return ""
	return pool[randi() % pool.size()]


static func _ensure_loaded() -> void:
	if not _definitions.is_empty():
		return
	_register(
		LOW_GRAVITY,
		"Low Gravity",
		"Floatier jumps — you and physics props drift more in the air.",
		8,
		{"gravity_scale": 0.55},
	)
	_register(
		HEAVY_GRAVITY,
		"Heavy Gravity",
		"Stronger pull — falls are faster and air time is shorter.",
		8,
		{"gravity_scale": 1.45},
	)
	_register(
		CRATE_YARD,
		"Crate Yard",
		"Extra destructible crates fill the arena.",
		10,
		{"crate_bonus": 3},
	)
	_register(
		REINFORCED,
		"Reinforced",
		"Enemies have 35% more HP this room.",
		10,
		{"enemy_health_mult": 1.35},
	)
	_register(
		HORDE,
		"Horde",
		"Two extra enemies join the wave.",
		7,
		{"enemy_count_bonus": 2},
	)
	_register(
		SWIFT_FOES,
		"Swift Foes",
		"Enemies chase and lunge with 30% more force.",
		8,
		{"enemy_force_mult": 1.3},
	)
	_register(
		ELITE_ASSAULT,
		"Elite Assault",
		"An elite enemy leads the wave.",
		5,
		{"forces_elite": true},
	)


static func _register(
	modifier_id: String,
	display_name: String,
	description: String,
	pick_weight: int,
	params: Dictionary = {},
) -> void:
	var def := RoomModifierDefinition.new()
	def.id = modifier_id
	def.display_name = display_name
	def.description = description
	def.pick_weight = pick_weight
	def.gravity_scale = float(params.get("gravity_scale", 1.0))
	def.crate_bonus = int(params.get("crate_bonus", 0))
	def.enemy_count_bonus = int(params.get("enemy_count_bonus", 0))
	def.enemy_health_mult = float(params.get("enemy_health_mult", 1.0))
	def.enemy_force_mult = float(params.get("enemy_force_mult", 1.0))
	def.forces_elite = bool(params.get("forces_elite", false))
	_definitions[modifier_id] = def
