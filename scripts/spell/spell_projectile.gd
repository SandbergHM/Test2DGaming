class_name SpellProjectile
extends RigidBody2D
## Impulse-launched bolt; knocks rigid bodies and damages on contact.

@export var launch_impulse: float = 580.0
@export var hit_impulse: float = 420.0
@export var damage: int = 12
@export var lifetime: float = 4.0

var spell_id: String = ""
var pierce_remaining: int = 0
var ricochet_remaining: int = 0
var is_chain_strike: bool = false

var _launched: bool = false


func _ready() -> void:
	add_to_group("spell_projectile")
	# Layer 4 (spells) — mask excludes other spells; exceptions cover same-frame spawns.
	collision_layer = 8
	collision_mask = 7
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)
	call_deferred("_ignore_other_projectiles")


func _ignore_other_projectiles() -> void:
	for node in get_tree().get_nodes_in_group("spell_projectile"):
		if node == self or not node is PhysicsBody2D:
			continue
		add_collision_exception_with(node)
		node.add_collision_exception_with(self)


func launch(direction: Vector2) -> void:
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	linear_velocity = direction * (launch_impulse / mass)
	_launched = true


func _on_body_entered(body: Node2D) -> void:
	if body == self:
		return
	if body.is_in_group("spell_projectile") or body is SpellProjectile:
		return
	if body.is_in_group("player"):
		return
	if _try_ricochet_off_world(body):
		return
	var hit_pos: Vector2 = global_position
	var hit_enemy := body.has_method("take_damage") and body.is_in_group("enemy")
	var hit_crate := body.is_in_group("crate") and body.has_method("take_damage")
	if body is RigidBody2D:
		var rigid_body: RigidBody2D = body as RigidBody2D
		# Fast bolts can end up past the target when the contact fires; use travel
		# direction so knockback matches shot direction instead of snapping toward the caster.
		var impulse_dir: Vector2 = linear_velocity.normalized()
		if impulse_dir.is_zero_approx():
			impulse_dir = (rigid_body.global_position - hit_pos).normalized()
		if impulse_dir.is_zero_approx():
			impulse_dir = Vector2.RIGHT
		rigid_body.apply_central_impulse(impulse_dir * hit_impulse)
	if hit_enemy:
		var brittle_mult: float = RelicEffects.get_brittle_damage_multiplier(body)
		var hit := CombatDamage.compute_hit(damage, brittle_mult, is_chain_strike)
		body.take_damage(hit.amount, hit.style, hit.is_crit, linear_velocity)
		if spell_id == SpellRegistry.BOLT:
			HitSpark.spawn(hit_pos)
	elif hit_crate:
		var crate_damage: int = maxi(1, int(float(damage) * 0.9))
		body.take_damage(crate_damage)
		if spell_id == SpellRegistry.BOLT:
			HitSpark.spawn(hit_pos)
	if spell_id == SpellRegistry.BOLT and hit_enemy:
		RelicEffects.on_bolt_hit(self, body, hit_pos)
		RelicEffects.on_bolt_hit_enemy(body)
	var should_destroy := true
	if pierce_remaining > 0 and hit_enemy:
		pierce_remaining -= 1
		should_destroy = false
	elif pierce_remaining > 0 and body.is_in_group("crate"):
		should_destroy = false
	if should_destroy:
		queue_free()


func _try_ricochet_off_world(body: Node2D) -> bool:
	if ricochet_remaining <= 0 or spell_id != SpellRegistry.BOLT:
		return false
	if not body is StaticBody2D:
		return false
	var normal: Vector2 = (global_position - body.global_position).normalized()
	if normal.is_zero_approx():
		normal = -linear_velocity.normalized()
	if normal.is_zero_approx():
		normal = Vector2.UP
	linear_velocity = linear_velocity.bounce(normal) * RelicEffects.get_ricochet_speed_retain()
	ricochet_remaining -= 1
	HitSpark.spawn(global_position)
	return true
