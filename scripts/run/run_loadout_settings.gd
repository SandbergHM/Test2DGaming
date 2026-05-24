extends Node
## Persists which spells/relics can appear in rewards and which you begin a run with.

signal settings_changed

const SAVE_PATH := "user://loadout_settings.cfg"

var _spell_reward_enabled: Dictionary = {}
var _spell_start_enabled: Dictionary = {}
var _relic_reward_enabled: Dictionary = {}
var _relic_start_enabled: Dictionary = {}


func _ready() -> void:
	_ensure_registries_loaded()
	if not _load_from_disk():
		reset_to_defaults()
	else:
		_clamp_to_valid_defaults()


func reset_to_defaults() -> void:
	_spell_reward_enabled.clear()
	_spell_start_enabled.clear()
	_relic_reward_enabled.clear()
	_relic_start_enabled.clear()
	for spell_id in SpellRegistry.get_all_ids():
		var unlocked := MetaProgression.is_spell_unlocked(spell_id)
		_spell_reward_enabled[spell_id] = unlocked
		_spell_start_enabled[spell_id] = unlocked and spell_id == SpellRegistry.BOLT
	for relic_id in RelicRegistry.get_all_ids():
		var relic_unlocked := MetaProgression.is_relic_unlocked(relic_id)
		_relic_reward_enabled[relic_id] = relic_unlocked
		_relic_start_enabled[relic_id] = false
	_save_to_disk()
	settings_changed.emit()


func is_spell_in_rewards(spell_id: String) -> bool:
	return bool(_spell_reward_enabled.get(spell_id, true))


func is_spell_starting(spell_id: String) -> bool:
	return bool(_spell_start_enabled.get(spell_id, false))


func is_relic_in_rewards(relic_id: String) -> bool:
	return bool(_relic_reward_enabled.get(relic_id, true))


func is_relic_starting(relic_id: String) -> bool:
	return bool(_relic_start_enabled.get(relic_id, false))


func set_spell_in_rewards(spell_id: String, enabled: bool) -> void:
	if enabled and not MetaProgression.is_spell_unlocked(spell_id):
		return
	_spell_reward_enabled[spell_id] = enabled
	if not enabled:
		_spell_start_enabled[spell_id] = false
	_commit()


func set_spell_starting(spell_id: String, enabled: bool) -> void:
	if enabled and not MetaProgression.is_spell_unlocked(spell_id):
		return
	_spell_start_enabled[spell_id] = enabled
	if enabled:
		_spell_reward_enabled[spell_id] = true
	_commit()


func set_relic_in_rewards(relic_id: String, enabled: bool) -> void:
	if enabled and not MetaProgression.is_relic_unlocked(relic_id):
		return
	_relic_reward_enabled[relic_id] = enabled
	if not enabled:
		_relic_start_enabled[relic_id] = false
	_commit()


func set_relic_starting(relic_id: String, enabled: bool) -> void:
	if enabled and not MetaProgression.is_relic_unlocked(relic_id):
		return
	_relic_start_enabled[relic_id] = enabled
	if enabled:
		_relic_reward_enabled[relic_id] = true
	_commit()


func get_starting_spell_ids() -> Array[String]:
	var ids: Array[String] = []
	for spell_id in SpellRegistry.get_all_ids():
		if is_spell_starting(spell_id):
			ids.append(spell_id)
	if ids.is_empty():
		ids.append(SpellRegistry.BOLT)
	return ids


func get_starting_relic_ids() -> Array[String]:
	var ids: Array[String] = []
	for relic_id in RelicRegistry.get_all_ids():
		if is_relic_starting(relic_id):
			ids.append(relic_id)
	return ids


func _commit() -> void:
	_clamp_to_valid_defaults()
	_save_to_disk()
	settings_changed.emit()


func _clamp_to_valid_defaults() -> void:
	for spell_id in SpellRegistry.get_all_ids():
		if not MetaProgression.is_spell_unlocked(spell_id):
			_spell_reward_enabled[spell_id] = false
			_spell_start_enabled[spell_id] = false
		elif not _spell_reward_enabled.has(spell_id):
			_spell_reward_enabled[spell_id] = true
			_spell_start_enabled[spell_id] = spell_id == SpellRegistry.BOLT
	for relic_id in RelicRegistry.get_all_ids():
		if not MetaProgression.is_relic_unlocked(relic_id):
			_relic_reward_enabled[relic_id] = false
			_relic_start_enabled[relic_id] = false
		elif not _relic_reward_enabled.has(relic_id):
			_relic_reward_enabled[relic_id] = true
			_relic_start_enabled[relic_id] = false
	if get_starting_spell_ids().is_empty():
		_spell_start_enabled[SpellRegistry.BOLT] = true
		_spell_reward_enabled[SpellRegistry.BOLT] = true


func _ensure_registries_loaded() -> void:
	SpellRegistry.get_all_ids()
	RelicRegistry.get_all_ids()


func _load_from_disk() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	for spell_id in SpellRegistry.get_all_ids():
		_spell_reward_enabled[spell_id] = bool(
			config.get_value("spells", "%s_reward" % spell_id, true)
		)
		_spell_start_enabled[spell_id] = bool(
			config.get_value("spells", "%s_start" % spell_id, spell_id == SpellRegistry.BOLT)
		)
	for relic_id in RelicRegistry.get_all_ids():
		_relic_reward_enabled[relic_id] = bool(
			config.get_value("relics", "%s_reward" % relic_id, true)
		)
		_relic_start_enabled[relic_id] = bool(
			config.get_value("relics", "%s_start" % relic_id, false)
		)
	return true


func _save_to_disk() -> void:
	var config := ConfigFile.new()
	for spell_id in SpellRegistry.get_all_ids():
		config.set_value("spells", "%s_reward" % spell_id, is_spell_in_rewards(spell_id))
		config.set_value("spells", "%s_start" % spell_id, is_spell_starting(spell_id))
	for relic_id in RelicRegistry.get_all_ids():
		config.set_value("relics", "%s_reward" % relic_id, is_relic_in_rewards(relic_id))
		config.set_value("relics", "%s_start" % relic_id, is_relic_starting(relic_id))
	config.save(SAVE_PATH)
