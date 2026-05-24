class_name CombatDamage
extends RefCounted
## Rolls crits and builds damage numbers for player-owned hits.


class HitResult:
	var amount: int = 0
	var is_crit: bool = false
	var style: DamageNumber.Style = DamageNumber.Style.NORMAL


static func compute_hit(
	raw_damage: int,
	brittle_mult: float = 1.0,
	is_chain_strike: bool = false,
) -> HitResult:
	var result := HitResult.new()
	result.amount = maxi(1, int(float(raw_damage) * brittle_mult))
	result.amount = RelicEffects.modify_outgoing_spell_damage(result.amount)
	result.is_crit = RunManager.roll_critical_strike()
	if result.is_crit:
		result.amount = maxi(
			1,
			int(float(result.amount) * RunManager.get_crit_damage_multiplier()),
		)
	if result.is_crit:
		result.style = DamageNumber.Style.CRIT
	elif is_chain_strike:
		result.style = DamageNumber.Style.CHAIN
	elif brittle_mult > 1.0:
		result.style = DamageNumber.Style.BRITTLE
	return result


## Direction damage travels: from `source` toward `target` (for shielder frontal checks).
static func hit_direction_from_source(source: Vector2, target: Node2D) -> Vector2:
	if target == null:
		return Vector2.UP
	var direction := (target.global_position - source).normalized()
	return Vector2.UP if direction.is_zero_approx() else direction


static func apply_to(
	target: Node,
	raw_damage: int,
	brittle_mult: float = 1.0,
	is_chain_strike: bool = false,
	hit_direction: Vector2 = Vector2.ZERO,
) -> void:
	if not target.has_method("take_damage"):
		return
	var hit := compute_hit(raw_damage, brittle_mult, is_chain_strike)
	target.take_damage(hit.amount, hit.style, hit.is_crit, hit_direction)
