class_name RelicEffects
extends RefCounted

const MINI_BOLT_SCENE := preload("res://scenes/spell/spell_bolt.tscn")
const GRAVITY_WELL_SCENE := preload("res://scenes/spell/spell_gravity_well.tscn")
const ShrapnelBurstVfx := preload("res://scripts/vfx/shrapnel_burst_vfx.gd")
const CHAIN_RANGE := 140.0
const CHAIN_CHANCE := 0.4
const CRATE_EXPLOSION_RADIUS := 90.0
const CRATE_EXPLOSION_DAMAGE := 14
const CRATE_EXPLOSION_IMPULSE := 380.0
const WELL_IMPLosion_RADIUS := 100.0
const WELL_IMPLOSION_DAMAGE := 16
const WELL_IMPLOSION_IMPULSE := 520.0
const THORN_DAMAGE := 8
const THORN_IMPULSE := 320.0
const SHRAPNEL_RING_DAMAGE := 6
const SHRAPNEL_RING_RADIUS := 72.0
const KINETIC_RAM_MIN_SPEED: float = 150.0
const KINETIC_RAM_DAMAGE: int = 16
const KINETIC_RAM_IMPULSE: float = 520.0
const KINETIC_RAM_COOLDOWN: float = 0.35
const RICOCHET_SPEED_RETAIN: float = 0.88
const HOOKWELL_DURATION: float = 1.75
const HOOKWELL_PULL: float = 240.0
const HOOKWELL_DPS: int = 4
const HOOKWELL_POP_RADIUS: float = 72.0
const HOOKWELL_POP_DAMAGE: int = 12
const HOOKWELL_POP_IMPULSE: float = 420.0
const EMBER_HOOK_BURN_RADIUS: float = 56.0


static func setup_player(player: CharacterBody2D) -> void:
	_teardown_player_relics(player)
	if RunManager.has_relic(RelicRegistry.THORN_SHELL):
		_attach_thorn_shell(player)


static func teardown_player(player: CharacterBody2D) -> void:
	_teardown_player_relics(player)


static func modify_outgoing_spell_damage(base_damage: int) -> int:
	return maxi(1, int(round(float(base_damage) * RunManager.get_relic_outgoing_damage_multiplier())))


static func modify_incoming_damage(amount: int) -> int:
	if RunManager.has_relic(RelicRegistry.GLASS_CANNON):
		if RelicSynergyRegistry.is_active(RelicSynergyRegistry.BLOOD_PACT):
			return int(amount * 1.15)
		return int(amount * 1.25)
	return amount


static func get_brittle_damage_multiplier(body: Node2D) -> float:
	if not RunManager.has_relic(RelicRegistry.BRITTLE_CURSE):
		return 1.0
	if body is RigidBody2D:
		var speed: float = (body as RigidBody2D).linear_velocity.length()
		if speed > 70.0:
			return 1.5
	return 1.0


static func on_bolt_hit(projectile: SpellProjectile, body: Node2D, hit_pos: Vector2) -> void:
	var room := _get_combat_room()
	if room == null:
		return
	if (
		projectile != null
		and body != null
		and not _is_crate(body)
		and RunManager.has_relic(RelicRegistry.CHAIN_LIGHTNING)
		and randf() < _chain_lightning_chance()
	):
		var exclude_id: int = body.get_instance_id()
		room.call_deferred("relic_spawn_chain_bolt", hit_pos, exclude_id)


## Called when a crate is destroyed — hook relic effects here.
static func on_crate_destroyed(_crate: Node, world_pos: Vector2) -> void:
	var room := _get_combat_room()
	if room == null:
		return
	if RunManager.has_relic(RelicRegistry.VOLATILE_CRATES):
		room.call_deferred(
			"relic_detonate",
			world_pos,
			_crate_explosion_radius(),
			_crate_explosion_damage(),
			_crate_explosion_impulse(),
		)
	if RunManager.has_relic(RelicRegistry.SHRAPNEL_CORE):
		_apply_shrapnel_ring(world_pos, 340.0, SHRAPNEL_RING_DAMAGE)


static func on_burst_cast(burst: SpellForceBurst) -> void:
	if not RunManager.has_relic(RelicRegistry.SHRAPNEL_CORE):
		return
	_apply_shrapnel_ring(
		burst.global_position,
		burst.impulse_strength * 0.5,
		SHRAPNEL_RING_DAMAGE,
	)


static func on_well_expired(well: SpellGravityWell) -> void:
	if well.is_hookwell_relic:
		_on_hookwell_expired(well)
		return
	if not RunManager.has_relic(RelicRegistry.COLLAPSING_WELL):
		return
	detonate_at(
		well.global_position,
		WELL_IMPLosion_RADIUS,
		WELL_IMPLOSION_DAMAGE,
		WELL_IMPLOSION_IMPULSE,
	)
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.IMPLOSION_SHRAPNEL):
		_apply_shrapnel_ring(
			well.global_position,
			well.pull_strength * 0.55,
			SHRAPNEL_RING_DAMAGE + 2,
		)
	_heal_from_implosion(well.global_position, WELL_IMPLosion_RADIUS)


static func on_enemy_killed(enemy: Node) -> void:
	if not RunManager.has_relic(RelicRegistry.LIFE_DRAIN):
		return
	if enemy != null and is_instance_valid(enemy):
		var tree := enemy.get_tree()
		if tree:
			var player := tree.get_first_node_in_group("player") as CharacterBody2D
			if player:
				var health: Health = player.get_node("Health")
				health.heal(_life_drain_heal_amount())
				return
	RunManager.request_player_heal(_life_drain_heal_amount())


static func try_momentum_bolt_cast(
	caster: SpellCaster,
	spell_id: String,
	aim: Vector2,
	spawn: Vector2,
	player: CharacterBody2D,
) -> void:
	if spell_id != SpellRegistry.BOLT:
		return
	if not RunManager.has_relic(RelicRegistry.MOMENTUM_CAST):
		return
	if player.is_on_floor():
		return
	caster.try_cast(spell_id, aim.rotated(deg_to_rad(14.0)), spawn, true)


static func configure_projectile(projectile: SpellProjectile, spell_id: String) -> void:
	projectile.spell_id = spell_id
	if spell_id == SpellRegistry.BOLT and RunManager.has_relic(RelicRegistry.PIERCING_BOLT):
		projectile.pierce_remaining = 2
		if RelicSynergyRegistry.is_active(RelicSynergyRegistry.KINETIC_PIERCE):
			projectile.pierce_remaining += 1
	if spell_id == SpellRegistry.BOLT and RunManager.has_relic(RelicRegistry.RICOCHET_PARADOX):
		projectile.ricochet_remaining = 1
		if RelicSynergyRegistry.is_active(RelicSynergyRegistry.RICOCHET_PRISM):
			projectile.ricochet_remaining += 1


static func get_ricochet_speed_retain() -> float:
	return RICOCHET_SPEED_RETAIN


static func on_grapple_latched(anchor: Vector2) -> void:
	if not RunManager.has_relic(RelicRegistry.HOOKWELL_ANCHOR):
		return
	_spawn_hookwell(anchor)


## Called by SpellProjectile when a bolt hits an enemy.
static func on_bolt_hit_enemy(body: Node) -> void:
	if RunManager.has_relic(RelicRegistry.STATIC_CHARGE) and body.has_method("apply_status"):
		body.apply_status(StatusController.Element.SHOCK)


## Called by SpellForceBurst for each enemy struck by the burst.
static func on_burst_hit_enemy(body: Node) -> void:
	if RunManager.has_relic(RelicRegistry.SOAKING_BURST) and body.has_method("apply_status"):
		body.apply_status(StatusController.Element.WET)


## Called by SpellGravityWell each time an enemy's dwell-tick fires.
static func on_well_tick_enemy(body: Node) -> void:
	if RunManager.has_relic(RelicRegistry.CRYO_WELL) and body.has_method("apply_status"):
		body.apply_status(StatusController.Element.FREEZE)


## Called by the player when they arrive at their grapple anchor.
static func on_grapple_arrived(center: Vector2) -> void:
	if not RunManager.has_relic(RelicRegistry.EMBER_HOOK):
		return
	var tree := _get_tree()
	if tree == null:
		return
	for enemy: Node in tree.get_nodes_in_group("enemy"):
		if not enemy.has_method("apply_status"):
			continue
		if (enemy as Node2D).global_position.distance_to(center) <= EMBER_HOOK_BURN_RADIUS:
			enemy.apply_status(StatusController.Element.BURN)


static func try_kinetic_ram(player: CharacterBody2D) -> void:
	if not RunManager.has_relic(RelicRegistry.KINETIC_RAM):
		return
	var min_speed: float = _kinetic_ram_min_speed()
	if absf(player.velocity.x) < min_speed:
		return
	for i in player.get_slide_collision_count():
		var collision: KinematicCollision2D = player.get_slide_collision(i)
		var collider: Object = collision.get_collider()
		if collider == null or not collider is Node2D:
			continue
		var body: Node2D = collider as Node2D
		if not body.is_in_group("enemy") or not body.has_method("take_damage"):
			continue
		var last_hit: float = float(body.get_meta("kinetic_ram_cooldown", 0.0))
		if Time.get_ticks_msec() / 1000.0 - last_hit < KINETIC_RAM_COOLDOWN:
			continue
		body.set_meta("kinetic_ram_cooldown", Time.get_ticks_msec() / 1000.0)
		var hit_dir: Vector2 = player.velocity.normalized()
		if hit_dir.is_zero_approx():
			hit_dir = Vector2.RIGHT if player.velocity.x >= 0.0 else Vector2.LEFT
		var speed_bonus: float = clampf(absf(player.velocity.x) / 260.0, 1.0, 1.35)
		var damage: int = maxi(1, int(float(KINETIC_RAM_DAMAGE) * speed_bonus))
		CombatDamage.apply_to(body, damage, get_brittle_damage_multiplier(body), false, hit_dir)
		if body is RigidBody2D:
			(body as RigidBody2D).apply_central_impulse(
				hit_dir * KINETIC_RAM_IMPULSE * speed_bonus,
			)
		HitSpark.spawn(body.global_position)
		break


static func on_overcharge_triggered(world_pos: Vector2) -> void:
	HitSpark.spawn(world_pos)
	HitFeedback.on_overcharge_fired(world_pos)


static func spawn_chain_bolt(from_pos: Vector2, hit_body: Node2D) -> void:
	var next_target := _find_chain_target(from_pos, hit_body)
	if next_target == null:
		return
	var room := _get_combat_room()
	if room == null:
		return
	var bolt: SpellProjectile = MINI_BOLT_SCENE.instantiate()
	room.add_child(bolt)
	bolt.global_position = from_pos
	bolt.damage = 6
	bolt.hit_impulse *= 0.65
	bolt.launch_impulse *= 0.7
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.STORM_BOLTS):
		bolt.pierce_remaining = 1
	else:
		bolt.pierce_remaining = 0
	bolt.spell_id = SpellRegistry.BOLT
	bolt.is_chain_strike = true
	var direction: Vector2 = (next_target.global_position - from_pos).normalized()
	bolt.launch(direction)


static func _find_chain_target(from_pos: Vector2, exclude: Node2D) -> Node2D:
	var best: Node2D = null
	var best_dist := CHAIN_RANGE
	var room := _get_combat_room()
	if room == null:
		return null
	var enemies: Node2D = room.get_node("Enemies")
	for child in enemies.get_children():
		if child == exclude or not child is Node2D:
			continue
		if not child.has_method("take_damage"):
			continue
		var node := child as Node2D
		var dist: float = from_pos.distance_to(node.global_position)
		if dist < best_dist:
			best_dist = dist
			best = node
	return best


static func detonate_at(center: Vector2, radius: float, damage: int, impulse: float) -> void:
	var space := _get_world_space()
	if space == null:
		return
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, center)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	for result in space.intersect_shape(query, 32):
		var collider: Object = result.collider
		if collider is Node and (collider as Node).is_in_group("player"):
			continue
		var hit_dir := Vector2.UP
		if collider is Node2D:
			hit_dir = CombatDamage.hit_direction_from_source(center, collider as Node2D)
		if collider is RigidBody2D:
			var body: RigidBody2D = collider as RigidBody2D
			body.apply_impulse(hit_dir * impulse, center - body.global_position)
		if collider.has_method("take_damage"):
			var brittle_mult: float = 1.0
			if collider is Node2D:
				brittle_mult = get_brittle_damage_multiplier(collider as Node2D)
			CombatDamage.apply_to(collider as Node, damage, brittle_mult, false, hit_dir)


static func _apply_radial_impulse(center: Vector2, direction: Vector2, strength: float, radius: float) -> void:
	var space := _get_world_space()
	if space == null:
		return
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, center + direction * 20.0)
	query.collide_with_bodies = true
	for result in space.intersect_shape(query, 16):
		var collider: Object = result.collider
		if collider is RigidBody2D:
			(collider as RigidBody2D).apply_impulse(direction * strength, center - (collider as Node2D).global_position)


static func _attach_thorn_shell(player: CharacterBody2D) -> void:
	var area := Area2D.new()
	area.name = "ThornShell"
	area.collision_layer = 0
	area.collision_mask = 4
	area.monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	area.add_child(shape)
	player.add_child(area)
	area.body_entered.connect(_on_thorn_body_entered.bind(player))


static func _on_thorn_body_entered(body: Node2D, player: CharacterBody2D) -> void:
	if body == player or body.is_in_group("player"):
		return
	if not body.has_method("take_damage"):
		return
	var hit_dir := CombatDamage.hit_direction_from_source(player.global_position, body)
	CombatDamage.apply_to(body, _thorn_damage(), get_brittle_damage_multiplier(body), false, hit_dir)
	if body is RigidBody2D:
		(body as RigidBody2D).apply_impulse(
			hit_dir * THORN_IMPULSE,
			player.global_position - body.global_position,
		)


static func _teardown_player_relics(player: CharacterBody2D) -> void:
	var thorns := player.get_node_or_null("ThornShell")
	if thorns:
		thorns.queue_free()


static func _is_crate(body: Node) -> bool:
	return body.is_in_group("crate")


static func _get_player() -> CharacterBody2D:
	var tree := _get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player") as CharacterBody2D


static func _get_combat_room() -> Node2D:
	var tree := _get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("combat_room") as Node2D


static func _get_tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func _get_world_space() -> PhysicsDirectSpaceState2D:
	var room := _get_combat_room()
	if room == null:
		return null
	return room.get_world_2d().direct_space_state


static func _chain_lightning_chance() -> float:
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.OVERCHARGED_ARC):
		return 0.55
	return CHAIN_CHANCE


static func _thorn_damage() -> int:
	var amount := THORN_DAMAGE
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.RAZOR_THORNS):
		amount = int(float(amount) * 1.75)
	return amount


static func _crate_explosion_radius() -> float:
	var radius := CRATE_EXPLOSION_RADIUS
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.VOLATILE_CASCADE):
		radius *= 1.2
	return radius


static func _crate_explosion_damage() -> int:
	var amount := CRATE_EXPLOSION_DAMAGE
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.VOLATILE_CASCADE):
		amount += 4
	return amount


static func _crate_explosion_impulse() -> float:
	var impulse := CRATE_EXPLOSION_IMPULSE
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.VOLATILE_CASCADE):
		impulse *= 1.15
	return impulse


static func _apply_shrapnel_ring(center: Vector2, impulse_strength: float, bonus_damage: int = 0) -> void:
	ShrapnelBurstVfx.spawn(center)
	var space := _get_world_space()
	if space == null:
		return
	var ring_radius := _shrapnel_ring_radius()
	var ring_damage := _shrapnel_ring_damage(bonus_damage)
	var shape := CircleShape2D.new()
	shape.radius = ring_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, center)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	for result in space.intersect_shape(query, 32):
		var collider: Object = result.collider
		if collider is Node and (collider as Node).is_in_group("player"):
			continue
		var hit_dir := Vector2.UP
		if collider is Node2D:
			hit_dir = CombatDamage.hit_direction_from_source(center, collider as Node2D)
		if collider is RigidBody2D:
			(collider as RigidBody2D).apply_central_impulse(hit_dir * impulse_strength)
		if ring_damage > 0 and collider.has_method("take_damage"):
			if collider.is_in_group("enemy"):
				var brittle_mult: float = 1.0
				if collider is Node2D:
					brittle_mult = get_brittle_damage_multiplier(collider as Node2D)
				CombatDamage.apply_to(collider as Node, ring_damage, brittle_mult, false, hit_dir)
			elif collider.is_in_group("crate"):
				(collider as Node).take_damage(ring_damage)


static func _life_drain_heal_amount() -> int:
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.BLOOD_PACT):
		return 8
	return 5


static func _shrapnel_ring_radius() -> float:
	var radius := SHRAPNEL_RING_RADIUS
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.BRITTLE_SHRAPNEL):
		radius *= 1.2
	return radius


static func _shrapnel_ring_damage(bonus_damage: int) -> int:
	var amount := SHRAPNEL_RING_DAMAGE + bonus_damage
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.BRITTLE_SHRAPNEL):
		amount += 4
	return amount


static func _heal_from_implosion(center: Vector2, radius: float) -> void:
	if not RelicSynergyRegistry.is_active(RelicSynergyRegistry.LEECHING_IMPLOSION):
		return
	var hits := _count_enemies_in_radius(center, radius)
	if hits <= 0:
		return
	RunManager.request_player_heal(hits * 3)


static func _count_enemies_in_radius(center: Vector2, radius: float) -> int:
	var space := _get_world_space()
	if space == null:
		return 0
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, center)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var count := 0
	for result in space.intersect_shape(query, 32):
		var collider: Object = result.collider
		if collider is Node and (collider as Node).is_in_group("enemy"):
			if (collider as Node).has_method("take_damage"):
				count += 1
	return count


static func _spawn_hookwell(anchor: Vector2) -> void:
	var room := _get_combat_room()
	if room == null:
		room = _get_tree().get_first_node_in_group("hub") as Node2D
	if room == null:
		return
	var well: SpellGravityWell = GRAVITY_WELL_SCENE.instantiate() as SpellGravityWell
	if well == null:
		return
	room.add_child(well)
	well.global_position = anchor
	well.duration = HOOKWELL_DURATION
	well.pull_strength = HOOKWELL_PULL
	well.damage_per_second = HOOKWELL_DPS
	well.is_hookwell_relic = true


static func _on_hookwell_expired(well: SpellGravityWell) -> void:
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.ANCHORED_COLLAPSE):
		detonate_at(
			well.global_position,
			WELL_IMPLosion_RADIUS,
			WELL_IMPLOSION_DAMAGE,
			WELL_IMPLOSION_IMPULSE,
		)
		_heal_from_implosion(well.global_position, WELL_IMPLosion_RADIUS)
	else:
		detonate_at(
			well.global_position,
			HOOKWELL_POP_RADIUS,
			HOOKWELL_POP_DAMAGE,
			HOOKWELL_POP_IMPULSE,
		)


static func _kinetic_ram_min_speed() -> float:
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.RAMMING_MOMENTUM):
		return 120.0
	return KINETIC_RAM_MIN_SPEED
