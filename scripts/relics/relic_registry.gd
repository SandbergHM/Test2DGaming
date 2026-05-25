class_name RelicRegistry
extends RefCounted

const CHAIN_LIGHTNING := "chain_lightning"
const PIERCING_BOLT := "piercing_bolt"
const SHRAPNEL_CORE := "shrapnel_core"
const COLLAPSING_WELL := "collapsing_well"
const LIFE_DRAIN := "life_drain"
const THORN_SHELL := "thorn_shell"
const VOLATILE_CRATES := "volatile_crates"
const BRITTLE_CURSE := "brittle_curse"
const MOMENTUM_CAST := "momentum_cast"
const GLASS_CANNON := "glass_cannon"
const RICOCHET_PARADOX := "ricochet_paradox"
const OVERCHARGE_CORE := "overcharge_core"
const HOOKWELL_ANCHOR := "hookwell_anchor"
const KINETIC_RAM := "kinetic_ram"
const STATIC_CHARGE := "static_charge"
const SOAKING_BURST := "soaking_burst"
const CRYO_WELL := "cryo_well"
const EMBER_HOOK := "ember_hook"

static var _definitions: Dictionary = {}


static func get_definition(relic_id: String) -> RelicDefinition:
	_ensure_loaded()
	return _definitions.get(relic_id) as RelicDefinition


static func get_all_ids() -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for key in _definitions.keys():
		ids.append(key)
	return ids


static func is_available_in_rewards(relic_id: String) -> bool:
	var def := get_definition(relic_id)
	if def == null:
		return false
	for spell_id in def.required_spell_ids:
		if not RunManager.has_spell(spell_id):
			return false
	return true


static func _ensure_loaded() -> void:
	if not _definitions.is_empty():
		return
	_register(
		CHAIN_LIGHTNING,
		"Chain Lightning",
		"Bolts have a 40% chance to arc to a nearby foe for half damage.",
		RelicDefinition.Rarity.EPIC,
		[SpellRegistry.BOLT],
	)
	_register(
		PIERCING_BOLT,
		"Piercing Bolt",
		"Bolts pierce up to 2 enemies before vanishing.",
		RelicDefinition.Rarity.RARE,
		[SpellRegistry.BOLT],
	)
	_register(
		SHRAPNEL_CORE,
		"Shrapnel Core",
		"Force Burst triggers a visible shrapnel ring (knockback + bonus damage). Destroyed crates also scatter shrapnel.",
		RelicDefinition.Rarity.RARE,
		[SpellRegistry.BURST],
	)
	_register(
		COLLAPSING_WELL,
		"Collapsing Well",
		"Gravity wells implode on expiry, damaging and blasting everything nearby.",
		RelicDefinition.Rarity.EPIC,
		[SpellRegistry.WELL],
	)
	_register(
		LIFE_DRAIN,
		"Life Drain",
		"Heal 5 HP whenever you kill an enemy.",
		RelicDefinition.Rarity.NORMAL,
	)
	_register(
		THORN_SHELL,
		"Thorn Shell",
		"Enemies that touch you take damage and are knocked away.",
		RelicDefinition.Rarity.RARE,
	)
	_register(
		VOLATILE_CRATES,
		"Volatile Crates",
		"Destroyed crates explode, damaging and knocking back nearby foes.",
		RelicDefinition.Rarity.NORMAL,
	)
	_register(
		BRITTLE_CURSE,
		"Brittle Curse",
		"Fast-moving enemies take 50% bonus spell damage.",
		RelicDefinition.Rarity.RARE,
	)
	_register(
		MOMENTUM_CAST,
		"Momentum Cast",
		"Casting Bolt while airborne fires a second bolt at a slight angle.",
		RelicDefinition.Rarity.EPIC,
		[SpellRegistry.BOLT],
	)
	_register(
		GLASS_CANNON,
		"Glass Cannon",
		"Spells deal 40% more damage. You take 25% more damage.",
		RelicDefinition.Rarity.LEGENDARY,
	)
	_register(
		RICOCHET_PARADOX,
		"Ricochet Paradox",
		"Bolts ricochet off terrain once, keeping most of their speed and full damage.",
		RelicDefinition.Rarity.LEGENDARY,
		[SpellRegistry.BOLT],
	)
	_register(
		OVERCHARGE_CORE,
		"Overcharge Core",
		"Every 6 seconds your next spell deals +80% damage and +55% knockback (player glows when ready).",
		RelicDefinition.Rarity.LEGENDARY,
	)
	_register(
		HOOKWELL_ANCHOR,
		"Hookwell Anchor",
		"Grapple hooks leave a miniature gravity well at the latch point that pops on expiry.",
		RelicDefinition.Rarity.LEGENDARY,
		[SpellRegistry.GRAPPLE],
	)
	_register(
		KINETIC_RAM,
		"Kinetic Ram",
		"Sprint into enemies to slam them for damage and heavy knockback.",
		RelicDefinition.Rarity.LEGENDARY,
	)
	_register(
		STATIC_CHARGE,
		"Static Charge",
		"Bolt applies Shock to every enemy it strikes.",
		RelicDefinition.Rarity.RARE,
		[SpellRegistry.BOLT],
	)
	_register(
		SOAKING_BURST,
		"Soaking Burst",
		"Force Burst drenches every enemy in its radius with Wet.",
		RelicDefinition.Rarity.NORMAL,
		[SpellRegistry.BURST],
	)
	_register(
		CRYO_WELL,
		"Cryo Well",
		"Gravity Well chills enemies each second they dwell inside it, applying Freeze.",
		RelicDefinition.Rarity.RARE,
		[SpellRegistry.WELL],
	)
	_register(
		EMBER_HOOK,
		"Ember Hook",
		"Arriving at your grapple anchor scorches nearby enemies with Burn.",
		RelicDefinition.Rarity.NORMAL,
		[SpellRegistry.GRAPPLE],
	)


static func _register(
	id: String,
	display_name: String,
	description: String,
	rarity: RelicDefinition.Rarity = RelicDefinition.Rarity.NORMAL,
	required_spell_ids: Array[String] = [],
) -> void:
	var def := RelicDefinition.new()
	def.id = id
	def.display_name = display_name
	def.description = description
	def.rarity = rarity
	def.required_spell_ids = required_spell_ids
	_definitions[id] = def
