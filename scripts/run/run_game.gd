extends Node

enum RunPhase { HUB, COMBAT, CLEARING, PICKING, END }

const HUB_SCENE: PackedScene = preload("res://scenes/hub/hub.tscn")
const COMBAT_ROOM_SCENE: PackedScene = preload("res://scenes/rooms/combat_room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const ROOM_CLEAR_REWARD_DELAY: float = 1.0

@onready var world_root: Node2D = $WorldRoot
@onready var run_hud: CanvasLayer = $UI/RunHUD
@onready var hub_overlay: CanvasLayer = $UI/HubOverlay
@onready var upgrade_picker: Control = $UI/UpgradePicker
@onready var end_screen: Control = $UI/EndScreen
@onready var loadout_menu: Control = $UI/LoadoutMenu

var _phase: RunPhase = RunPhase.HUB
var _hub: Node2D
var _combat_room: Node2D
var _player: CharacterBody2D


func _ready() -> void:
	RunManager.run_started.connect(_on_run_started)
	RunManager.run_ended.connect(_on_run_ended)
	RunManager.stats_changed.connect(_on_stats_changed)
	RunManager.player_heal_requested.connect(_on_player_heal_requested)
	RunLoadoutSettings.settings_changed.connect(_on_hub_loadout_changed)
	upgrade_picker.reward_chosen.connect(_on_reward_chosen)
	upgrade_picker.reward_skipped.connect(_on_reward_skipped)
	loadout_menu.menu_closed.connect(_on_settings_menu_closed)
	end_screen.hub_return_requested.connect(_return_to_hub)
	_enter_hub()


func _exit_tree() -> void:
	if RunManager.run_started.is_connected(_on_run_started):
		RunManager.run_started.disconnect(_on_run_started)
	if RunManager.run_ended.is_connected(_on_run_ended):
		RunManager.run_ended.disconnect(_on_run_ended)
	if RunManager.stats_changed.is_connected(_on_stats_changed):
		RunManager.stats_changed.disconnect(_on_stats_changed)
	if RunManager.player_heal_requested.is_connected(_on_player_heal_requested):
		RunManager.player_heal_requested.disconnect(_on_player_heal_requested)
	if RunLoadoutSettings.settings_changed.is_connected(_on_hub_loadout_changed):
		RunLoadoutSettings.settings_changed.disconnect(_on_hub_loadout_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("open_settings"):
		return
	if _phase == RunPhase.HUB:
		_toggle_settings_menu()
		get_viewport().set_input_as_handled()


func _toggle_settings_menu() -> void:
	if loadout_menu.visible:
		loadout_menu.hide()
		get_tree().paused = false
	else:
		loadout_menu.show_menu()
		get_tree().paused = true


func _on_settings_menu_closed() -> void:
	if _phase == RunPhase.HUB:
		get_tree().paused = false
		_on_hub_loadout_changed()


func _on_hub_loadout_changed() -> void:
	if _phase != RunPhase.HUB or _player == null:
		return
	RunManager.prepare_hub_loadout()
	if _player.has_method("apply_run_stats"):
		_player.apply_run_stats(true)
	hub_overlay.refresh()


func _start_run() -> void:
	if _phase != RunPhase.HUB:
		return
	if not RoomLayoutRegistry.has_layouts():
		# No combat rooms registered — keep the player in the hub and remind them why.
		push_warning("RunGame: cannot start a run, no room layouts registered.")
		hub_overlay.refresh()
		return
	loadout_menu.hide()
	get_tree().paused = false
	end_screen.hide()
	upgrade_picker.hide()
	if _hub:
		_hub.visible = false
	if _player and _hub and _player.get_parent() == _hub:
		_hub.remove_child(_player)
	RunManager.start_run()
	_enter_combat()


func _return_to_hub() -> void:
	_cleanup_combat()
	end_screen.hide()
	upgrade_picker.hide()
	loadout_menu.hide()
	get_tree().paused = false
	_enter_hub()


func _cleanup_combat() -> void:
	if _combat_room:
		if _combat_room.room_cleared.is_connected(_on_combat_room_cleared):
			_combat_room.room_cleared.disconnect(_on_combat_room_cleared)
		_combat_room.queue_free()
		_combat_room = null


func _enter_hub() -> void:
	_phase = RunPhase.HUB
	RunManager.prepare_hub_loadout()
	if _hub == null:
		_hub = HUB_SCENE.instantiate() as Node2D
		world_root.add_child(_hub)
		_hub.run_gate_entered.connect(_start_run)
	else:
		_hub.visible = true
	if _player == null:
		_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	if _player.get_parent() != _hub:
		if _player.get_parent():
			_player.get_parent().remove_child(_player)
		_hub.add_child(_player)
	_bind_player_signals()
	_hub.setup_player(_player)
	run_hud.hide()
	hub_overlay.show()
	hub_overlay.refresh()
	upgrade_picker.hide()
	end_screen.hide()


func _enter_combat() -> void:
	_phase = RunPhase.COMBAT
	get_tree().paused = false
	if _combat_room == null:
		_combat_room = COMBAT_ROOM_SCENE.instantiate() as Node2D
		world_root.add_child(_combat_room)
		_combat_room.room_cleared.connect(_on_combat_room_cleared)
	if _player == null:
		_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	if _player.get_parent() != _combat_room:
		if _player.get_parent():
			_player.get_parent().remove_child(_player)
		_combat_room.add_child(_player)
	_bind_player_signals()
	_combat_room.setup_room(_player)
	run_hud.show()
	run_hud.refresh()
	hub_overlay.hide()
	upgrade_picker.hide()


func _on_combat_room_cleared() -> void:
	if _phase != RunPhase.COMBAT:
		return
	_phase = RunPhase.CLEARING
	GameAudio.play_room_clear()
	_heal_player_between_rooms()
	RunManager.notify_room_cleared()
	if not RunManager.is_run_active:
		return
	get_tree().create_timer(ROOM_CLEAR_REWARD_DELAY).timeout.connect(_show_upgrade_picker)


func _bind_player_signals() -> void:
	if _player == null:
		return
	var health: Health = _player.health
	for connection: Dictionary in health.died.get_connections():
		health.died.disconnect(connection["callable"])
	for connection: Dictionary in health.health_changed.get_connections():
		health.health_changed.disconnect(connection["callable"])
	health.died.connect(_on_player_died)
	health.health_changed.connect(run_hud.on_player_health_changed)


func _heal_player_between_rooms() -> void:
	if _player == null:
		return
	var health: Health = _player.get_node("Health") as Health
	var heal_amount: int = int(health.max_health * RunManager.get_between_room_heal_ratio())
	health.heal(heal_amount)


func _show_upgrade_picker() -> void:
	if _phase != RunPhase.CLEARING:
		return
	_phase = RunPhase.PICKING
	get_tree().paused = true
	upgrade_picker.present(RewardPool.roll_choices())
	run_hud.refresh()


func _on_reward_skipped() -> void:
	if _player:
		var health: Health = _player.get_node("Health") as Health
		var cost: int = RunManager.get_reward_skip_hp_cost(health.max_health)
		health.take_damage(cost)
	run_hud.refresh()
	_enter_combat()


func _on_reward_chosen(reward: RoomReward) -> void:
	RunManager.apply_reward(reward)
	if _player:
		_apply_player_run_stats()
		if reward.kind == RoomReward.Kind.UPGRADE and reward.upgrade.type == RunUpgrade.Type.MAX_HEALTH:
			(_player.get_node("Health") as Health).heal(int(reward.upgrade.value))
		if reward.kind == RoomReward.Kind.RELIC:
			RelicEffects.setup_player(_player)
	run_hud.refresh()
	_enter_combat()


func _apply_player_run_stats() -> void:
	if _player and _player.has_method("apply_run_stats"):
		_player.apply_run_stats()


func _on_player_heal_requested(amount: int) -> void:
	if _player and is_instance_valid(_player):
		(_player.get_node("Health") as Health).heal(amount)


func _on_player_died() -> void:
	if _phase == RunPhase.HUB:
		if _player:
			_player.apply_run_stats(true)
		return
	RunManager.notify_player_died()


func _on_run_started() -> void:
	run_hud.refresh()


func _on_run_ended(victory: bool) -> void:
	_phase = RunPhase.END
	get_tree().paused = true
	run_hud.hide()
	hub_overlay.hide()
	upgrade_picker.hide()
	end_screen.show_result(victory, RunManager.rooms_cleared)


func _on_stats_changed() -> void:
	run_hud.refresh()
