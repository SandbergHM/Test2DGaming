extends Control

## Run settings menu was closed (Resume pressed).
signal menu_closed

@onready var _dim: ColorRect = $Dim
@onready var _panel: PanelContainer = $Panel
@onready var _spell_list: VBoxContainer = %SpellList
@onready var _relic_list: VBoxContainer = %RelicList
@onready var _unlock_spell_list: VBoxContainer = %UnlockSpellList
@onready var _unlock_relic_list: VBoxContainer = %UnlockRelicList
@onready var _shards_label: Label = %ShardsLabel
@onready var _difficulty_option: OptionButton = %DifficultyOption
@onready var _difficulty_hint: Label = %DifficultyHintLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim.process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	%BackButton.pressed.connect(_on_back_pressed)
	%ResetButton.pressed.connect(_on_reset_pressed)
	RunLoadoutSettings.settings_changed.connect(_on_settings_changed)
	MetaProgression.progression_updated.connect(_on_meta_updated)
	RunDifficultySettings.tier_changed.connect(_on_difficulty_settings_changed)
	visibility_changed.connect(_on_visibility_changed)
	_setup_difficulty_selector()
	hide()


func show_menu() -> void:
	_sync_difficulty_selector()
	_refresh_header()
	_rebuild_lists()
	show()


func _setup_difficulty_selector() -> void:
	_difficulty_option.clear()
	_difficulty_option.add_item(
		RunDifficulty.get_display_name(RunDifficulty.DifficultyTier.NORMAL),
		RunDifficulty.DifficultyTier.NORMAL,
	)
	_difficulty_option.add_item(
		RunDifficulty.get_display_name(RunDifficulty.DifficultyTier.HARD),
		RunDifficulty.DifficultyTier.HARD,
	)
	_difficulty_option.item_selected.connect(_on_difficulty_selected)


func _sync_difficulty_selector() -> void:
	_difficulty_option.selected = RunDifficultySettings.selected_tier
	_refresh_difficulty_hint()


func _on_difficulty_selected(index: int) -> void:
	RunDifficultySettings.set_tier(index as RunDifficulty.DifficultyTier)


func _on_difficulty_settings_changed() -> void:
	if visible:
		_sync_difficulty_selector()


func _refresh_difficulty_hint() -> void:
	_difficulty_hint.text = RunDifficulty.get_short_description(RunDifficultySettings.selected_tier)


func _on_visibility_changed() -> void:
	if visible:
		_refresh_header()
		_rebuild_lists()


func _on_settings_changed() -> void:
	if visible:
		_rebuild_lists()


func _on_meta_updated() -> void:
	if visible:
		_refresh_header()
		_rebuild_lists()


func _refresh_header() -> void:
	_shards_label.text = MetaProgression.get_profile_summary_text()
	_refresh_difficulty_hint()


func _rebuild_lists() -> void:
	_clear_children(_spell_list)
	_clear_children(_relic_list)
	_clear_children(_unlock_spell_list)
	_clear_children(_unlock_relic_list)
	for spell_id: String in SpellRegistry.get_all_ids():
		_add_spell_row(spell_id)
		_add_unlock_spell_row(spell_id)
	for relic_id: String in RelicRegistry.get_all_ids():
		_add_relic_row(relic_id)
		_add_unlock_relic_row(relic_id)


func _add_spell_row(spell_id: String) -> void:
	var def: SpellDefinition = SpellRegistry.get_definition(spell_id)
	var unlocked: bool = MetaProgression.is_spell_unlocked(spell_id)
	var row: HBoxContainer = _make_loadout_row(
		def.display_name if def else spell_id,
		RunLoadoutSettings.is_spell_in_rewards(spell_id),
		RunLoadoutSettings.is_spell_starting(spell_id),
		unlocked,
	)
	var reward_cb: CheckBox = row.get_node("RewardCheck") as CheckBox
	var start_cb: CheckBox = row.get_node("StartCheck") as CheckBox
	if unlocked:
		reward_cb.toggled.connect(func(on: bool) -> void: RunLoadoutSettings.set_spell_in_rewards(spell_id, on))
		start_cb.toggled.connect(func(on: bool) -> void: RunLoadoutSettings.set_spell_starting(spell_id, on))
	_spell_list.add_child(row)


func _add_relic_row(relic_id: String) -> void:
	var def: RelicDefinition = RelicRegistry.get_definition(relic_id)
	var unlocked: bool = MetaProgression.is_relic_unlocked(relic_id)
	var row: HBoxContainer = _make_loadout_row(
		def.display_name if def else relic_id,
		RunLoadoutSettings.is_relic_in_rewards(relic_id),
		RunLoadoutSettings.is_relic_starting(relic_id),
		unlocked,
	)
	var reward_cb: CheckBox = row.get_node("RewardCheck") as CheckBox
	var start_cb: CheckBox = row.get_node("StartCheck") as CheckBox
	if unlocked:
		reward_cb.toggled.connect(func(on: bool) -> void: RunLoadoutSettings.set_relic_in_rewards(relic_id, on))
		start_cb.toggled.connect(func(on: bool) -> void: RunLoadoutSettings.set_relic_starting(relic_id, on))
	_relic_list.add_child(row)


func _make_loadout_row(title: String, reward_on: bool, start_on: bool, unlocked: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	var name_label := Label.new()
	name_label.text = title if unlocked else "%s (locked)" % title
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	if not unlocked:
		name_label.modulate = Color(0.55, 0.58, 0.62, 1.0)
	row.add_child(name_label)
	var reward_cb := CheckBox.new()
	reward_cb.name = "RewardCheck"
	reward_cb.text = "Rewards"
	reward_cb.button_pressed = reward_on
	reward_cb.disabled = not unlocked
	row.add_child(reward_cb)
	var start_cb := CheckBox.new()
	start_cb.name = "StartCheck"
	start_cb.text = "Start"
	start_cb.button_pressed = start_on
	start_cb.disabled = not unlocked
	row.add_child(start_cb)
	return row


func _add_unlock_spell_row(spell_id: String) -> void:
	var def: SpellDefinition = SpellRegistry.get_definition(spell_id)
	_unlock_spell_list.add_child(
		_make_unlock_row(spell_id, def.display_name if def else spell_id, true),
	)


func _add_unlock_relic_row(relic_id: String) -> void:
	var def: RelicDefinition = RelicRegistry.get_definition(relic_id)
	_unlock_relic_list.add_child(
		_make_unlock_row(relic_id, def.display_name if def else relic_id, false),
	)


func _make_unlock_row(id: String, title: String, is_spell: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	var name_label := Label.new()
	name_label.text = title
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	var action := Button.new()
	action.size_flags_horizontal = Control.SIZE_SHRINK_END
	if is_spell:
		if MetaProgression.is_spell_unlocked(id):
			action.text = "Unlocked"
			action.disabled = true
		else:
			var cost: int = MetaUnlockRegistry.get_spell_cost(id)
			action.text = "Unlock (%d)" % cost
			action.disabled = not MetaProgression.can_afford(cost)
			action.pressed.connect(func() -> void: _on_unlock_spell_pressed(id))
	else:
		if MetaProgression.is_relic_unlocked(id):
			action.text = "Unlocked"
			action.disabled = true
		else:
			var cost: int = MetaUnlockRegistry.get_relic_cost(id)
			action.text = "Unlock (%d)" % cost
			action.disabled = not MetaProgression.can_afford(cost)
			action.pressed.connect(func() -> void: _on_unlock_relic_pressed(id))
	row.add_child(action)
	return row


func _on_unlock_spell_pressed(spell_id: String) -> void:
	if MetaProgression.try_unlock_spell(spell_id):
		RunLoadoutSettings.set_spell_in_rewards(spell_id, true)


func _on_unlock_relic_pressed(relic_id: String) -> void:
	if MetaProgression.try_unlock_relic(relic_id):
		RunLoadoutSettings.set_relic_in_rewards(relic_id, true)


func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()


func _on_back_pressed() -> void:
	hide()
	menu_closed.emit()


func _on_reset_pressed() -> void:
	RunLoadoutSettings.reset_to_defaults()
