extends Node2D

## Player entered the run gate on the far right of the hub.
signal run_gate_entered

const CRATE_SCENE: PackedScene = preload("res://scenes/props/physics_crate.tscn")

@onready var _player_spawn: Marker2D = $PlayerSpawn
@onready var _props: Node2D = $Props
@onready var _crate_markers: Node2D = $CrateSpawns
@onready var _run_gate: Area2D = $RunGate


func _ready() -> void:
	add_to_group("hub")
	_spawn_crates()
	_run_gate.body_entered.connect(_on_run_gate_body_entered)


func setup_player(player: CharacterBody2D) -> void:
	player.global_position = _player_spawn.global_position
	player.velocity = Vector2.ZERO
	if player.has_method("apply_run_stats"):
		player.apply_run_stats(true)


func _spawn_crates() -> void:
	for child: Node in _crate_markers.get_children():
		if not child is Marker2D:
			continue
		var crate: RigidBody2D = CRATE_SCENE.instantiate() as RigidBody2D
		_props.add_child(crate)
		crate.global_position = (child as Marker2D).global_position


func _on_run_gate_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Deferred: the signal fires mid-physics-flush, so any listeners
		# that reparent bodies or toggle collision shapes must wait.
		run_gate_entered.emit.call_deferred()
