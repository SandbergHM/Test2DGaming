extends Node
## Per-run difficulty tuning (autoload). Hard shifts elites, rewards, modifiers, and pacing.
##
## All methods are pure helpers that take their inputs as arguments — they live on the
## singleton instance (rather than `static`) so `RunDifficulty.foo(...)` calls don't
## trigger STATIC_CALLED_ON_INSTANCE warnings.

enum DifficultyTier { NORMAL, HARD }

const TIER_IDS: Array[String] = ["normal", "hard"]

const RELIC_RARITY_NORMAL: int = 0
const RELIC_RARITY_RARE: int = 1
const RELIC_RARITY_EPIC: int = 2
const RELIC_RARITY_LEGENDARY: int = 3


func tier_from_id(tier_id: String) -> DifficultyTier:
	return DifficultyTier.HARD if tier_id == "hard" else DifficultyTier.NORMAL


func tier_to_id(tier: DifficultyTier) -> String:
	return TIER_IDS[tier]


func get_display_name(tier: DifficultyTier) -> String:
	match tier:
		DifficultyTier.HARD:
			return "Hard"
		_:
			return "Normal"


func get_short_description(tier: DifficultyTier) -> String:
	match tier:
		DifficultyTier.HARD:
			return (
				"More elites, rarer high-tier relic drops, harsher room twists, "
				+ "weaker between-room heals, +30% meta shards."
			)
		_:
			return "Standard elite schedule, relic odds, and room modifiers."


func get_meta_shard_multiplier(tier: DifficultyTier) -> float:
	match tier:
		DifficultyTier.HARD:
			return 1.3
		_:
			return 1.0


func get_bonus_elite_room_chance(tier: DifficultyTier) -> float:
	match tier:
		DifficultyTier.HARD:
			return 0.38
		_:
			return 0.0


func get_double_elite_chance(tier: DifficultyTier) -> float:
	match tier:
		DifficultyTier.HARD:
			return 0.28
		_:
			return 0.0


func get_max_relic_reward_slots(tier: DifficultyTier, rooms_cleared: int) -> int:
	if rooms_cleared <= 0:
		return 1
	match tier:
		DifficultyTier.HARD:
			return 1
		_:
			return 2


func get_between_room_heal_multiplier(tier: DifficultyTier) -> float:
	match tier:
		DifficultyTier.HARD:
			return 0.72
		_:
			return 1.0


func get_room_modifier_weight_multiplier(modifier_id: String, tier: DifficultyTier) -> float:
	if tier != DifficultyTier.HARD:
		return 1.0
	match modifier_id:
		"elite_assault", "reinforced", "horde", "swift_foes":
			return 2.0
		"low_gravity", "crate_yard":
			return 0.45
		_:
			return 1.0


func get_enemy_spawn_weight_bonus(enemy_id: String, room_index: int, tier: DifficultyTier) -> int:
	if tier != DifficultyTier.HARD:
		return 0
	match enemy_id:
		"shooter", "shielder":
			return 3 + room_index
		"bruiser":
			@warning_ignore("integer_division")
			return 2 + room_index / 2
		"skitter":
			@warning_ignore("integer_division")
			return 1 + room_index / 3
		_:
			return 0


func get_relic_pick_weight(rarity: int, tier: DifficultyTier) -> int:
	var weight: int = _base_relic_pick_weight(rarity)
	if tier != DifficultyTier.HARD:
		return weight
	match rarity:
		RELIC_RARITY_LEGENDARY:
			@warning_ignore("integer_division")
			return maxi(1, weight / 3)
		RELIC_RARITY_EPIC:
			@warning_ignore("integer_division")
			return maxi(1, weight / 2)
		RELIC_RARITY_RARE:
			return maxi(2, int(float(weight) * 0.7))
		_:
			return weight + 4


func _base_relic_pick_weight(rarity: int) -> int:
	match rarity:
		RELIC_RARITY_LEGENDARY:
			return 1
		RELIC_RARITY_EPIC:
			return 2
		RELIC_RARITY_RARE:
			return 5
		_:
			return 10
