extends Node
## Persists run state across rooms (autoload).

signal run_started
signal room_started(room_index: int)
signal room_cleared(room_index: int)
signal upgrade_applied(upgrade: RunUpgrade)
signal relic_acquired(relic_id: String)
signal synergy_unlocked(synergy_id: String)
signal player_heal_requested(amount: int)
signal stats_changed
signal run_ended(victory: bool)

const MAX_ROOMS := 8
const BASE_CRIT_CHANCE := RunBalance.BASE_CRIT_CHANCE
const BASE_CRIT_DAMAGE_MULT := RunBalance.BASE_CRIT_DAMAGE_MULT
# String literal — SpellRegistry preloads spell scenes that reference RunManager.
const STARTING_SPELL := "bolt"

var room_index: int = 0
var rooms_cleared: int = 0
var is_run_active: bool = false

var bonus_max_health: int = 0
var move_speed_mult: float = 1.0
var cast_cooldown_mult: float = 1.0
var spell_damage_mult: float = 1.0
var spell_impulse_mult: float = 1.0
var bonus_crit_chance: float = 0.0
var bonus_crit_damage_mult: float = 0.0

var unlocked_spells: Array[String] = []
var spell_levels: Dictionary = {}
var owned_relics: Array[String] = []

var run_damage_dealt: int = 0
var run_critical_hits: int = 0
var run_enemies_killed: int = 0
var run_crates_destroyed: int = 0
var run_environmental_kills: int = 0

var _room_modifier_id: String = ""
var _room_modifier_room_index: int = -1
var _bonus_elite_room_index: int = -1
var _bonus_elite_this_room: bool = false
var _elite_spawn_room_index: int = -1
var _elite_spawn_count: int = 0
var difficulty_tier: RunDifficulty.DifficultyTier = RunDifficulty.DifficultyTier.NORMAL
## Once per run: player may reroll the reward screen OR skip it (paying HP).
var reward_picker_bonus_available: bool = true

const OVERCHARGE_INTERVAL: float = 6.0
const OVERCHARGE_CAST_WINDOW: float = 3.0
const OVERCHARGE_DAMAGE_MULT: float = 1.8
const OVERCHARGE_IMPULSE_MULT: float = 1.55

var _overcharge_timer: float = 0.0
var overcharge_ready: bool = false
var _overcharge_cast_active: bool = false
var _overcharge_cast_time_left: float = 0.0


func prepare_hub_loadout() -> void:
	if is_run_active:
		return
	_reset_run()
	stats_changed.emit()


func start_run() -> void:
	_reset_run()
	difficulty_tier = RunDifficultySettings.selected_tier
	is_run_active = true
	run_started.emit()
	stats_changed.emit()
	room_started.emit(room_index)


func _reset_run() -> void:
	room_index = 0
	rooms_cleared = 0
	bonus_max_health = 0
	move_speed_mult = 1.0
	cast_cooldown_mult = 1.0
	spell_damage_mult = 1.0
	spell_impulse_mult = 1.0
	bonus_crit_chance = 0.0
	bonus_crit_damage_mult = 0.0
	unlocked_spells = []
	spell_levels = {}
	for spell_id in RunLoadoutSettings.get_starting_spell_ids():
		unlocked_spells.append(spell_id)
		spell_levels[spell_id] = 1
	if unlocked_spells.is_empty():
		unlocked_spells = [STARTING_SPELL]
		spell_levels = {STARTING_SPELL: 1}
	owned_relics = RunLoadoutSettings.get_starting_relic_ids()
	run_damage_dealt = 0
	run_critical_hits = 0
	run_enemies_killed = 0
	run_crates_destroyed = 0
	run_environmental_kills = 0
	_room_modifier_id = ""
	_room_modifier_room_index = -1
	_bonus_elite_room_index = -1
	_bonus_elite_this_room = false
	_elite_spawn_room_index = -1
	_elite_spawn_count = 0
	difficulty_tier = RunDifficulty.DifficultyTier.NORMAL
	reward_picker_bonus_available = true
	_reset_overcharge_state()


func _reset_overcharge_state() -> void:
	_overcharge_timer = 0.0
	overcharge_ready = false
	_overcharge_cast_active = false
	_overcharge_cast_time_left = 0.0


func tick_overcharge(delta: float) -> void:
	if not is_run_active or not has_relic(RelicRegistry.OVERCHARGE_CORE):
		return
	if _overcharge_cast_active:
		_overcharge_cast_time_left = maxf(_overcharge_cast_time_left - delta, 0.0)
		if _overcharge_cast_time_left <= 0.0:
			_overcharge_cast_active = false
			stats_changed.emit()
	if overcharge_ready:
		return
	_overcharge_timer += delta
	if _overcharge_timer >= get_overcharge_interval():
		overcharge_ready = true
		_overcharge_timer = 0.0
		stats_changed.emit()


func get_overcharge_interval() -> float:
	if RelicSynergyRegistry.is_active(RelicSynergyRegistry.THERMAL_RUNAWAY):
		return 4.5
	return OVERCHARGE_INTERVAL


func try_activate_overcharge_cast() -> bool:
	if not overcharge_ready or not has_relic(RelicRegistry.OVERCHARGE_CORE):
		return false
	overcharge_ready = false
	_overcharge_timer = 0.0
	_overcharge_cast_active = true
	_overcharge_cast_time_left = OVERCHARGE_CAST_WINDOW
	stats_changed.emit()
	return true


func is_overcharge_ready() -> bool:
	return overcharge_ready and has_relic(RelicRegistry.OVERCHARGE_CORE)


func is_overcharge_cast_active() -> bool:
	return _overcharge_cast_active


func get_overcharge_damage_multiplier() -> float:
	return OVERCHARGE_DAMAGE_MULT if _overcharge_cast_active else 1.0


func get_overcharge_impulse_multiplier() -> float:
	return OVERCHARGE_IMPULSE_MULT if _overcharge_cast_active else 1.0


func try_consume_reward_picker_bonus() -> bool:
	if not reward_picker_bonus_available:
		return false
	reward_picker_bonus_available = false
	stats_changed.emit()
	return true


func get_reward_skip_hp_cost(max_health: int) -> int:
	return maxi(1, int(float(max_health) * RunBalance.REWARD_SKIP_HP_COST_RATIO))


func ensure_room_modifier_rolled() -> void:
	if _room_modifier_room_index == room_index:
		return
	_room_modifier_room_index = room_index
	if is_boss_room():
		_room_modifier_id = ""
	else:
		_room_modifier_id = RoomModifierRegistry.roll_for_room(room_index, difficulty_tier)
	_ensure_elite_spawn_resolved()
	stats_changed.emit()


func _ensure_bonus_elite_rolled() -> void:
	if _bonus_elite_room_index == room_index:
		return
	_bonus_elite_room_index = room_index
	if is_boss_room() or EnemyRegistry.is_elite_room(room_index):
		_bonus_elite_this_room = false
		return
	_bonus_elite_this_room = (
		randf() < RunDifficulty.get_bonus_elite_room_chance(difficulty_tier)
	)


func _ensure_elite_spawn_resolved() -> void:
	if _elite_spawn_room_index == room_index:
		return
	_elite_spawn_room_index = room_index
	_ensure_bonus_elite_rolled()
	if is_boss_room():
		_elite_spawn_count = 0
		return
	var scheduled_elite := EnemyRegistry.is_elite_room(room_index) or room_forces_elite()
	if not scheduled_elite and not _bonus_elite_this_room:
		_elite_spawn_count = 0
		return
	_elite_spawn_count = 1
	if scheduled_elite and randf() < RunDifficulty.get_double_elite_chance(difficulty_tier):
		_elite_spawn_count = 2


func is_boss_room() -> bool:
	return EnemyRegistry.is_boss_room(room_index)


func get_room_modifier() -> RoomModifierDefinition:
	return RoomModifierRegistry.get_definition(_room_modifier_id)


func get_room_modifier_display_name() -> String:
	var def := get_room_modifier()
	return def.display_name if def else ""


func get_room_gravity_scale() -> float:
	var def := get_room_modifier()
	return def.gravity_scale if def else 1.0


func get_room_crate_bonus() -> int:
	var def := get_room_modifier()
	return def.crate_bonus if def else 0


func get_room_enemy_count_bonus() -> int:
	var def := get_room_modifier()
	return def.enemy_count_bonus if def else 0


func get_room_enemy_health_mult() -> float:
	var def := get_room_modifier()
	return def.enemy_health_mult if def else 1.0


func get_room_enemy_force_mult() -> float:
	var def := get_room_modifier()
	return def.enemy_force_mult if def else 1.0


func room_forces_elite() -> bool:
	var def := get_room_modifier()
	return def.forces_elite if def else false


func is_elite_combat_room() -> bool:
	_ensure_elite_spawn_resolved()
	return _elite_spawn_count > 0


func get_elite_spawn_count() -> int:
	_ensure_elite_spawn_resolved()
	return _elite_spawn_count


func get_difficulty_display_name() -> String:
	return RunDifficulty.get_display_name(difficulty_tier)


func get_equipped_spells() -> Array[String]:
	return unlocked_spells.slice(0, mini(4, unlocked_spells.size()))


func has_spell(spell_id: String) -> bool:
	return spell_id in unlocked_spells


func get_spell_level(spell_id: String) -> int:
	return int(spell_levels.get(spell_id, 0))


func get_player_max_health() -> int:
	return 100 + bonus_max_health


func get_enemy_count() -> int:
	return RunBalance.get_enemy_count(room_index)


func get_enemy_health() -> int:
	return RunBalance.get_enemy_health(room_index)


func get_between_room_heal_ratio() -> float:
	return (
		RunBalance.get_between_room_heal_ratio(room_index)
		* RunDifficulty.get_between_room_heal_multiplier(difficulty_tier)
	)


func get_spell_damage_multiplier(spell_id: String) -> float:
	var level := get_spell_level(spell_id)
	return spell_damage_mult * (1.0 + 0.15 * float(level - 1))


func get_relic_outgoing_damage_multiplier() -> float:
	if has_relic(RelicRegistry.GLASS_CANNON):
		return 1.4
	return 1.0


func get_effective_spell_damage_multiplier(spell_id: String) -> float:
	return get_spell_damage_multiplier(spell_id) * get_relic_outgoing_damage_multiplier()


func get_crit_chance() -> float:
	return clampf(BASE_CRIT_CHANCE + bonus_crit_chance, 0.0, RunBalance.MAX_CRIT_CHANCE)


func get_crit_damage_multiplier() -> float:
	return BASE_CRIT_DAMAGE_MULT + bonus_crit_damage_mult


func roll_critical_strike() -> bool:
	return randf() < get_crit_chance()


func get_spell_impulse_multiplier(spell_id: String) -> float:
	var level := get_spell_level(spell_id)
	return spell_impulse_mult * (1.0 + 0.15 * float(level - 1))


func get_stats_display_text() -> String:
	var lines: PackedStringArray = []
	lines.append(
		"Damage x%.2f  |  Force x%.2f  |  Speed x%.2f"
		% [spell_damage_mult, spell_impulse_mult, move_speed_mult],
	)
	lines.append("Cast cooldown x%.2f  |  Bonus max HP +%d" % [cast_cooldown_mult, bonus_max_health])
	lines.append(
		"Crit %.0f%% chance  |  %.1fx crit damage"
		% [get_crit_chance() * 100.0, get_crit_damage_multiplier()],
	)
	if get_relic_outgoing_damage_multiplier() > 1.0:
		lines.append("Relic spell damage: +%d%%" % int((get_relic_outgoing_damage_multiplier() - 1.0) * 100.0))
	if has_relic(RelicRegistry.GLASS_CANNON):
		if RelicSynergyRegistry.is_active(RelicSynergyRegistry.BLOOD_PACT):
			lines.append("Glass Cannon: +15% damage taken (Blood Pact)")
		else:
			lines.append("Glass Cannon: you take +25% damage")
	if has_relic(RelicRegistry.OVERCHARGE_CORE):
		if is_overcharge_ready():
			lines.append("Overcharge Core: READY")
		elif is_overcharge_cast_active():
			lines.append("Overcharge Core: empowered cast active")
		else:
			var remaining: float = maxf(get_overcharge_interval() - _overcharge_timer, 0.0)
			lines.append("Overcharge Core: %.1fs until ready" % remaining)
	var synergies := RelicSynergyRegistry.get_active_synergies()
	if not synergies.is_empty():
		var names: PackedStringArray = []
		for synergy in synergies:
			names.append(synergy.display_name)
		lines.append("Synergies: " + ", ".join(names))
	return "\n".join(lines)


func has_relic(relic_id: String) -> bool:
	return relic_id in owned_relics


func record_enemy_damage(amount: int, is_critical: bool = false) -> void:
	if not is_run_active or amount <= 0:
		return
	run_damage_dealt += amount
	if is_critical:
		run_critical_hits += 1


func record_enemy_kill() -> void:
	if not is_run_active:
		return
	run_enemies_killed += 1


func record_crate_destroyed() -> void:
	if not is_run_active:
		return
	run_crates_destroyed += 1


func record_environmental_kill() -> void:
	if not is_run_active:
		return
	run_environmental_kills += 1
	run_enemies_killed += 1


func get_run_summary_bbcode() -> String:
	var lines: PackedStringArray = []
	lines.append("[b]Run[/b]")
	lines.append("Difficulty: %s" % get_difficulty_display_name())
	lines.append("")
	lines.append("[b]Combat[/b]")
	lines.append("Damage dealt: %d" % run_damage_dealt)
	lines.append("Critical hits: %d" % run_critical_hits)
	lines.append("Enemies defeated: %d" % run_enemies_killed)
	if run_environmental_kills > 0:
		lines.append("Environmental kills: %d" % run_environmental_kills)
	lines.append("Crates destroyed: %d" % run_crates_destroyed)
	lines.append("")
	lines.append("[b]Build[/b]")
	if unlocked_spells.is_empty():
		lines.append("Spells: —")
	else:
		var spell_parts: PackedStringArray = []
		for spell_id in get_equipped_spells():
			var def := SpellRegistry.get_definition(spell_id)
			var level := get_spell_level(spell_id)
			spell_parts.append("%s Lv%d" % [def.display_name, level])
		lines.append("Spells: " + ", ".join(spell_parts))
	if owned_relics.is_empty():
		lines.append("Relics: —")
	else:
		lines.append("Relics:")
		for relic_id in owned_relics:
			var def := RelicRegistry.get_definition(relic_id)
			lines.append(
				"  • " + RelicRarityStyle.format_relic_bbcode(def.display_name, def.rarity),
			)
	var synergies := RelicSynergyRegistry.get_active_synergies()
	if not synergies.is_empty():
		var synergy_names: PackedStringArray = []
		for synergy in synergies:
			synergy_names.append(synergy.display_name)
		lines.append("Synergies: " + ", ".join(synergy_names))
	return "\n".join(lines)


func request_player_heal(amount: int) -> void:
	if amount <= 0:
		return
	player_heal_requested.emit(amount)


func add_relic(relic_id: String) -> void:
	if has_relic(relic_id):
		return
	var new_synergies: Array[String] = RelicSynergyRegistry.get_completed_by_adding(relic_id)
	owned_relics.append(relic_id)
	relic_acquired.emit(relic_id)
	for synergy_id in new_synergies:
		synergy_unlocked.emit(synergy_id)
	stats_changed.emit()


func apply_reward(reward: RoomReward) -> void:
	if reward.kind == RoomReward.Kind.RELIC:
		add_relic(reward.relic_id)
	else:
		apply_upgrade(reward.upgrade)


func apply_upgrade(upgrade: RunUpgrade) -> void:
	match upgrade.type:
		RunUpgrade.Type.UNLOCK_SPELL:
			if not has_spell(upgrade.spell_id):
				unlocked_spells.append(upgrade.spell_id)
				spell_levels[upgrade.spell_id] = 1
		RunUpgrade.Type.SPELL_LEVEL:
			if has_spell(upgrade.spell_id):
				spell_levels[upgrade.spell_id] = get_spell_level(upgrade.spell_id) + 1
		RunUpgrade.Type.MAX_HEALTH:
			bonus_max_health += int(upgrade.value)
		RunUpgrade.Type.MOVE_SPEED:
			move_speed_mult += upgrade.value
		RunUpgrade.Type.CAST_SPEED:
			cast_cooldown_mult = maxf(cast_cooldown_mult - upgrade.value, 0.5)
		RunUpgrade.Type.SPELL_DAMAGE:
			spell_damage_mult += upgrade.value
		RunUpgrade.Type.SPELL_FORCE:
			spell_impulse_mult += upgrade.value
		RunUpgrade.Type.CRIT_CHANCE:
			bonus_crit_chance += upgrade.value
		RunUpgrade.Type.CRIT_DAMAGE:
			bonus_crit_damage_mult += upgrade.value
	upgrade_applied.emit(upgrade)
	stats_changed.emit()


func notify_room_cleared() -> void:
	if not is_run_active:
		return
	rooms_cleared += 1
	room_cleared.emit(room_index)
	room_index += 1
	if room_index >= MAX_ROOMS:
		end_run(true)


func end_run(victory: bool) -> void:
	if not is_run_active:
		return
	is_run_active = false
	MetaProgression.record_run_from_manager(victory)
	run_ended.emit(victory)


func notify_player_died() -> void:
	end_run(false)
