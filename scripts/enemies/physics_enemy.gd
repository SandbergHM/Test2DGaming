class_name PhysicsEnemy
extends RigidBody2D

enum LungeState { IDLE, WINDUP }

@onready var health: Health = $Health
@onready var visual: Polygon2D = $Visual
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D

var _definition: EnemyDefinition
var _contact_cooldown: float = 0.0
var _lunge_cooldown: float = 0.0
var _lunge_state: LungeState = LungeState.IDLE
var _windup_timer: float = 0.0
var _windup_direction: Vector2 = Vector2.RIGHT
var _telegraph_line: Line2D
var _elite_ring: Polygon2D
var _rest_visual_modulate: Color = Color.WHITE
var _hit_flash_left: float = 0.0
var _hit_flash_critical: bool = false
var _killed_by_environment: bool = false
var _status_controller: StatusController


func _ready() -> void:
	add_to_group("enemy")
	health.died.connect(_on_died)
	_status_controller = StatusController.new()
	_status_controller.name = "StatusController"
	add_child(_status_controller)
	if _definition == null:
		call_deferred("_apply_default_definition")


func _apply_default_definition() -> void:
	if _definition != null:
		return
	var grunt := EnemyRegistry.get_definition(EnemyRegistry.GRUNT)
	if grunt:
		configure(grunt, health.max_health)


func configure(definition: EnemyDefinition, max_health: int) -> void:
	_definition = definition
	mass = definition.mass
	linear_damp = definition.linear_damp
	visual.scale = Vector2.ONE * definition.visual_scale
	visual.color = definition.visual_color
	health.reset_to_max(max_health)
	_lunge_cooldown = definition.lunge_cooldown * 0.5
	_lunge_state = LungeState.IDLE
	_apply_hurtbox_settings()
	_setup_visuals()
	_cache_visual_modulate()
	call_deferred("_try_contact_damage_player")


func _setup_visuals() -> void:
	_ensure_telegraph_line()
	if _definition.is_elite:
		_ensure_elite_ring()
	elif _elite_ring:
		_elite_ring.queue_free()
		_elite_ring = null


func _ensure_telegraph_line() -> void:
	if _telegraph_line:
		return
	_telegraph_line = Line2D.new()
	_telegraph_line.name = "LungeTelegraph"
	_telegraph_line.width = 3.0
	_telegraph_line.default_color = Color(1.0, 0.35, 0.15, 0.85)
	_telegraph_line.points = PackedVector2Array([Vector2.ZERO, Vector2(52, 0)])
	_telegraph_line.visible = false
	add_child(_telegraph_line)


func _ensure_elite_ring() -> void:
	if _elite_ring:
		return
	_elite_ring = Polygon2D.new()
	_elite_ring.name = "EliteRing"
	_elite_ring.color = Color(1.0, 0.88, 0.15, 0.9)
	_elite_ring.polygon = PackedVector2Array([
		-24, 0, -17, -17, 0, -24, 17, -17, 24, 0, 17, 17, 0, 24, -17, 17,
	])
	_elite_ring.scale = Vector2.ONE * _definition.visual_scale * 1.25
	add_child(_elite_ring)
	move_child(_elite_ring, 0)
	visual.modulate = Color(1.15, 1.15, 1.15, 1.0)


func _apply_hurtbox_settings() -> void:
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 2
	hurtbox.monitoring = true
	hurtbox.monitorable = false
	if hurtbox_shape.shape is CircleShape2D:
		(hurtbox_shape.shape as CircleShape2D).radius = _definition.hurtbox_radius


func _physics_process(delta: float) -> void:
	_update_hit_flash(delta)
	if _definition == null:
		return
	_contact_cooldown = maxf(_contact_cooldown - delta, 0.0)
	_lunge_cooldown = maxf(_lunge_cooldown - delta, 0.0)
	_try_contact_damage_player()
	var player := _get_player()
	if player == null:
		return
	if _status_controller != null and _status_controller.is_stunned():
		_cancel_windup()
		return
	var offset: Vector2 = player.global_position - global_position
	var distance: float = offset.length()
	if distance > _definition.aggro_range:
		_cancel_windup()
		return
	var direction: Vector2 = offset / maxf(distance, 1.0)
	if _definition.behavior == EnemyDefinition.Behavior.LUNGE:
		_update_lunge_ai(delta, direction, distance)
	else:
		_cancel_windup()
		match _definition.behavior:
			EnemyDefinition.Behavior.CHASE:
				_apply_chase(direction)
			EnemyDefinition.Behavior.CHASE_FLEE:
				_apply_chase_flee(player, direction)


func _update_lunge_ai(delta: float, direction: Vector2, distance: float) -> void:
	if _lunge_state == LungeState.WINDUP:
		_windup_timer -= delta
		linear_velocity *= 0.82
		_update_telegraph(direction)
		if _windup_timer <= 0.0:
			_execute_lunge()
		return
	if (
		_lunge_cooldown <= 0.0
		and distance >= _definition.lunge_min_range
		and distance <= _definition.lunge_max_range
	):
		if _definition.use_lunge_telegraph:
			_begin_lunge_windup(direction)
		else:
			_execute_lunge_in_direction(direction)
		return
	_apply_chase(direction * 0.65)


func _begin_lunge_windup(direction: Vector2) -> void:
	_lunge_state = LungeState.WINDUP
	_windup_timer = _definition.lunge_windup
	_windup_direction = direction
	linear_velocity *= 0.35
	_update_telegraph(direction)


func _cancel_windup() -> void:
	if _lunge_state != LungeState.WINDUP:
		return
	_lunge_state = LungeState.IDLE
	if _telegraph_line:
		_telegraph_line.visible = false


func _update_telegraph(direction: Vector2) -> void:
	if _telegraph_line == null:
		return
	_telegraph_line.visible = true
	_telegraph_line.rotation = direction.angle()
	var pulse: float = 1.0 + 0.35 * (1.0 - _windup_timer / maxf(_definition.lunge_windup, 0.01))
	_telegraph_line.default_color = Color(1.0, 0.25 + 0.5 * pulse, 0.1, 0.9)
	_telegraph_line.scale = Vector2(pulse, 1.0)


func _execute_lunge() -> void:
	_execute_lunge_in_direction(_windup_direction)
	_lunge_state = LungeState.IDLE
	if _telegraph_line:
		_telegraph_line.visible = false


func _execute_lunge_in_direction(direction: Vector2) -> void:
	var slow: float = _status_controller.get_slow_factor() if _status_controller else 1.0
	apply_central_impulse(direction.normalized() * _definition.lunge_impulse * RunManager.get_room_enemy_force_mult() * slow)
	_lunge_cooldown = _definition.lunge_cooldown


func _try_contact_damage_player() -> void:
	if _definition == null or _contact_cooldown > 0.0:
		return
	var player := _get_player()
	if player == null:
		return
	var touching := false
	for body in hurtbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			touching = true
			break
	if not touching:
		var reach: float = _definition.hurtbox_radius + 12.0
		touching = global_position.distance_squared_to(player.global_position) <= reach * reach
	if touching:
		player.take_damage(_definition.contact_damage)
		_contact_cooldown = _definition.contact_cooldown


func apply_status(element: StatusController.Element, stacks: int = 1) -> void:
	if _status_controller != null:
		_status_controller.apply(element, stacks)


func _apply_chase(direction: Vector2) -> void:
	var slow: float = _status_controller.get_slow_factor() if _status_controller else 1.0
	apply_central_force(direction * _definition.chase_force * mass * RunManager.get_room_enemy_force_mult() * slow)


func _apply_chase_flee(player: CharacterBody2D, direction: Vector2) -> void:
	var slow: float = _status_controller.get_slow_factor() if _status_controller else 1.0
	if _should_flee(player, direction):
		apply_central_force(-direction * _definition.chase_force * mass * 1.15 * RunManager.get_room_enemy_force_mult() * slow)
	else:
		apply_central_force(direction * _definition.chase_force * mass * RunManager.get_room_enemy_force_mult() * slow)


func _should_flee(player: CharacterBody2D, direction: Vector2) -> bool:
	var toward_enemy: float = player.velocity.dot(direction)
	if toward_enemy > _definition.flee_speed_threshold:
		return true
	var incoming: float = linear_velocity.dot(-direction)
	return incoming > _definition.flee_speed_threshold * 0.85


func take_damage(
	amount: int,
	popup_style: DamageNumber.Style = DamageNumber.Style.NORMAL,
	is_critical: bool = false,
	hit_direction: Vector2 = Vector2.ZERO,
) -> void:
	var reduced: int = amount
	if _definition != null and _definition.damage_reduction > 0.0:
		reduced = maxi(int(float(amount) * (1.0 - _definition.damage_reduction)), 1)
	if reduced > 0 and health.current_health > 0:
		RunManager.record_enemy_damage(reduced, is_critical)
		var display_style: DamageNumber.Style = (
			DamageNumber.Style.CRIT if is_critical else popup_style
		)
		DamageNumber.spawn(global_position, reduced, display_style)
		_flash_hit(is_critical)
		if is_in_group("boss"):
			HitFeedback.on_boss_hit(reduced, is_critical)
		elif is_critical:
			HitFeedback.on_critical_hit(reduced)
		if is_critical:
			GameAudio.play_crit_hit(reduced)
		else:
			GameAudio.play_hit(reduced)
	health.take_damage(reduced)


func _cache_visual_modulate() -> void:
	_rest_visual_modulate = visual.modulate


func _flash_hit(is_critical: bool = false) -> void:
	_hit_flash_critical = is_critical
	_hit_flash_left = 0.12 if is_critical else 0.1
	if is_critical:
		visual.modulate = Color(1.55, 0.42, 0.42, 1.0)
	else:
		visual.modulate = Color(1.4, 1.4, 1.4, 1.0)


func _get_resting_modulate() -> Color:
	if _status_controller == null:
		return _rest_visual_modulate
	var intensity: float = _status_controller.get_status_intensity()
	if intensity <= 0.0:
		return _rest_visual_modulate
	return _rest_visual_modulate.lerp(_status_controller.get_status_color(), intensity)


func _update_hit_flash(delta: float) -> void:
	if _hit_flash_left <= 0.0:
		visual.modulate = _get_resting_modulate()
		return
	var duration: float = 0.12 if _hit_flash_critical else 0.1
	_hit_flash_left = maxf(_hit_flash_left - delta, 0.0)
	var t: float = _hit_flash_left / duration
	var flash_color: Color = (
		Color(1.55, 0.42, 0.42, 1.0) if _hit_flash_critical else Color(1.4, 1.4, 1.4, 1.0)
	)
	visual.modulate = _get_resting_modulate().lerp(flash_color, t)
	if _hit_flash_left <= 0.0:
		visual.modulate = _get_resting_modulate()


func kill_from_environment() -> void:
	if health.current_health <= 0:
		return
	_killed_by_environment = true
	health.take_damage(health.max_health)


func _on_died() -> void:
	if _killed_by_environment:
		RunManager.record_environmental_kill()
	else:
		RunManager.record_enemy_kill()
		RelicEffects.on_enemy_killed(self)
	GameAudio.play_enemy_death()
	HitFeedback.on_enemy_died()
	queue_free()


func _get_player() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player") as CharacterBody2D
