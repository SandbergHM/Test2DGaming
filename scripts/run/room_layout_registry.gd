class_name RoomLayoutRegistry
extends RefCounted
## Registry of combat-room layouts.
##
## Add new layouts by dropping a `PackedScene` into `LAYOUTS`. Each layout must expose:
##   - `PlayerSpawn` (Marker2D)
##   - `EnemySpawnPoints` (Node2D with Marker2D children)
##   - `PropSpawnPoints` (optional Node2D with Marker2D children)
##
## While `LAYOUTS` is empty, `RunGame._start_run()` blocks entry through the run gate
## and surfaces a message in the hub overlay instead of opening a broken combat room.

const LAYOUTS: Array[PackedScene] = [
	preload("res://scenes/rooms/layouts/room_bowl.tscn"),
	preload("res://scenes/rooms/layouts/room_pillars_hall.tscn"),
	preload("res://scenes/rooms/layouts/room_bridge_crossing.tscn"),
	preload("res://scenes/rooms/layouts/room_sky_terrace.tscn"),
	preload("res://scenes/rooms/layouts/room_spike_yard.tscn"),
]

static var _last_index: int = -1


static func has_layouts() -> bool:
	return not LAYOUTS.is_empty()


static func pick_layout(_room_index: int = 0) -> PackedScene:
	if LAYOUTS.is_empty():
		return null
	var index: int = randi() % LAYOUTS.size()
	if LAYOUTS.size() > 1 and index == _last_index:
		index = (index + 1) % LAYOUTS.size()
	_last_index = index
	return LAYOUTS[index]
