class_name StatusController
extends Node

enum Element { BURN, SHOCK, FREEZE, WET }

signal status_changed

var _stacks: Array[int] = [0, 0, 0, 0]
var _durations: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _stun_timer: float = 0.0
var _burn_tick_timer: float = 0.0
var _host: PhysicsEnemy


func _ready() -> void:
	_host = get_parent() as PhysicsEnemy


func apply(element: Element, stacks: int = 1) -> void:
	var e: int = element
	_stacks[e] = mini(_stacks[e] + stacks, RunBalance.STATUS_MAX_STACKS)
	_durations[e] = _get_base_duration(element)
	status_changed.emit()
	_check_reactions(element)


func has_status(element: Element) -> bool:
	return _stacks[element] > 0


func get_stacks(element: Element) -> int:
	return _stacks[element]


func apply_stun(duration: float) -> void:
	_stun_timer = maxf(_stun_timer, duration)


func is_stunned() -> bool:
	return _stun_timer > 0.0


func get_slow_factor() -> float:
	if not has_status(Element.FREEZE):
		return 1.0
	var t: float = float(_stacks[Element.FREEZE] - 1) / float(RunBalance.STATUS_MAX_STACKS - 1)
	return lerpf(RunBalance.FREEZE_SLOW_FACTOR_LIGHT, RunBalance.FREEZE_SLOW_FACTOR_HEAVY, t)


func get_status_color() -> Color:
	if has_status(Element.FREEZE):
		return Color(0.45, 0.78, 1.0)
	if has_status(Element.BURN):
		return Color(1.0, 0.45, 0.1)
	if has_status(Element.SHOCK):
		return Color(1.0, 0.95, 0.25)
	if has_status(Element.WET):
		return Color(0.3, 0.55, 1.0)
	return Color.WHITE


func get_status_intensity() -> float:
	for e: int in range(4):
		if _stacks[e] > 0:
			return 0.42
	return 0.0


func _process(delta: float) -> void:
	if _stun_timer > 0.0:
		_stun_timer = maxf(_stun_timer - delta, 0.0)
	_tick_durations(delta)
	_tick_burn(delta)


func _tick_durations(delta: float) -> void:
	var changed := false
	for e: int in range(4):
		if _durations[e] <= 0.0:
			continue
		_durations[e] = maxf(_durations[e] - delta, 0.0)
		if _durations[e] == 0.0 and _stacks[e] > 0:
			_stacks[e] = 0
			changed = true
	if changed:
		status_changed.emit()


func _tick_burn(delta: float) -> void:
	if not has_status(Element.BURN) or _host == null:
		_burn_tick_timer = 0.0
		return
	_burn_tick_timer += delta
	if _burn_tick_timer < RunBalance.STATUS_TICK_RATE:
		return
	_burn_tick_timer -= RunBalance.STATUS_TICK_RATE
	var dmg: int = RunBalance.BURN_TICK_DAMAGE * _stacks[Element.BURN]
	_host.take_damage(dmg, DamageNumber.Style.NORMAL, false, Vector2.ZERO)


func _check_reactions(trigger: Element) -> void:
	if (trigger == Element.WET or trigger == Element.SHOCK) and has_status(Element.WET) and has_status(Element.SHOCK):
		_react_wet_shock()
	elif (trigger == Element.WET or trigger == Element.FREEZE) and has_status(Element.WET) and has_status(Element.FREEZE):
		_react_wet_freeze()
	elif (trigger == Element.BURN or trigger == Element.FREEZE) and has_status(Element.BURN) and has_status(Element.FREEZE):
		_react_thermal_shock()


func _react_wet_shock() -> void:
	var bonus: int = RunBalance.WET_SHOCK_BONUS_DAMAGE * _stacks[Element.SHOCK]
	if _host != null:
		_host.take_damage(bonus, DamageNumber.Style.CHAIN, false, Vector2.ZERO)
	_arc_shock_to_nearest_wet(_stacks[Element.SHOCK])
	_clear(Element.WET)
	_clear(Element.SHOCK)
	status_changed.emit()


func _react_wet_freeze() -> void:
	apply_stun(RunBalance.WET_FREEZE_STUN_DURATION)
	_clear(Element.WET)
	_clear(Element.FREEZE)
	status_changed.emit()


func _react_thermal_shock() -> void:
	var burst: int = RunBalance.THERMAL_SHOCK_DAMAGE * maxi(_stacks[Element.BURN], _stacks[Element.FREEZE])
	if _host != null:
		_host.take_damage(burst, DamageNumber.Style.CRIT, false, Vector2.ZERO)
	_clear(Element.BURN)
	_clear(Element.FREEZE)
	status_changed.emit()


func _arc_shock_to_nearest_wet(shock_stacks: int) -> void:
	if _host == null:
		return
	var nearest: Node = null
	var nearest_dist: float = RunBalance.SHOCK_ARC_RANGE
	for enemy: Node in get_tree().get_nodes_in_group("enemy"):
		if enemy == _host:
			continue
		var sc := enemy.get_node_or_null("StatusController") as StatusController
		if sc == null or not sc.has_status(Element.WET):
			continue
		var dist: float = _host.global_position.distance_to(enemy.global_position)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = enemy
	if nearest != null and nearest.has_method("apply_status"):
		nearest.call("apply_status", Element.SHOCK, shock_stacks)


func _clear(element: Element) -> void:
	_stacks[element] = 0
	_durations[element] = 0.0


func _get_base_duration(element: Element) -> float:
	match element:
		Element.BURN:
			return RunBalance.BURN_DURATION
		Element.SHOCK:
			return RunBalance.SHOCK_DURATION
		Element.FREEZE:
			return RunBalance.FREEZE_DURATION
		_:
			return RunBalance.WET_DURATION
