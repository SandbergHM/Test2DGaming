class_name UpgradePool
extends RefCounted

const PICK_COUNT := 3


static func roll_choices() -> Array[RunUpgrade]:
	var pool: Array[RunUpgrade] = build_upgrade_pool()
	pool.shuffle()
	var choices: Array[RunUpgrade] = []
	for i in mini(PICK_COUNT, pool.size()):
		choices.append(pool[i])
	return choices


static func build_upgrade_pool() -> Array[RunUpgrade]:
	var pool: Array[RunUpgrade] = []
	for spell_id in SpellRegistry.get_all_ids():
		if not RunLoadoutSettings.is_spell_in_rewards(spell_id):
			continue
		if not RunManager.has_spell(spell_id):
			pool.append(_unlock(spell_id))
		elif RunManager.get_spell_level(spell_id) < 5:
			pool.append(_spell_level(spell_id))
	if RunManager.bonus_max_health < 80:
		pool.append(_max_health(20))
	if RunManager.move_speed_mult < 1.45:
		pool.append(_move_speed(0.08))
	if RunManager.cast_cooldown_mult > 0.55:
		pool.append(_cast_speed(0.08))
	if RunManager.spell_damage_mult < RunBalance.UPGRADE_SPELL_DAMAGE_CAP:
		pool.append(_spell_damage(0.10))
	if RunManager.spell_impulse_mult < RunBalance.UPGRADE_SPELL_FORCE_CAP:
		pool.append(_spell_force(0.10))
	if RunManager.get_crit_chance() < RunBalance.UPGRADE_CRIT_CHANCE_CAP:
		pool.append(_crit_chance(0.04))
	if RunManager.get_crit_damage_multiplier() < RunBalance.UPGRADE_CRIT_DAMAGE_CAP:
		pool.append(_crit_damage(0.20))
	if pool.is_empty():
		pool.append(_max_health(15))
	return pool


static func _unlock(spell_id: String) -> RunUpgrade:
	var def := SpellRegistry.get_definition(spell_id)
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.UNLOCK_SPELL
	upgrade.spell_id = spell_id
	upgrade.title = "Unlock: %s" % def.display_name
	upgrade.description = def.description
	return upgrade


static func _spell_level(spell_id: String) -> RunUpgrade:
	var def := SpellRegistry.get_definition(spell_id)
	var level := RunManager.get_spell_level(spell_id)
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.SPELL_LEVEL
	upgrade.spell_id = spell_id
	upgrade.value = 1.0
	upgrade.title = "%s +1" % def.display_name
	upgrade.description = "Level %d → %d. +15%% damage and knockback." % [level, level + 1]
	return upgrade


static func _max_health(amount: int) -> RunUpgrade:
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.MAX_HEALTH
	upgrade.value = float(amount)
	upgrade.title = "Vitality"
	upgrade.description = "+%d max health and heal for the same amount." % amount
	return upgrade


static func _move_speed(amount: float) -> RunUpgrade:
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.MOVE_SPEED
	upgrade.value = amount
	upgrade.title = "Swift Boots"
	upgrade.description = "+%d%% movement speed." % int(amount * 100.0)
	return upgrade


static func _cast_speed(amount: float) -> RunUpgrade:
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.CAST_SPEED
	upgrade.value = amount
	upgrade.title = "Quick Cast"
	upgrade.description = "-%d%% spell cooldown." % int(amount * 100.0)
	return upgrade


static func _spell_damage(amount: float) -> RunUpgrade:
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.SPELL_DAMAGE
	upgrade.value = amount
	upgrade.title = "Arcane Focus"
	upgrade.description = "+%d%% spell damage." % int(amount * 100.0)
	return upgrade


static func _spell_force(amount: float) -> RunUpgrade:
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.SPELL_FORCE
	upgrade.value = amount
	upgrade.title = "Kinetic Mastery"
	upgrade.description = "+%d%% physics knockback force." % int(amount * 100.0)
	return upgrade


static func _crit_chance(amount: float) -> RunUpgrade:
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.CRIT_CHANCE
	upgrade.value = amount
	upgrade.title = "Keen Aim"
	upgrade.description = "+%d%% critical strike chance." % int(amount * 100.0)
	return upgrade


static func _crit_damage(amount: float) -> RunUpgrade:
	var upgrade := RunUpgrade.new()
	upgrade.type = RunUpgrade.Type.CRIT_DAMAGE
	upgrade.value = amount
	upgrade.title = "Lethal Focus"
	upgrade.description = "+%.1fx critical strike damage." % amount
	return upgrade
