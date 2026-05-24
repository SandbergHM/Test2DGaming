extends Node
## Persistent profile: best runs, lifetime stats, shards, and permanent unlocks.

signal progression_updated

const SAVE_PATH := "user://meta_progression.cfg"

var shards: int = 0
var total_shards_earned: int = 0
var total_runs: int = 0
var total_victories: int = 0
var best_rooms_cleared: int = 0
var best_damage_dealt: int = 0
var lifetime_enemies_killed: int = 0

var last_shards_earned: int = 0
var last_new_best_rooms: bool = false
var last_new_best_damage: bool = false

var _unlocked_spells: Dictionary = {}
var _unlocked_relics: Dictionary = {}


func _ready() -> void:
	SpellRegistry.get_all_ids()
	RelicRegistry.get_all_ids()
	if not _load_from_disk():
		_reset_to_new_profile()


func is_spell_unlocked(spell_id: String) -> bool:
	if spell_id == SpellRegistry.BOLT:
		return true
	return bool(_unlocked_spells.get(spell_id, false))


func is_relic_unlocked(relic_id: String) -> bool:
	return bool(_unlocked_relics.get(relic_id, false))


func can_afford(cost: int) -> bool:
	return shards >= cost


func try_unlock_spell(spell_id: String) -> bool:
	if is_spell_unlocked(spell_id):
		return true
	var cost := MetaUnlockRegistry.get_spell_cost(spell_id)
	if not can_afford(cost):
		return false
	shards -= cost
	_unlocked_spells[spell_id] = true
	_save_to_disk()
	progression_updated.emit()
	return true


func try_unlock_relic(relic_id: String) -> bool:
	if is_relic_unlocked(relic_id):
		return true
	var cost := MetaUnlockRegistry.get_relic_cost(relic_id)
	if not can_afford(cost):
		return false
	shards -= cost
	_unlocked_relics[relic_id] = true
	_save_to_disk()
	progression_updated.emit()
	return true


func record_run_from_manager(victory: bool) -> void:
	record_run(
		victory,
		RunManager.rooms_cleared,
		RunManager.run_damage_dealt,
		RunManager.run_enemies_killed,
	)


func record_run(victory: bool, rooms_cleared: int, damage_dealt: int, enemies_killed: int) -> void:
	last_shards_earned = 0
	last_new_best_rooms = false
	last_new_best_damage = false

	total_runs += 1
	if victory:
		total_victories += 1
	lifetime_enemies_killed += enemies_killed

	var earned := _calculate_shards(rooms_cleared, damage_dealt, enemies_killed, victory)
	earned = int(round(float(earned) * RunDifficulty.get_meta_shard_multiplier(RunManager.difficulty_tier)))
	last_shards_earned = earned
	shards += earned
	total_shards_earned += earned

	if rooms_cleared > best_rooms_cleared:
		best_rooms_cleared = rooms_cleared
		last_new_best_rooms = true
	if damage_dealt > best_damage_dealt:
		best_damage_dealt = damage_dealt
		last_new_best_damage = true

	_save_to_disk()
	progression_updated.emit()


func get_profile_summary_text() -> String:
	return "Shards: %d  ·  Best run: %d / %d rooms  ·  Runs: %d" % [
		shards,
		best_rooms_cleared,
		RunManager.MAX_ROOMS,
		total_runs,
	]


func get_last_run_meta_bbcode() -> String:
	var lines: PackedStringArray = []
	lines.append("[b]Meta[/b]")
	if RunManager.difficulty_tier == RunDifficulty.DifficultyTier.HARD:
		lines.append("Hard mode shard bonus applied")
	lines.append("+%d shards earned (%d total)" % [last_shards_earned, shards])
	if last_new_best_rooms:
		lines.append("[color=#88ffaa]New best — rooms cleared![/color]")
	if last_new_best_damage:
		lines.append("[color=#88ffaa]New best — damage dealt![/color]")
	if total_victories > 0:
		lines.append("Lifetime wins: %d / %d runs" % [total_victories, total_runs])
	return "\n".join(lines)


func _calculate_shards(rooms_cleared: int, damage_dealt: int, enemies_killed: int, victory: bool) -> int:
	var earned := rooms_cleared * 15
	earned += enemies_killed * 2
	earned += damage_dealt / 400
	earned += 55 if victory else 12
	return maxi(earned, 8)


func _reset_to_new_profile() -> void:
	shards = 0
	total_shards_earned = 0
	total_runs = 0
	total_victories = 0
	best_rooms_cleared = 0
	best_damage_dealt = 0
	lifetime_enemies_killed = 0
	_unlocked_spells = {SpellRegistry.BOLT: true}
	_unlocked_relics = {}
	_save_to_disk()


func _load_from_disk() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	shards = int(config.get_value("profile", "shards", 0))
	total_shards_earned = int(config.get_value("profile", "total_shards_earned", 0))
	total_runs = int(config.get_value("profile", "total_runs", 0))
	total_victories = int(config.get_value("profile", "total_victories", 0))
	best_rooms_cleared = int(config.get_value("profile", "best_rooms_cleared", 0))
	best_damage_dealt = int(config.get_value("profile", "best_damage_dealt", 0))
	lifetime_enemies_killed = int(config.get_value("profile", "lifetime_enemies_killed", 0))
	_unlocked_spells = {SpellRegistry.BOLT: true}
	_unlocked_relics = {}
	for spell_id in SpellRegistry.get_all_ids():
		if bool(config.get_value("unlocks", "spell_%s" % spell_id, spell_id == SpellRegistry.BOLT)):
			_unlocked_spells[spell_id] = true
	for relic_id in RelicRegistry.get_all_ids():
		if bool(config.get_value("unlocks", "relic_%s" % relic_id, false)):
			_unlocked_relics[relic_id] = true
	return true


func _save_to_disk() -> void:
	var config := ConfigFile.new()
	config.set_value("profile", "shards", shards)
	config.set_value("profile", "total_shards_earned", total_shards_earned)
	config.set_value("profile", "total_runs", total_runs)
	config.set_value("profile", "total_victories", total_victories)
	config.set_value("profile", "best_rooms_cleared", best_rooms_cleared)
	config.set_value("profile", "best_damage_dealt", best_damage_dealt)
	config.set_value("profile", "lifetime_enemies_killed", lifetime_enemies_killed)
	for spell_id in SpellRegistry.get_all_ids():
		config.set_value("unlocks", "spell_%s" % spell_id, is_spell_unlocked(spell_id))
	for relic_id in RelicRegistry.get_all_ids():
		config.set_value("unlocks", "relic_%s" % relic_id, is_relic_unlocked(relic_id))
	config.save(SAVE_PATH)
