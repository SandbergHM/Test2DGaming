extends Node2D

signal room_cleared

const CRATE_SCENE := preload("res://scenes/props/physics_crate.tscn")

@onready var layout_root: Node2D = $LayoutRoot
@onready var enemies: Node2D = $Enemies
@onready var props: Node2D = $Props

var _layout: Node2D
var _player_spawn: Marker2D
var _enemy_spawn_points: Node2D
var _prop_spawn_points: Node2D
var _enemies_alive: int = 0
var _out_of_bounds: ArenaOutOfBounds


func _ready() -> void:
	add_to_group("combat_room")


func setup_room(player: CharacterBody2D) -> void:
	RunManager.ensure_room_modifier_rolled()
	_load_layout()
	_clear_children(enemies)
	_clear_children(props)
	if not RunManager.is_boss_room():
		_spawn_props()
	_spawn_enemies()
	_setup_out_of_bounds()
	player.global_position = _player_spawn.global_position
	player.velocity = Vector2.ZERO
	_apply_player_run_stats(player)


func _load_layout() -> void:
	for child in layout_root.get_children():
		layout_root.remove_child(child)
		child.free()
	var layout_scene := RoomLayoutRegistry.pick_layout(RunManager.room_index)
	if layout_scene == null:
		push_error("CombatRoom: no room layouts registered.")
		return
	_layout = layout_scene.instantiate()
	layout_root.add_child(_layout)
	_player_spawn = _layout.get_node("PlayerSpawn") as Marker2D
	_enemy_spawn_points = _layout.get_node("EnemySpawnPoints") as Node2D
	_prop_spawn_points = _layout.get_node_or_null("PropSpawnPoints") as Node2D


func _clear_children(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.free()


func _collect_markers(container: Node2D) -> Array[Marker2D]:
	var markers: Array[Marker2D] = []
	if container == null:
		return markers
	for child in container.get_children():
		if child is Marker2D:
			markers.append(child)
	return markers


func _setup_out_of_bounds() -> void:
	if _out_of_bounds == null:
		_out_of_bounds = ArenaOutOfBounds.new()
		add_child(_out_of_bounds)
	_out_of_bounds.configure(_player_spawn, enemies)


func _spawn_props() -> void:
	var positions: Array[Vector2] = []
	for marker in _collect_markers(_prop_spawn_points):
		positions.append(marker.global_position)
	if positions.is_empty():
		for marker in _collect_markers(_enemy_spawn_points):
			positions.append(marker.global_position + Vector2(0.0, 20.0))
	positions.shuffle()
	@warning_ignore("integer_division")
	var crate_count := mini(2 + RunManager.room_index / 2 + RunManager.get_room_crate_bonus(), positions.size())
	for i in crate_count:
		var crate: PhysicsCrate = CRATE_SCENE.instantiate() as PhysicsCrate
		crate.crate_type = _pick_crate_variant(i)
		props.add_child(crate)
		crate.global_position = positions[i]
		_apply_room_gravity(crate)


## Variants get rarer slots: index 0 is always Normal so early shots feel familiar,
## later slots roll Heavy/Bomb/Health on top of room index.
func _pick_crate_variant(slot_index: int) -> PhysicsCrate.CrateType:
	if slot_index == 0:
		return PhysicsCrate.CrateType.NORMAL
	var roll: float = randf()
	var bomb_chance: float = 0.18 + clampf(float(RunManager.room_index) * 0.02, 0.0, 0.12)
	var heavy_chance: float = 0.14
	var health_chance: float = 0.10
	if roll < bomb_chance:
		return PhysicsCrate.CrateType.BOMB
	if roll < bomb_chance + heavy_chance:
		return PhysicsCrate.CrateType.HEAVY
	if roll < bomb_chance + heavy_chance + health_chance:
		return PhysicsCrate.CrateType.HEALTH
	return PhysicsCrate.CrateType.NORMAL


func _apply_room_gravity(body: RigidBody2D) -> void:
	var scale := RunManager.get_room_gravity_scale()
	if not is_equal_approx(scale, 1.0):
		body.gravity_scale = scale


func _spawn_enemies() -> void:
	var markers := _collect_markers(_enemy_spawn_points)
	if markers.is_empty():
		push_warning("CombatRoom: layout has no enemy spawn markers.")
		return
	if RunManager.is_boss_room():
		_spawn_boss(markers)
		return
	markers.shuffle()
	var elite_slots := RunManager.get_elite_spawn_count()
	var count := RunManager.get_enemy_count() + RunManager.get_room_enemy_count_bonus()
	count = mini(count, markers.size())
	if elite_slots > 0:
		count = maxi(count - elite_slots, elite_slots)
	var roster := EnemyRegistry.roll_spawn_roster(
		RunManager.room_index,
		count,
		elite_slots,
		RunManager.difficulty_tier,
	)
	var health_mult := RunManager.get_room_enemy_health_mult()
	_enemies_alive = roster.size()
	for i in roster.size():
		var definition := roster[i]
		var enemy: PhysicsEnemy = definition.scene.instantiate() as PhysicsEnemy
		if enemy == null:
			push_warning("CombatRoom: enemy scene is not a PhysicsEnemy.")
			continue
		enemies.add_child(enemy)
		enemy.global_position = markers[i % markers.size()].global_position
		var scaled_health := int(RunManager.get_enemy_health() * definition.health_mult * health_mult)
		enemy.configure(definition, scaled_health)
		_apply_room_gravity(enemy)
		enemy.health.died.connect(_on_enemy_died)


func _spawn_boss(markers: Array[Marker2D]) -> void:
	var definition := EnemyRegistry.get_definition(EnemyRegistry.BOSS_GRAVITY_WARDEN)
	if definition == null:
		push_error("CombatRoom: boss definition missing.")
		return
	var boss: PhysicsBoss = definition.scene.instantiate() as PhysicsBoss
	if boss == null:
		push_warning("CombatRoom: boss scene is not a PhysicsBoss.")
		return
	enemies.add_child(boss)
	boss.global_position = _pick_center_spawn(markers)
	var health_mult := RunManager.get_room_enemy_health_mult()
	var max_health := int(EnemyRegistry.get_boss_max_health(RunManager.room_index) * health_mult)
	boss.configure(definition, max_health)
	_apply_room_gravity(boss)
	_enemies_alive = 1
	boss.health.died.connect(_on_enemy_died)


func _pick_center_spawn(markers: Array[Marker2D]) -> Vector2:
	var center := Vector2.ZERO
	for marker in markers:
		center += marker.global_position
	center /= float(markers.size())
	var best: Marker2D = markers[0]
	var best_dist_sq := INF
	for marker in markers:
		var dist_sq := marker.global_position.distance_squared_to(center)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best = marker
	return best.global_position


func _on_enemy_died() -> void:
	_enemies_alive -= 1
	if _enemies_alive <= 0:
		room_cleared.emit()


func _apply_player_run_stats(player: CharacterBody2D) -> void:
	var health: Health = player.get_node("Health")
	health.set_max_health(RunManager.get_player_max_health())
	if player.has_method("apply_run_stats"):
		player.apply_run_stats()


## Deferred relic hooks — must not spawn physics bodies during collision callbacks.
func relic_spawn_chain_bolt(from_pos: Vector2, exclude_instance_id: int) -> void:
	var exclude: Node2D = null
	if exclude_instance_id > 0:
		exclude = instance_from_id(exclude_instance_id) as Node2D
	RelicEffects.spawn_chain_bolt(from_pos, exclude)


func relic_detonate(center: Vector2, radius: float, damage: int, impulse: float) -> void:
	RelicEffects.detonate_at(center, radius, damage, impulse)
