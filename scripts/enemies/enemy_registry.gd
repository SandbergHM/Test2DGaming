class_name EnemyRegistry
extends RefCounted

const GRUNT := "grunt"
const SKITTER := "skitter"
const BRUISER := "bruiser"
const SHOOTER := "shooter"
const SHIELDER := "shielder"
const SKITTER_ELITE := "skitter_elite"
const BRUISER_ELITE := "bruiser_elite"
const BOSS_GRAVITY_WARDEN := "boss_gravity_warden"

const ELITE_IDS: Array[String] = [SKITTER_ELITE, BRUISER_ELITE]
const BOSS_ROOM_INDEX := 7

static var _definitions: Dictionary = {}


static func get_definition(enemy_id: String) -> EnemyDefinition:
	_ensure_loaded()
	return _definitions.get(enemy_id) as EnemyDefinition


static func is_boss_room(room_index: int) -> bool:
	return room_index == BOSS_ROOM_INDEX


static func is_elite_room(room_index: int) -> bool:
	if is_boss_room(room_index):
		return false
	# Rooms 2, 4, 6 (every other room after the first; room 8 is the boss).
	return room_index >= 1 and room_index % 2 == 1


static func get_boss_max_health(room_index: int) -> int:
	return RunBalance.get_boss_max_health(room_index)


static func roll_spawn_roster(
	room_index: int,
	count: int,
	elite_slots: int = 0,
	tier: RunDifficulty.DifficultyTier = RunDifficulty.DifficultyTier.NORMAL,
) -> Array[EnemyDefinition]:
	_ensure_loaded()
	var roster: Array[EnemyDefinition] = []
	for _elite in elite_slots:
		if count <= 0:
			break
		var elite_id: String = ELITE_IDS[randi() % ELITE_IDS.size()]
		roster.append(get_definition(elite_id))
		count -= 1
	var pool: Array[String] = []
	for enemy_id in _definitions.keys():
		if enemy_id in ELITE_IDS or enemy_id == BOSS_GRAVITY_WARDEN:
			continue
		var def: EnemyDefinition = _definitions[enemy_id]
		var weight: int = def.spawn_weight
		if enemy_id == SKITTER:
			weight += room_index * 2
		elif enemy_id == BRUISER:
			weight += maxi(room_index - 1, 0) * 2
		elif enemy_id == SHOOTER:
			weight += maxi(room_index - 1, 0) * 2
		elif enemy_id == SHIELDER:
			weight += maxi(room_index - 2, 0) * 2
		weight += RunDifficulty.get_enemy_spawn_weight_bonus(enemy_id, room_index, tier)
		for _i in weight:
			pool.append(enemy_id)
	pool.shuffle()
	for i in count:
		roster.append(get_definition(pool[i % pool.size()]))
	roster.shuffle()
	return roster


static func _ensure_loaded() -> void:
	if not _definitions.is_empty():
		return
	_register(
		GRUNT,
		"Grunt",
		preload("res://scenes/enemies/enemy_grunt.tscn"),
		EnemyDefinition.Behavior.CHASE,
		1.2,
		1.5,
		380.0,
		1.0,
		10,
		10,
		Color(0.9, 0.32, 0.35, 1.0),
		1.0,
	)
	_register(
		SKITTER,
		"Skitter",
		preload("res://scenes/enemies/enemy_skitter.tscn"),
		EnemyDefinition.Behavior.CHASE_FLEE,
		0.65,
		0.9,
		540.0,
		0.55,
		8,
		4,
		Color(0.95, 0.75, 0.2, 1.0),
		0.85,
	)
	_register(
		BRUISER,
		"Bruiser",
		preload("res://scenes/enemies/enemy_bruiser.tscn"),
		EnemyDefinition.Behavior.LUNGE,
		3.8,
		2.8,
		240.0,
		1.75,
		16,
		3,
		Color(0.45, 0.35, 0.85, 1.0),
		1.35,
	)
	_register(
		SHOOTER,
		"Shooter",
		preload("res://scenes/enemies/enemy_shooter.tscn"),
		EnemyDefinition.Behavior.SHOOT,
		0.85,
		1.2,
		320.0,
		0.75,
		9,
		5,
		Color(0.2, 0.75, 0.95, 1.0),
		0.95,
	)
	_register(
		SHIELDER,
		"Shielder",
		preload("res://scenes/enemies/enemy_shielder.tscn"),
		EnemyDefinition.Behavior.CHASE,
		2.4,
		2.0,
		260.0,
		1.4,
		12,
		5,
		Color(0.35, 0.55, 0.7, 1.0),
		1.1,
	)
	_register_elite(
		SKITTER_ELITE,
		"Stalker",
		preload("res://scenes/enemies/enemy_skitter.tscn"),
		EnemyDefinition.Behavior.CHASE_FLEE,
		0.55,
		0.75,
		780.0,
		0.65,
		11,
		Color(1.0, 0.45, 0.12, 1.0),
		0.95,
	)
	_register_elite(
		BRUISER_ELITE,
		"Armored Bruiser",
		preload("res://scenes/enemies/enemy_bruiser.tscn"),
		EnemyDefinition.Behavior.LUNGE,
		4.5,
		3.2,
		200.0,
		2.4,
		20,
		Color(0.55, 0.45, 0.95, 1.0),
		1.5,
		0.4,
	)
	_register_boss(
		BOSS_GRAVITY_WARDEN,
		"Gravity Warden",
		preload("res://scenes/enemies/enemy_boss.tscn"),
		6.5,
		3.2,
		300.0,
		3.2,
		22,
		Color(0.28, 0.12, 0.42, 1.0),
		1.85,
		0.12,
	)


static func _register(
	enemy_id: String,
	display_name: String,
	scene: PackedScene,
	behavior: EnemyDefinition.Behavior,
	mass: float,
	linear_damp: float,
	chase_force: float,
	health_mult: float,
	contact_damage: int,
	spawn_weight: int,
	visual_color: Color,
	visual_scale: float,
) -> void:
	var def := _build_definition(
		enemy_id,
		display_name,
		scene,
		behavior,
		mass,
		linear_damp,
		chase_force,
		health_mult,
		contact_damage,
		visual_color,
		visual_scale,
	)
	def.spawn_weight = spawn_weight
	_apply_type_defaults(def, enemy_id)
	_definitions[enemy_id] = def


static func _register_boss(
	enemy_id: String,
	display_name: String,
	scene: PackedScene,
	mass: float,
	linear_damp: float,
	chase_force: float,
	health_mult: float,
	contact_damage: int,
	visual_color: Color,
	visual_scale: float,
	damage_reduction: float = 0.0,
) -> void:
	var def := _build_definition(
		enemy_id,
		display_name,
		scene,
		EnemyDefinition.Behavior.CHASE,
		mass,
		linear_damp,
		chase_force,
		health_mult,
		contact_damage,
		visual_color,
		visual_scale,
	)
	def.is_boss = true
	def.damage_reduction = damage_reduction
	def.spawn_weight = 0
	def.aggro_range = 640.0
	def.hurtbox_radius = 36.0
	def.contact_cooldown = 0.65
	_definitions[enemy_id] = def


static func _register_elite(
	enemy_id: String,
	display_name: String,
	scene: PackedScene,
	behavior: EnemyDefinition.Behavior,
	mass: float,
	linear_damp: float,
	chase_force: float,
	health_mult: float,
	contact_damage: int,
	visual_color: Color,
	visual_scale: float,
	damage_reduction: float = 0.0,
) -> void:
	var def := _build_definition(
		enemy_id,
		display_name,
		scene,
		behavior,
		mass,
		linear_damp,
		chase_force,
		health_mult,
		contact_damage,
		visual_color,
		visual_scale,
	)
	def.is_elite = true
	def.damage_reduction = damage_reduction
	def.spawn_weight = 0
	_apply_type_defaults(def, enemy_id)
	_definitions[enemy_id] = def


static func _build_definition(
	enemy_id: String,
	display_name: String,
	scene: PackedScene,
	behavior: EnemyDefinition.Behavior,
	mass: float,
	linear_damp: float,
	chase_force: float,
	health_mult: float,
	contact_damage: int,
	visual_color: Color,
	visual_scale: float,
) -> EnemyDefinition:
	var def := EnemyDefinition.new()
	def.id = enemy_id
	def.display_name = display_name
	def.scene = scene
	def.behavior = behavior
	def.mass = mass
	def.linear_damp = linear_damp
	def.chase_force = chase_force
	def.health_mult = health_mult
	def.contact_damage = contact_damage
	def.visual_color = visual_color
	def.visual_scale = visual_scale
	return def


static func _apply_type_defaults(def: EnemyDefinition, enemy_id: String) -> void:
	if enemy_id == SKITTER or enemy_id == SKITTER_ELITE:
		def.contact_cooldown = 0.45 if enemy_id == SKITTER_ELITE else 0.5
		def.hurtbox_radius = 19.0
		def.flee_speed_threshold = 140.0 if enemy_id == SKITTER_ELITE else 170.0
	elif enemy_id == SHOOTER:
		def.contact_cooldown = 0.6
		def.hurtbox_radius = 20.0
		def.shoot_min_range = 155.0
		def.shoot_max_range = 410.0
		def.shoot_cooldown = 2.1
		def.shoot_windup = 0.55
		def.shoot_damage = 9
		def.shoot_projectile_speed = 370.0
	elif enemy_id == SHIELDER:
		def.contact_cooldown = 0.65
		def.hurtbox_radius = 22.0
		def.frontal_damage_reduction = 0.55
		def.frontal_arc_degrees = 130.0
	elif enemy_id == BRUISER or enemy_id == BRUISER_ELITE:
		def.contact_cooldown = 0.75 if enemy_id == BRUISER_ELITE else 0.7
		def.hurtbox_radius = 28.0 if enemy_id == BRUISER_ELITE else 26.0
		def.lunge_impulse = 820.0 if enemy_id == BRUISER_ELITE else 680.0
		def.lunge_cooldown = 3.0 if enemy_id == BRUISER_ELITE else 2.6
		def.lunge_min_range = 100.0
		def.lunge_max_range = 340.0
		def.use_lunge_telegraph = true
		def.lunge_windup = 0.85 if enemy_id == BRUISER_ELITE else 0.55
	else:
		def.contact_cooldown = 0.55
		def.hurtbox_radius = 21.0
	if def.behavior == EnemyDefinition.Behavior.CHASE_FLEE and def.flee_speed_threshold <= 0.0:
		def.flee_speed_threshold = 170.0
