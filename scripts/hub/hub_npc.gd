extends Node2D

@export var display_name: String = "Stranger"
@export_multiline var placeholder_dialogue: String = "More to come soon."

@onready var _interact_area: Area2D = $InteractArea
@onready var _name_label: Label = $NamePlate/Label
@onready var _dialogue_panel: PanelContainer = $DialoguePanel
@onready var _dialogue_body_label: Label = $DialoguePanel/Margin/VBox/BodyLabel

var _player_nearby: bool = false


func _ready() -> void:
	_name_label.text = display_name
	_dialogue_panel.hide()
	_interact_area.body_entered.connect(_on_body_entered)
	_interact_area.body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_nearby:
		return
	if event.is_action_pressed("interact"):
		_toggle_dialogue()
		get_viewport().set_input_as_handled()


func _toggle_dialogue() -> void:
	if _dialogue_panel.visible:
		_dialogue_panel.hide()
		return
	_dialogue_body_label.text = placeholder_dialogue
	_dialogue_panel.show()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_nearby = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_nearby = false
		_dialogue_panel.hide()
