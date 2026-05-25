class_name PhysicsBoss
extends PhysicsEnemy

## Final-room boss: slow chase, periodic pull, telegraphed radial slam.

const SLAM_RADIUS := 128.0
const SLAM_DAMAGE := 20
const SLAM_IMPULSE := 700.0
const SLAM_WINDUP := 1.2
const SLAM_COOLDOWN := 4.8
const PULL_COOLDOWN := 8.0
const PULL_IMPULSE := 420.0
const PULL_RANGE := 440.0
const SLAM_TRIGGER_MIN := 70.0
const SLAM_TRIGGER_MAX := 200.0

enum BossState { CHASE, SLAM_WINDUP }

var _boss_state: BossState = BossState.CHASE
var _slam_cooldown: float = 2.5
var _pull_cooldown: float = 4.0
var _slam_timer: float = 0.0
var _slam_direction: Vector2 = Vector2.DOWN
var _slam_ring: Line2D
var _boss_crown: Polygon2D


func _ready() -> void:
	super._ready()
	add_to_group("boss")


func _setup_visuals() -> void:
	_ensure_telegraph_line()


func configure(definition: EnemyDefinition, max_health: int) -> void:
	super.configure(definition, max_health)
	_ensure_boss_visuals()
	_boss_state = BossState.CHASE
	_slam_cooldown = 2.5
	_pull_cooldown = 4.0


func _ensure_boss_visuals() -> void:
	if _boss_crown == null:
		_boss_crown = Polygon2D.new()
		_boss_crown.name = "BossCrown"
		_boss_crown.color = Color(0.35, 0.95, 1.0, 0.85)
		_boss_crown.polygon = PackedVector2Array([
			-32, 0, -22, -22, 0, -32, 22, -22, 32, 0, 22, 22, 0, 32, -22, 22,
		])
		_boss_crown.scale = Vector2.ONE * _definition.visual_scale * 1.1
		add_child(_boss_crown)
		move_child(_boss_crown, 0)
	visual.modulate = Color(1.1, 1.05, 1.2, 1.0)


func _ensure_slam_ring() -> void:
	if _slam_ring:
		return
	_slam_ring = Line2D.new()
	_slam_ring.name = "SlamTelegraph"
	_slam_ring.width = 4.0
	_slam_ring.default_color = Color(0.4, 0.9, 1.0, 0.75)
	_slam_ring.closed = true
	var pts: PackedVector2Array = []
	var segments := 24
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(angle), sin(angle)) * SLAM_RADIUS * 0.35)
	_slam_ring.points = pts
	_slam_ring.visible = false
	add_child(_slam_ring)


func _physics_process(delta: float) -> void:
	_update_hit_flash(delta)
	if _definition == null:
		return
	_contact_cooldown = maxf(_contact_cooldown - delta, 0.0)
	_try_contact_damage_player()
	var player := _get_player()
	if player == null:
		return
	if _status_controller != null and _status_controller.is_stunned():
		_cancel_boss_slam()
		return
	var offset: Vector2 = player.global_position - global_position
	var distance: float = offset.length()
	if distance > _definition.aggro_range:
		_cancel_boss_slam()
		return
	var direction: Vector2 = offset / maxf(distance, 1.0)
	match _boss_state:
		BossState.SLAM_WINDUP:
			_boss_slam_windup(delta, direction)
		_:
			_boss_chase_ai(delta, direction, distance, player)


func _boss_chase_ai(
	delta: float,
	direction: Vector2,
	distance: float,
	player: CharacterBody2D,
) -> void:
	_slam_cooldown = maxf(_slam_cooldown - delta, 0.0)
	_pull_cooldown = maxf(_pull_cooldown - delta, 0.0)
	_apply_chase(direction * 0.55)
	if _pull_cooldown <= 0.0 and distance <= PULL_RANGE:
		_execute_pull(player)
	if (
		_slam_cooldown <= 0.0
		and distance >= SLAM_TRIGGER_MIN
		and distance <= SLAM_TRIGGER_MAX
	):
		_begin_slam_windup(direction)


func _begin_slam_windup(direction: Vector2) -> void:
	_boss_state = BossState.SLAM_WINDUP
	_slam_timer = SLAM_WINDUP
	_slam_direction = direction
	linear_velocity *= 0.2
	_ensure_slam_ring()
	_slam_ring.visible = true


func _cancel_boss_slam() -> void:
	if _boss_state != BossState.SLAM_WINDUP:
		return
	_boss_state = BossState.CHASE
	if _slam_ring:
		_slam_ring.visible = false


func _boss_slam_windup(delta: float, direction: Vector2) -> void:
	_slam_timer -= delta
	linear_velocity *= 0.78
	if _slam_ring:
		var t: float = 1.0 - _slam_timer / SLAM_WINDUP
		var scale: float = lerpf(0.35, 1.0, t)
		_slam_ring.scale = Vector2(scale, scale)
		_slam_ring.default_color = Color(0.35 + 0.5 * t, 0.85, 1.0, 0.5 + 0.45 * t)
	_slam_direction = direction
	if _slam_timer <= 0.0:
		_execute_slam()
		_boss_state = BossState.CHASE
		if _slam_ring:
			_slam_ring.visible = false
		_slam_cooldown = SLAM_COOLDOWN


func _execute_slam() -> void:
	RelicEffects.detonate_at(global_position, SLAM_RADIUS, SLAM_DAMAGE, SLAM_IMPULSE)
	var player := _get_player()
	if player != null:
		var to_player: Vector2 = player.global_position - global_position
		if to_player.length() <= SLAM_RADIUS:
			player.take_damage(SLAM_DAMAGE)
			var knock: Vector2 = to_player.normalized() if not to_player.is_zero_approx() else Vector2.UP
			player.velocity += knock * SLAM_IMPULSE * 0.38
	GameAudio.play_hit(SLAM_DAMAGE)


func _execute_pull(player: CharacterBody2D) -> void:
	_pull_cooldown = PULL_COOLDOWN
	var direction: Vector2 = (global_position - player.global_position).normalized()
	player.velocity += direction * PULL_IMPULSE * 0.35
	linear_velocity += -direction * PULL_IMPULSE * 0.15
