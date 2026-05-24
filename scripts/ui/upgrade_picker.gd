extends Control

signal reward_chosen(reward: RoomReward)
signal reward_skipped

const _STYLEBOX_KEYS: Array[String] = ["normal", "hover", "pressed", "focus", "disabled"]
const _FONT_COLOR_KEYS: Array[String] = ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]

var _choices: Array[RoomReward] = []


@onready var _reroll_button: Button = $Panel/Margin/VBox/UtilityRow/RerollButton
@onready var _skip_button: Button = $Panel/Margin/VBox/UtilityRow/SkipButton
@onready var _utility_hint_label: Label = $Panel/Margin/VBox/UtilityHintLabel


@onready var _title_label: Label = $Panel/Margin/VBox/TitleLabel
@onready var _synergy_hint_label: Label = $Panel/Margin/VBox/SynergyHintLabel
@onready var _choice_buttons: Array[Button] = [
	$Panel/Margin/VBox/Choices/Choice1,
	$Panel/Margin/VBox/Choices/Choice2,
	$Panel/Margin/VBox/Choices/Choice3,
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	for i: int in _choice_buttons.size():
		_choice_buttons[i].pressed.connect(_on_choice_pressed.bind(i))
	_reroll_button.pressed.connect(_on_reroll_pressed)
	_skip_button.pressed.connect(_on_skip_pressed)


func present(choices: Array[RoomReward]) -> void:
	_choices = choices
	show()
	_title_label.text = "Room cleared — pick a reward"
	_update_synergy_hint(choices)
	_update_utility_buttons()
	for i: int in _choice_buttons.size():
		var button: Button = _choice_buttons[i]
		if i < choices.size():
			var reward: RoomReward = choices[i]
			var prefix := "[%s] " % reward.tag
			button.text = "%s%s\n%s" % [prefix, reward.title, _format_reward_description(reward)]
			button.disabled = false
			_apply_reward_button_style(button, reward)
			button.show()
		else:
			button.hide()


func _update_synergy_hint(choices: Array[RoomReward]) -> void:
	var offered_relics: Array[String] = []
	for reward in choices:
		if reward.kind == RoomReward.Kind.RELIC:
			offered_relics.append(reward.relic_id)
	var hint: String = RelicSynergyRegistry.get_picker_header_hint(offered_relics)
	if hint.is_empty():
		_synergy_hint_label.hide()
	else:
		_synergy_hint_label.text = hint
		_synergy_hint_label.show()


func _format_reward_description(reward: RoomReward) -> String:
	var text := reward.description
	if reward.kind != RoomReward.Kind.RELIC:
		return text
	var partner_hint := RelicSynergyRegistry.get_partner_hint(reward.relic_id)
	if partner_hint.is_empty():
		return text
	if partner_hint in text:
		return text
	return "%s\n%s" % [text, partner_hint]


func _update_utility_buttons() -> void:
	var available := RunManager.reward_picker_bonus_available
	_reroll_button.disabled = not available
	_skip_button.disabled = not available
	var hp_cost := RunManager.get_reward_skip_hp_cost(RunManager.get_player_max_health())
	_skip_button.text = "Skip (−%d HP)" % hp_cost
	if available:
		_utility_hint_label.text = "Reroll or skip once per run (not both)."
		_utility_hint_label.show()
	else:
		_utility_hint_label.text = "Reroll / skip already used this run."
		_utility_hint_label.show()


func _on_reroll_pressed() -> void:
	if not RunManager.try_consume_reward_picker_bonus():
		_update_utility_buttons()
		return
	GameAudio.play_reward_pick()
	present(RewardPool.roll_choices())


func _on_skip_pressed() -> void:
	if not RunManager.try_consume_reward_picker_bonus():
		_update_utility_buttons()
		return
	GameAudio.play_hit(10)
	hide()
	get_tree().paused = false
	reward_skipped.emit()


func _on_choice_pressed(index: int) -> void:
	if index < 0 or index >= _choices.size():
		return
	GameAudio.play_reward_pick()
	hide()
	get_tree().paused = false
	reward_chosen.emit(_choices[index])


func _apply_reward_button_style(button: Button, reward: RoomReward) -> void:
	_clear_button_style(button)
	if reward.kind != RoomReward.Kind.RELIC:
		return
	if reward.relic_rarity == RelicDefinition.Rarity.NORMAL:
		return
	var palette: Dictionary = RelicRarityStyle.get_picker_palette(reward.relic_rarity)
	if palette.is_empty():
		return
	_apply_stylebox(button, "normal", palette["bg"], palette["border"], 1.0)
	_apply_stylebox(button, "hover", palette["bg_hover"], palette["border_hover"], 1.1)
	_apply_stylebox(button, "pressed", palette["bg_pressed"], palette["border"], 0.95)
	_apply_stylebox(button, "focus", palette["bg_hover"], palette["border_hover"], 1.0)
	for font_key: String in _FONT_COLOR_KEYS:
		button.add_theme_color_override(font_key, palette["font"])


func _clear_button_style(button: Button) -> void:
	for key: String in _STYLEBOX_KEYS:
		button.remove_theme_stylebox_override(key)
	for key: String in _FONT_COLOR_KEYS:
		button.remove_theme_color_override(key)


func _apply_stylebox(
	button: Button,
	state: String,
	bg: Color,
	border: Color,
	corner_boost: float,
) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(maxi(int(2.0 * corner_boost), 2))
	box.set_corner_radius_all(6)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	button.add_theme_stylebox_override(state, box)
