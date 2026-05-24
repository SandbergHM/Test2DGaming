class_name SpellCaster
extends Node2D
## Spawns physics-driven spells using run progression stats.

@export var base_cast_cooldown: float = 0.15

var _cooldown_left: float = 0.0


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)


func try_cast(
	spell_id: String,
	aim_direction: Vector2,
	spawn_global: Vector2,
	skip_cooldown: bool = false,
) -> bool:
	if _cooldown_left > 0.0 and not skip_cooldown:
		return false
	if not RunManager.has_spell(spell_id):
		return false
	if RunManager.is_overcharge_ready():
		RunManager.try_activate_overcharge_cast()
		RelicEffects.on_overcharge_triggered(spawn_global)
	var definition := SpellRegistry.get_definition(spell_id)
	if definition == null or definition.spell_scene == null:
		return false
	if spell_id == SpellRegistry.GRAPPLE:
		return _try_cast_grapple(definition, aim_direction, spawn_global, skip_cooldown)

	var spell: Node = definition.spell_scene.instantiate()
	if not spell.has_method("launch"):
		spell.queue_free()
		return false
	var spawn_root := _get_spell_spawn_root()
	spawn_root.add_child(spell)
	spell.global_position = spawn_global
	_apply_run_modifiers(spell, spell_id)
	if spell is SpellProjectile:
		RelicEffects.configure_projectile(spell as SpellProjectile, spell_id)
	spell.launch(aim_direction.normalized())
	if not skip_cooldown:
		_cooldown_left = base_cast_cooldown * RunManager.cast_cooldown_mult
	GameAudio.play_cast(spell_id)
	return true


func _try_cast_grapple(
	definition: SpellDefinition,
	aim_direction: Vector2,
	spawn_global: Vector2,
	skip_cooldown: bool,
) -> bool:
	var spell: SpellGrapple = definition.spell_scene.instantiate() as SpellGrapple
	if spell == null:
		return false
	var spawn_root := _get_spell_spawn_root()
	spawn_root.add_child(spell)
	spell.global_position = spawn_global
	_apply_run_modifiers(spell, SpellRegistry.GRAPPLE)
	if not spell.try_fire(aim_direction):
		spell.queue_free()
		return false
	spell.queue_free()
	if not skip_cooldown:
		_cooldown_left = spell.cast_cooldown * RunManager.cast_cooldown_mult
	GameAudio.play_cast(SpellRegistry.GRAPPLE)
	return true


func _get_spell_spawn_root() -> Node:
	var spawn_root: Node = get_tree().get_first_node_in_group("combat_room")
	if spawn_root == null:
		spawn_root = get_tree().get_first_node_in_group("hub")
	if spawn_root == null:
		spawn_root = get_tree().current_scene
	return spawn_root


func _apply_run_modifiers(spell: Node, spell_id: String) -> void:
	var damage_mult: float = RunManager.get_spell_damage_multiplier(spell_id)
	var impulse_mult: float = (
		RunManager.get_spell_impulse_multiplier(spell_id)
		* RunManager.get_overcharge_impulse_multiplier()
	)
	damage_mult *= RunManager.get_overcharge_damage_multiplier()
	if spell is SpellProjectile:
		var projectile := spell as SpellProjectile
		projectile.damage = maxi(1, int(projectile.damage * damage_mult))
		projectile.hit_impulse *= impulse_mult
		projectile.launch_impulse *= impulse_mult
	elif spell is SpellForceBurst:
		var burst := spell as SpellForceBurst
		burst.damage = maxi(1, int(burst.damage * damage_mult))
		burst.impulse_strength *= impulse_mult
	elif spell is SpellGravityWell:
		var well := spell as SpellGravityWell
		well.damage_per_second = maxi(1, int(well.damage_per_second * damage_mult))
		well.pull_strength *= impulse_mult
		if RunManager.has_relic(RelicRegistry.COLLAPSING_WELL):
			well.duration *= 1.2
	elif spell is SpellGrapple:
		var grapple := spell as SpellGrapple
		grapple.pull_speed *= impulse_mult
		grapple.max_range *= lerpf(1.0, 1.12, impulse_mult - 1.0)
