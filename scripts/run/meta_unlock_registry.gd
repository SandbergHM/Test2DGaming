class_name MetaUnlockRegistry
extends RefCounted

const SPELL_COSTS: Dictionary = {
	SpellRegistry.BOLT: 0,
	SpellRegistry.BURST: 45,
	SpellRegistry.WELL: 65,
	SpellRegistry.GRAPPLE: 85,
}

const RELIC_COST_BY_RARITY: Dictionary = {
	RelicDefinition.Rarity.NORMAL: 30,
	RelicDefinition.Rarity.RARE: 50,
	RelicDefinition.Rarity.EPIC: 75,
	RelicDefinition.Rarity.LEGENDARY: 110,
}


static func get_spell_cost(spell_id: String) -> int:
	return int(SPELL_COSTS.get(spell_id, 60))


static func get_relic_cost(relic_id: String) -> int:
	var def := RelicRegistry.get_definition(relic_id)
	if def == null:
		return 40
	return int(RELIC_COST_BY_RARITY.get(def.rarity, 40))
