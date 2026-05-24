class_name RewardPool
extends RefCounted

const PICK_COUNT := 3


static func roll_choices() -> Array[RoomReward]:
	var choices: Array[RoomReward] = []
	var upgrades: Array[RoomReward] = []
	for upgrade in UpgradePool.build_upgrade_pool():
		upgrades.append(RoomReward.from_upgrade(upgrade))
	upgrades.shuffle()

	var available_relics: Array[String] = []
	for relic_id in RelicRegistry.get_all_ids():
		if RunManager.has_relic(relic_id):
			continue
		if not RunLoadoutSettings.is_relic_in_rewards(relic_id):
			continue
		if not RelicRegistry.is_available_in_rewards(relic_id):
			continue
		available_relics.append(relic_id)

	var max_relics := RunDifficulty.get_max_relic_reward_slots(
		RunManager.difficulty_tier,
		RunManager.rooms_cleared,
	)
	var relic_slots := mini(max_relics, available_relics.size())
	for _i in relic_slots:
		var relic_id := _weighted_pick_relic_id(available_relics)
		if relic_id.is_empty():
			break
		available_relics.erase(relic_id)
		choices.append(RoomReward.from_relic(relic_id))

	for reward in upgrades:
		if choices.size() >= PICK_COUNT:
			break
		choices.append(reward)

	while choices.size() < PICK_COUNT and not available_relics.is_empty():
		var relic_id := _weighted_pick_relic_id(available_relics)
		available_relics.erase(relic_id)
		choices.append(RoomReward.from_relic(relic_id))

	choices.shuffle()
	return choices


static func _weighted_pick_relic_id(candidates: Array[String]) -> String:
	if candidates.is_empty():
		return ""
	var total_weight := 0
	for relic_id in candidates:
		var def := RelicRegistry.get_definition(relic_id)
		total_weight += RunDifficulty.get_relic_pick_weight(int(def.rarity), RunManager.difficulty_tier)
	if total_weight <= 0:
		return candidates[0]
	var roll := randi() % total_weight
	for relic_id in candidates:
		var def := RelicRegistry.get_definition(relic_id)
		roll -= RunDifficulty.get_relic_pick_weight(int(def.rarity), RunManager.difficulty_tier)
		if roll < 0:
			return relic_id
	return candidates[candidates.size() - 1]
