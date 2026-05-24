class_name PhysicsCrate
extends RigidBody2D
## Destructible physics prop. Variants (Heavy/Bomb/Health) and kinetic impact damage
## let players knock crates into enemies for extra damage.

enum CrateType { NORMAL, HEAVY, BOMB, HEALTH }

const IMPACT_MIN_SPEED: float = 280.0
const IMPACT_DAMAGE_PER_SPEED: float = 0.045
const IMPACT_COOLDOWN: float = 0.18
const IMPACT_SELF_DAMAGE: int = 4
const BOMB_RADIUS: float = 96.0
const BOMB_DAMAGE: int = 22
const BOMB_IMPULSE: float = 520.0
const HEALTH_DROP_AMOUNT: int = 14

@export var max_health: int = 36
@export var crate_type: CrateType = CrateType.NORMAL

@onready var health: Health = $Health
@onready var visual: Polygon2D = $Visual

var _rest_color: Color = Color.WHITE
var _hit_flash_left: float = 0.0
var _impact_cooldown_left: float = 0.0


func _ready() -> void:
	add_to_group("crate")
	_configure_variant()
	_rest_color = visual.color
	health.reset_to_max(max_health)
	health.died.connect(_on_destroyed)
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_on_body_entered)


## Apply per-variant tuning (visuals, mass, health).
func _configure_variant() -> void:
	match crate_type:
		CrateType.HEAVY:
			mass = 6.0
			max_health = 80
			visual.color = Color(0.55, 0.58, 0.62, 1.0)
		CrateType.BOMB:
			mass = 2.2
			max_health = 24
			visual.color = Color(0.85, 0.32, 0.28, 1.0)
			_add_variant_marker(Color(1.0, 0.85, 0.35, 1.0))
		CrateType.HEALTH:
			mass = 1.8
			max_health = 22
			visual.color = Color(0.42, 0.82, 0.45, 1.0)
			_add_variant_marker(Color(0.95, 1.0, 0.95, 1.0))
		_:
			mass = 2.5
			max_health = 36
			visual.color = Color(0.75, 0.55, 0.25, 1.0)


## Small inner diamond on special crates so players can spot them at a glance.
func _add_variant_marker(color: Color) -> void:
	var marker := Polygon2D.new()
	marker.color = color
	marker.polygon = PackedVector2Array([
		Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0),
	])
	add_child(marker)


func take_damage(
	amount: int,
	popup_style: DamageNumber.Style = DamageNumber.Style.NORMAL,
	is_critical: bool = false,
	_hit_direction: Vector2 = Vector2.ZERO,
) -> void:
	if health.current_health <= 0:
		return
	var final_amount: int = maxi(1, RelicEffects.modify_outgoing_spell_damage(amount))
	if final_amount > 0:
		var display_style: DamageNumber.Style = (
			DamageNumber.Style.CRIT if is_critical else popup_style
		)
		DamageNumber.spawn(global_position, final_amount, display_style)
		_flash_hit()
	health.take_damage(final_amount)


func _flash_hit() -> void:
	_hit_flash_left = 0.08
	visual.modulate = Color(1.35, 1.2, 0.9, 1.0)


func _physics_process(delta: float) -> void:
	_impact_cooldown_left = maxf(_impact_cooldown_left - delta, 0.0)
	if _hit_flash_left <= 0.0:
		return
	_hit_flash_left = maxf(_hit_flash_left - delta, 0.0)
	var t: float = _hit_flash_left / 0.08
	visual.modulate = _rest_color.lerp(Color(1.35, 1.2, 0.9, 1.0), t)
	if _hit_flash_left <= 0.0:
		visual.modulate = _rest_color


## Kinetic impact: if the crate is moving fast and contacts an enemy, deal damage and knock them.
func _on_body_entered(body: Node) -> void:
	if _impact_cooldown_left > 0.0:
		return
	if body == null or not is_instance_valid(body):
		return
	if not body.is_in_group("enemy") or not body.has_method("take_damage"):
		return
	var speed: float = linear_velocity.length()
	if speed < IMPACT_MIN_SPEED:
		return
	_impact_cooldown_left = IMPACT_COOLDOWN
	var raw_damage: int = int(speed * IMPACT_DAMAGE_PER_SPEED * mass)
	if crate_type == CrateType.HEAVY:
		raw_damage = int(float(raw_damage) * 1.4)
	raw_damage = maxi(4, raw_damage)
	var hit_dir: Vector2 = linear_velocity.normalized()
	if hit_dir.is_zero_approx() and body is Node2D:
		hit_dir = ((body as Node2D).global_position - global_position).normalized()
	var brittle_mult: float = RelicEffects.get_brittle_damage_multiplier(body)
	CombatDamage.apply_to(body as Node, raw_damage, brittle_mult, false, hit_dir)
	if body is RigidBody2D:
		(body as RigidBody2D).apply_central_impulse(hit_dir * speed * mass * 0.45)
	# Hard impacts chip the crate too.
	health.take_damage(IMPACT_SELF_DAMAGE)


func _on_destroyed() -> void:
	var destroy_pos: Vector2 = global_position
	RunManager.record_crate_destroyed()
	match crate_type:
		CrateType.BOMB:
			RelicEffects.detonate_at(destroy_pos, BOMB_RADIUS, BOMB_DAMAGE, BOMB_IMPULSE)
			HitFeedback.on_explosion(destroy_pos, 1.2)
		CrateType.HEALTH:
			RunManager.request_player_heal(HEALTH_DROP_AMOUNT)
			DamageNumber.spawn(
				destroy_pos + Vector2(0.0, -10.0),
				HEALTH_DROP_AMOUNT,
				DamageNumber.Style.CHAIN,
			)
		_:
			pass
	RelicEffects.on_crate_destroyed(self, destroy_pos)
	_spawn_debris()
	queue_free()


func _spawn_debris() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in 4:
		var shard := Polygon2D.new()
		shard.color = _rest_color.darkened(0.15)
		shard.polygon = PackedVector2Array([
			Vector2(-3, -2), Vector2(4, -1), Vector2(2, 3), Vector2(-2, 2),
		])
		parent.add_child(shard)
		shard.global_position = global_position + Vector2(randf_range(-8, 8), randf_range(-8, 8))
		shard.rotation = randf() * TAU
		var tween := shard.create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "global_position", shard.global_position + Vector2(randf_range(-20, 20), randf_range(-28, -8)), 0.35)
		tween.tween_property(shard, "modulate:a", 0.0, 0.35)
		tween.chain().tween_callback(shard.queue_free)
