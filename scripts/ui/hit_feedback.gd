class_name HitFeedback
extends RefCounted
## Centralized juice: camera shake + brief time-scale "hit stop" on impactful moments.
##
## All triggers funnel through here so tuning lives in one place. Shake is combined via
## `max()` inside `ScreenShake`; hit-stop uses `min()` on `Engine.time_scale` so a stronger
## (slower) freeze always wins when multiple stops overlap.

const HIT_STOP_DEFAULT_SCALE: float = 0.08

static var _hit_stop_end_time: float = 0.0


## Apply a brief slow-mo. Overlapping calls extend the end time and never weaken an
## already-stronger freeze. `time_scale` should be in (0, 1].
static func hit_stop(duration: float, time_scale: float = HIT_STOP_DEFAULT_SCALE) -> void:
	if duration <= 0.0:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var now: float = float(Time.get_ticks_msec()) * 0.001
	var requested_end: float = now + duration
	if requested_end <= _hit_stop_end_time:
		# A stronger or equal freeze is already in flight.
		Engine.time_scale = minf(Engine.time_scale, time_scale)
		return
	_hit_stop_end_time = requested_end
	Engine.time_scale = minf(Engine.time_scale, time_scale)
	# Real-time timer (ignore time_scale) so the freeze actually ends.
	var timer := tree.create_timer(duration, true, false, true)
	timer.timeout.connect(_try_restore_time_scale.bind(requested_end))


static func on_critical_hit(amount: int) -> void:
	var camera := _get_camera()
	if camera != null:
		var strength: float = clampf(4.0 + float(amount) * 0.14, 5.0, 12.0)
		camera.shake(strength, 0.13)
	# Heavier crits punch harder. Cap at ~70 ms so combat doesn't feel sluggish.
	var freeze: float = clampf(0.02 + float(amount) * 0.0009, 0.02, 0.07)
	hit_stop(freeze)


static func on_player_damaged(amount: int) -> void:
	var camera := _get_camera()
	if camera == null:
		return
	var strength: float = clampf(3.0 + float(amount) * 0.11, 4.0, 11.0)
	camera.shake(strength, 0.14)


## Big bomb / boss slam / detonation. World position is unused for now but kept for
## later (spatial falloff with camera distance).
static func on_explosion(_world_pos: Vector2 = Vector2.ZERO, magnitude: float = 1.0) -> void:
	var camera := _get_camera()
	if camera != null:
		camera.shake(7.5 * magnitude, 0.22)
	hit_stop(0.05 * magnitude, 0.1)


## Tiny shake on every enemy kill — keeps combat satisfying without disrupting flow.
static func on_enemy_died() -> void:
	var camera := _get_camera()
	if camera == null:
		return
	camera.shake(2.5, 0.08)


## Slightly larger shake + brief freeze when the Overcharge Core relic fires.
static func on_overcharge_fired(_world_pos: Vector2 = Vector2.ZERO) -> void:
	var camera := _get_camera()
	if camera != null:
		camera.shake(5.0, 0.16)
	hit_stop(0.04, 0.1)


## Boss damage emphasizes weight — combine crit shake with an unconditional small freeze.
static func on_boss_hit(amount: int, is_critical: bool) -> void:
	var camera := _get_camera()
	if camera != null:
		var strength: float = clampf(5.5 + float(amount) * 0.16, 6.0, 14.0)
		camera.shake(strength, 0.18)
	var freeze: float = 0.05 if is_critical else 0.025
	hit_stop(freeze, 0.07 if is_critical else 0.1)


static func _try_restore_time_scale(expected_end: float) -> void:
	if absf(expected_end - _hit_stop_end_time) > 0.001:
		# A newer, longer freeze superseded us. Let its timer do the restore.
		return
	Engine.time_scale = 1.0
	_hit_stop_end_time = 0.0


static func _get_camera() -> ScreenShake:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var player := tree.get_first_node_in_group("player")
	if player == null:
		return null
	return player.get_node_or_null("Camera2D") as ScreenShake
