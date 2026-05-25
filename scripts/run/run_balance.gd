class_name RunBalance
extends RefCounted
## Tuned pacing constants (rooms 6–8, upgrades, crits). Adjust here for balance passes.

const MAX_ENEMIES_PER_ROOM := 6
const BASE_ENEMY_HP := 48.0
const ENEMY_HP_PER_ROOM := 15.0
const ENEMY_HP_LATE_BONUS_PER_ROOM := 5.0
const ENEMY_HP_LATE_START_ROOM_INDEX := 3

const BOSS_BASE_HP := 480.0
const BOSS_HP_PER_ROOM_INDEX := 115.0

const BASE_CRIT_CHANCE := 0.10
const MAX_CRIT_CHANCE := 0.55
const BASE_CRIT_DAMAGE_MULT := 2.1

const BETWEEN_ROOM_HEAL_EARLY := 0.25
const BETWEEN_ROOM_HEAL_MID := 0.28
const BETWEEN_ROOM_HEAL_LATE := 0.30
const MID_HEAL_FROM_ROOM_INDEX := 3
const LATE_HEAL_FROM_ROOM_INDEX := 5

const UPGRADE_CRIT_CHANCE_CAP := 0.38
const UPGRADE_CRIT_DAMAGE_CAP := 2.75
const UPGRADE_SPELL_DAMAGE_CAP := 1.65
const UPGRADE_SPELL_FORCE_CAP := 1.75

const REWARD_SKIP_HP_COST_RATIO := 0.12

## Below this Y (or past horizontal bounds) counts as leaving the arena.
const ARENA_FALL_OUT_Y := 278.0
const ARENA_FALL_X_MIN := -405.0
const ARENA_FALL_X_MAX := 405.0
const ARENA_FALL_DAMAGE := 32
const ARENA_FALL_MIN_HP := 1
const ARENA_FALL_RESPAWN_COOLDOWN := 1.25

## Player capsule needs this much vertical gap between surfaces (see player_squeeze_prevention.gd).
## Status / elemental system
const STATUS_MAX_STACKS: int = 4
const STATUS_TICK_RATE: float = 0.5
const BURN_TICK_DAMAGE: int = 4
const BURN_DURATION: float = 4.0
const SHOCK_DURATION: float = 3.0
const FREEZE_DURATION: float = 3.0
const WET_DURATION: float = 5.0
## Force multiplier when frozen — 1 stack → 70 %, 4 stacks → 40 %.
const FREEZE_SLOW_FACTOR_LIGHT: float = 0.70
const FREEZE_SLOW_FACTOR_HEAVY: float = 0.40
const WET_FREEZE_STUN_DURATION: float = 1.0
const WET_SHOCK_BONUS_DAMAGE: int = 12
const THERMAL_SHOCK_DAMAGE: int = 20
const SHOCK_ARC_RANGE: float = 200.0

const SQUEEZE_CLEARANCE_BUFFER := 6.0
const SQUEEZE_NUDGE := 12.0
const SQUEEZE_MAX_CORRECTIONS := 4
const SQUEEZE_POP_VELOCITY := -120.0


static func get_enemy_count(room_index: int) -> int:
	# Slower ramp than 2 + room_index — avoids 7–8 enemy swarms before the boss.
	@warning_ignore("integer_division")
	return clampi(2 + room_index / 2, 2, MAX_ENEMIES_PER_ROOM)


static func get_enemy_health(room_index: int) -> int:
	var late_rooms := maxi(0, room_index - ENEMY_HP_LATE_START_ROOM_INDEX)
	return int(
		BASE_ENEMY_HP
		+ float(room_index) * ENEMY_HP_PER_ROOM
		+ float(late_rooms) * ENEMY_HP_LATE_BONUS_PER_ROOM
	)


static func get_boss_max_health(room_index: int) -> int:
	return int(BOSS_BASE_HP + float(room_index) * BOSS_HP_PER_ROOM_INDEX)


static func get_between_room_heal_ratio(room_index: int) -> float:
	if room_index >= LATE_HEAL_FROM_ROOM_INDEX:
		return BETWEEN_ROOM_HEAL_LATE
	if room_index >= MID_HEAL_FROM_ROOM_INDEX:
		return BETWEEN_ROOM_HEAL_MID
	return BETWEEN_ROOM_HEAL_EARLY
