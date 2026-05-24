extends Node
## Persists the difficulty tier chosen in the hub (Run Settings).

signal tier_changed

const SAVE_PATH := "user://difficulty_settings.cfg"

var selected_tier: RunDifficulty.DifficultyTier = RunDifficulty.DifficultyTier.NORMAL


func _ready() -> void:
	_load_from_disk()


func set_tier(tier: RunDifficulty.DifficultyTier) -> void:
	if selected_tier == tier:
		return
	selected_tier = tier
	_save_to_disk()
	tier_changed.emit()


func set_tier_from_id(tier_id: String) -> void:
	set_tier(RunDifficulty.tier_from_id(tier_id))


func get_tier_id() -> String:
	return RunDifficulty.tier_to_id(selected_tier)


func _load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	selected_tier = RunDifficulty.tier_from_id(
		str(config.get_value("settings", "tier", "normal")),
	)


func _save_to_disk() -> void:
	var config := ConfigFile.new()
	config.set_value("settings", "tier", get_tier_id())
	config.save(SAVE_PATH)
