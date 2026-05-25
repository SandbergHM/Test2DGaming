extends CharacterBody2D

const BASE_SPEED := 220.0
const BASE_ACCEL := 1800.0
const FRICTION := 1400.0
const JUMP_VELOCITY := -420.0
## Window after leaving a ledge during which a jump still fires (forgives missed-input timing).
const COYOTE_TIME := 0.08
## Window before landing during which a queued jump press is remembered (forgives early presses).
const JUMP_BUFFER := 0.10
## Horizontal burst applied when the player taps the dash key.
const DASH_SPEED := 620.0
## How long the dash overrides gravity and horizontal control.
const DASH_DURATION := 0.16
## Time between dashes; starts ticking when a dash ends.
const DASH_COOLDOWN := 0.55
## Damage is ignored during this window (DASH_DURATION + small buffer for trailing hits).
const DASH_IFRAMES := 0.18

@onready var spell_caster: SpellCaster = $SpellCaster
@onready var aim_pivot: Node2D = $AimPivot
@onready var cast_point: Marker2D = $AimPivot/CastPoint
@onready var health: Health = $Health
@onready var visual: Polygon2D = $Visual

var _selected_slot: int = 0
var _rest_visual_modulate: Color = Color.WHITE
var _hit_flash_left: float = 0.0
var _grapple_anchor: Vector2 = Vector2.ZERO
var _grapple_pull_speed: float = 0.0
var _grapple_line: Line2D
const GRAPPLE_ARRIVE_DISTANCE := 16.0
const GRAPPLE_MAX_DURATION := 1.4
var _grapple_time_left: float = 0.0
var _squeeze_stuck_frames: int = 0
var _coyote_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _dash_iframes_left: float = 0.0
var _dash_direction: float = 1.0
var _facing_x: float = 1.0


func _ready() -> void:
	add_to_group("player")
	_rest_visual_modulate = visual.modulate
	health.damaged.connect(_on_damaged)
	apply_run_stats(true)
	RunManager.stats_changed.connect(_on_run_stats_changed)
	RunManager.relic_acquired.connect(_on_relic_acquired)


func _exit_tree() -> void:
	if RunManager.stats_changed.is_connected(_on_run_stats_changed):
		RunManager.stats_changed.disconnect(_on_run_stats_changed)
	if RunManager.relic_acquired.is_connected(_on_relic_acquired):
		RunManager.relic_acquired.disconnect(_on_relic_acquired)
	if health.damaged.is_connected(_on_damaged):
		health.damaged.disconnect(_on_damaged)


func apply_run_stats(full_heal: bool = false) -> void:
	if full_heal:
		health.reset_to_max(RunManager.get_player_max_health())
	else:
		health.set_max_health(RunManager.get_player_max_health())
	RelicEffects.setup_player(self)


func _physics_process(delta: float) -> void:
	if RunManager.is_run_active:
		RunManager.tick_overcharge(delta)
	_handle_movement(delta)
	_handle_aim()
	_handle_spells()
	_update_hit_flash(delta)
	_update_overcharge_visual()


func get_move_speed() -> float:
	return BASE_SPEED * RunManager.move_speed_mult


func get_accel() -> float:
	return BASE_ACCEL * RunManager.move_speed_mult


func _handle_movement(delta: float) -> void:
	_tick_dash_timers(delta)

	if is_grappling():
		_apply_grapple_movement(delta)
		move_and_slide()
		PlayerSqueezePrevention.resolve(self)
		RelicEffects.try_kinetic_ram(self)
		if get_slide_collision_count() > 0:
			cancel_grapple()
		return

	var input_x: float = Input.get_axis("move_left", "move_right")
	if input_x != 0.0:
		_facing_x = signf(input_x)

	if Input.is_action_just_pressed("dash"):
		_try_start_dash(input_x)

	if _dash_time_left > 0.0:
		_apply_dash_movement()
		move_and_slide()
		PlayerSqueezePrevention.resolve(self)
		RelicEffects.try_kinetic_ram(self)
		_track_squeeze_stuck(delta)
		return

	if not is_on_floor():
		velocity += get_gravity() * RunManager.get_room_gravity_scale() * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

	if input_x != 0.0:
		velocity.x = move_toward(velocity.x, input_x * get_move_speed(), get_accel() * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	_update_jump_timers(delta)
	_try_consume_jump()

	move_and_slide()
	PlayerSqueezePrevention.resolve(self)
	RelicEffects.try_kinetic_ram(self)
	_track_squeeze_stuck(delta)


## Decay dash duration, cooldown and i-frame windows every physics tick.
func _tick_dash_timers(delta: float) -> void:
	if _dash_time_left > 0.0:
		_dash_time_left = maxf(_dash_time_left - delta, 0.0)
	elif _dash_cooldown_left > 0.0:
		_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	if _dash_iframes_left > 0.0:
		_dash_iframes_left = maxf(_dash_iframes_left - delta, 0.0)


## Begin a dash if the cooldown is ready and we're not mid-grapple.
func _try_start_dash(input_x: float) -> void:
	if _dash_cooldown_left > 0.0 or _dash_time_left > 0.0 or is_grappling():
		return
	if input_x != 0.0:
		_dash_direction = signf(input_x)
	elif absf(velocity.x) > 1.0:
		_dash_direction = signf(velocity.x)
	else:
		_dash_direction = _facing_x
	_dash_time_left = DASH_DURATION
	_dash_cooldown_left = DASH_COOLDOWN
	_dash_iframes_left = DASH_IFRAMES
	_jump_buffer_left = 0.0
	_spawn_dash_trail()


## Override velocity for the duration of the dash (flat horizontal burst, no gravity).
func _apply_dash_movement() -> void:
	velocity.x = _dash_direction * DASH_SPEED
	velocity.y = 0.0


## Tick coyote and jump-buffer windows. Coyote refreshes on the ground; jump buffer
## arms on a fresh press and decays each frame.
func _update_jump_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_left = COYOTE_TIME
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_left = JUMP_BUFFER
	else:
		_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)


## Jump fires when a recent press (buffer) meets a recent ground frame (coyote).
func _try_consume_jump() -> void:
	if _jump_buffer_left <= 0.0 or _coyote_left <= 0.0:
		return
	velocity.y = JUMP_VELOCITY
	_jump_buffer_left = 0.0
	_coyote_left = 0.0


func is_grappling() -> bool:
	return _grapple_pull_speed > 0.0


func begin_grapple(anchor: Vector2, pull_speed: float) -> bool:
	if is_grappling():
		return false
	_grapple_anchor = anchor
	_grapple_pull_speed = pull_speed
	_grapple_time_left = GRAPPLE_MAX_DURATION
	_ensure_grapple_line()
	_update_grapple_line()
	RelicEffects.on_grapple_latched(anchor)
	return true


func cancel_grapple() -> void:
	_grapple_pull_speed = 0.0
	_grapple_time_left = 0.0
	if _grapple_line:
		_grapple_line.visible = false


func _apply_grapple_movement(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		cancel_grapple()
		return
	_grapple_time_left = maxf(_grapple_time_left - delta, 0.0)
	if _grapple_time_left <= 0.0:
		cancel_grapple()
		return
	var to_anchor := _grapple_anchor - global_position
	var distance := to_anchor.length()
	if distance <= GRAPPLE_ARRIVE_DISTANCE:
		global_position = _grapple_anchor
		velocity = Vector2.ZERO
		RelicEffects.on_grapple_arrived(_grapple_anchor)
		cancel_grapple()
		return
	var direction := to_anchor / distance
	var speed := _grapple_pull_speed * RunManager.get_spell_impulse_multiplier(SpellRegistry.GRAPPLE)
	velocity = direction * speed
	var steer := Input.get_axis("move_left", "move_right")
	if steer != 0.0:
		velocity.x += steer * get_move_speed() * 0.35
	_update_grapple_line()


func _ensure_grapple_line() -> void:
	if _grapple_line != null:
		_grapple_line.visible = true
		return
	_grapple_line = Line2D.new()
	_grapple_line.width = 2.5
	_grapple_line.default_color = Color(0.7, 0.88, 1.0, 0.9)
	_grapple_line.z_index = 6
	add_child(_grapple_line)


func _update_grapple_line() -> void:
	if _grapple_line == null:
		return
	_grapple_line.points = PackedVector2Array([Vector2.ZERO, to_local(_grapple_anchor)])


func _track_squeeze_stuck(delta: float) -> void:
	var input_x: float = Input.get_axis("move_left", "move_right")
	if input_x == 0.0 or absf(velocity.x) > 24.0:
		_squeeze_stuck_frames = 0
		return
	if not PlayerSqueezePrevention.is_cramped(self):
		_squeeze_stuck_frames = 0
		return
	_squeeze_stuck_frames += 1
	if _squeeze_stuck_frames >= maxi(4, int(0.12 / delta)):
		global_position.y -= RunBalance.SQUEEZE_NUDGE
		velocity.y = minf(velocity.y, RunBalance.SQUEEZE_POP_VELOCITY)
		PlayerSqueezePrevention.resolve(self)
		_squeeze_stuck_frames = 0


func _handle_aim() -> void:
	var mouse: Vector2 = get_global_mouse_position()
	aim_pivot.look_at(mouse)


func _handle_spells() -> void:
	var equipped: Array[String] = RunManager.get_equipped_spells()
	if equipped.is_empty():
		return
	if Input.is_action_just_pressed("spell_1") and equipped.size() > 0:
		_selected_slot = 0
	if Input.is_action_just_pressed("spell_2") and equipped.size() > 1:
		_selected_slot = 1
	if Input.is_action_just_pressed("spell_3") and equipped.size() > 2:
		_selected_slot = 2
	if Input.is_action_just_pressed("spell_4") and equipped.size() > 3:
		_selected_slot = 3
	if Input.is_action_pressed("cast_spell") and _selected_slot < equipped.size():
		var spell_id: String = equipped[_selected_slot]
		var aim: Vector2 = Vector2.RIGHT.rotated(aim_pivot.global_rotation)
		var spawn: Vector2 = cast_point.global_position
		if spell_caster.try_cast(spell_id, aim, spawn):
			RelicEffects.try_momentum_bolt_cast(spell_caster, spell_id, aim, spawn, self)


func take_damage(amount: int) -> void:
	if _dash_iframes_left > 0.0:
		return
	health.take_damage(RelicEffects.modify_incoming_damage(amount))


## Drop a few fading ghost copies of the player polygon behind the dash for "swoosh" feel.
func _spawn_dash_trail() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	for i in 4:
		var ghost := Polygon2D.new()
		ghost.polygon = visual.polygon
		ghost.color = Color(0.7, 0.9, 1.0, 0.55)
		ghost.z_index = visual.z_index - 1
		parent.add_child(ghost)
		ghost.global_position = global_position - Vector2(_dash_direction * float(i) * 6.0, 0.0)
		ghost.global_rotation = visual.global_rotation
		var tween := ghost.create_tween()
		tween.set_parallel(true)
		tween.tween_property(ghost, "modulate:a", 0.0, 0.18 + float(i) * 0.02)
		tween.tween_property(ghost, "scale", Vector2(0.85, 0.85), 0.18)
		tween.chain().tween_callback(ghost.queue_free)


func _on_damaged(amount: int) -> void:
	HitFeedback.on_player_damaged(amount)
	GameAudio.play_player_hurt()
	_flash_hit()


func _flash_hit() -> void:
	_hit_flash_left = 0.14
	visual.modulate = Color(1.7, 0.32, 0.38, 1.0)


func _update_hit_flash(delta: float) -> void:
	if _hit_flash_left <= 0.0:
		return
	const DURATION := 0.14
	const FLASH_COLOR := Color(1.7, 0.32, 0.38, 1.0)
	_hit_flash_left = maxf(_hit_flash_left - delta, 0.0)
	var t: float = _hit_flash_left / DURATION
	visual.modulate = _rest_visual_modulate.lerp(FLASH_COLOR, t)
	if _hit_flash_left <= 0.0:
		visual.modulate = _rest_visual_modulate


func _update_overcharge_visual() -> void:
	if _hit_flash_left > 0.0:
		return
	if RunManager.is_overcharge_ready():
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		visual.modulate = _rest_visual_modulate.lerp(Color(1.35, 1.15, 0.45, 1.0), 0.22 + pulse * 0.18)
	elif RunManager.is_overcharge_cast_active():
		visual.modulate = _rest_visual_modulate.lerp(Color(1.25, 1.05, 0.55, 1.0), 0.35)
	else:
		visual.modulate = _rest_visual_modulate


func _on_run_stats_changed() -> void:
	apply_run_stats()


func _on_relic_acquired(_relic_id: String) -> void:
	RelicEffects.setup_player(self)
