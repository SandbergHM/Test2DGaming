class_name RoomReward
extends Resource

enum Kind { UPGRADE, RELIC }

@export var kind: Kind = Kind.UPGRADE
@export var title: String = ""
@export var description: String = ""
@export var upgrade: RunUpgrade
@export var relic_id: String = ""
@export var relic_rarity: RelicDefinition.Rarity = RelicDefinition.Rarity.NORMAL
@export var tag: String = ""


static func from_upgrade(upgrade: RunUpgrade) -> RoomReward:
	var reward := RoomReward.new()
	reward.kind = Kind.UPGRADE
	reward.upgrade = upgrade
	reward.title = upgrade.title
	reward.description = upgrade.description
	reward.tag = "Upgrade"
	return reward


static func from_relic(relic_id: String) -> RoomReward:
	var def := RelicRegistry.get_definition(relic_id)
	var reward := RoomReward.new()
	reward.kind = Kind.RELIC
	reward.relic_id = relic_id
	reward.relic_rarity = def.rarity
	reward.title = def.display_name
	reward.description = def.description
	var synergy_preview := RelicSynergyRegistry.get_acquire_preview(relic_id)
	if not synergy_preview.is_empty():
		reward.description += "\n\n" + synergy_preview
	reward.tag = _relic_tag(def.rarity)
	return reward


static func _relic_tag(rarity: RelicDefinition.Rarity) -> String:
	if rarity == RelicDefinition.Rarity.NORMAL:
		return "Relic"
	return "%s Relic" % RelicDefinition.rarity_display_name(rarity)
