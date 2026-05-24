extends CanvasLayer

@onready var _hint_label: Label = $Margin/VBox/HintLabel
@onready var _profile_label: Label = $Margin/VBox/ProfileLabel
@onready var _difficulty_label: Label = $Margin/VBox/DifficultyLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MetaProgression.progression_updated.connect(refresh)
	RunDifficultySettings.tier_changed.connect(refresh)
	refresh()


func refresh() -> void:
	if RoomLayoutRegistry.has_layouts():
		_hint_label.text = (
			"Walk right to the Run Gate to begin  |  ESC: Run Settings  |  E: Talk"
		)
	else:
		_hint_label.text = (
			"No combat rooms are registered yet.  |  ESC: Run Settings  |  E: Talk\n"
			+ "Add layouts under res://scenes/rooms/layouts/ and register them in RoomLayoutRegistry."
		)
	_profile_label.text = MetaProgression.get_profile_summary_text()
	_difficulty_label.text = (
		"Difficulty: %s" % RunDifficulty.get_display_name(RunDifficultySettings.selected_tier)
	)
