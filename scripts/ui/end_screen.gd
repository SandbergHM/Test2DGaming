extends Control

## Player chose to return to the hub from the end screen.
signal hub_return_requested

@onready var title_label: Label = $Panel/Margin/VBox/TitleLabel
@onready var detail_label: Label = $Panel/Margin/VBox/DetailLabel
@onready var summary_label: RichTextLabel = $Panel/Margin/VBox/SummaryLabel
@onready var _return_button: Button = $Panel/Margin/VBox/RestartButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_return_button.pressed.connect(_on_return_pressed)


func show_result(victory: bool, rooms_cleared: int) -> void:
	show()
	if victory:
		title_label.text = "Run complete!"
		detail_label.text = "You cleared all %d rooms." % RunManager.MAX_ROOMS
	else:
		title_label.text = "Run over"
		detail_label.text = "Rooms cleared: %d / %d" % [rooms_cleared, RunManager.MAX_ROOMS]
	var summary: String = RunManager.get_run_summary_bbcode()
	var meta: String = MetaProgression.get_last_run_meta_bbcode()
	summary_label.text = summary + "\n\n" + meta


func _on_return_pressed() -> void:
	hide()
	get_tree().paused = false
	hub_return_requested.emit()
