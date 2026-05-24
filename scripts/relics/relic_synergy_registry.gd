class_name RelicSynergyRegistry
extends RefCounted

const STORM_BOLTS := "storm_bolts"
const OVERCHARGED_ARC := "overcharged_arc"
const IMPLOSION_SHRAPNEL := "implosion_shrapnel"
const RAZOR_THORNS := "razor_thorns"
const KINETIC_PIERCE := "kinetic_pierce"
const VOLATILE_CASCADE := "volatile_cascade"
const BLOOD_PACT := "blood_pact"
const LEECHING_IMPLOSION := "leeching_implosion"
const BRITTLE_SHRAPNEL := "brittle_shrapnel"
const THERMAL_RUNAWAY := "thermal_runaway"
const ANCHORED_COLLAPSE := "anchored_collapse"
const RAMMING_MOMENTUM := "ramming_momentum"
const RICOCHET_PRISM := "ricochet_prism"

static var _definitions: Dictionary = {}


static func is_active(synergy_id: String) -> bool:
	_ensure_loaded()
	var def: RelicSynergyDefinition = _definitions.get(synergy_id) as RelicSynergyDefinition
	if def == null:
		return false
	for relic_id in def.relic_ids:
		if not RunManager.has_relic(relic_id):
			return false
	return true


static func get_definition(synergy_id: String) -> RelicSynergyDefinition:
	_ensure_loaded()
	return _definitions.get(synergy_id) as RelicSynergyDefinition


static func get_active_synergies() -> Array[RelicSynergyDefinition]:
	_ensure_loaded()
	var active: Array[RelicSynergyDefinition] = []
	for synergy_id in _definitions.keys():
		if is_active(synergy_id):
			active.append(_definitions[synergy_id] as RelicSynergyDefinition)
	return active


## Synergies that become active when `new_relic_id` is acquired (already owned the rest).
static func get_completed_by_adding(new_relic_id: String) -> Array[String]:
	_ensure_loaded()
	var completed: Array[String] = []
	for synergy_id in _definitions.keys():
		var def: RelicSynergyDefinition = _definitions[synergy_id] as RelicSynergyDefinition
		if new_relic_id not in def.relic_ids:
			continue
		if _would_complete_synergy(new_relic_id, def):
			completed.append(synergy_id)
	return completed


## Hint shown on a relic reward when picking it would complete a synergy.
static func get_acquire_preview(relic_id: String) -> String:
	_ensure_loaded()
	var lines: PackedStringArray = []
	for synergy_id in _definitions.keys():
		var def: RelicSynergyDefinition = _definitions[synergy_id] as RelicSynergyDefinition
		if relic_id not in def.relic_ids:
			continue
		if is_active(synergy_id):
			continue
		if not _would_complete_synergy(relic_id, def):
			continue
		lines.append("Synergy unlock — %s: %s" % [def.display_name, def.description])
	return "\n".join(lines)


## Lists synergies one relic away where the missing relic is on this pick screen.
static func get_picker_header_hint(offered_relic_ids: Array[String]) -> String:
	_ensure_loaded()
	var lines: PackedStringArray = []
	for synergy_id in _definitions.keys():
		if is_active(synergy_id):
			continue
		var def: RelicSynergyDefinition = _definitions[synergy_id] as RelicSynergyDefinition
		var missing_id := _get_missing_relic_id(def)
		if missing_id.is_empty():
			continue
		if missing_id not in offered_relic_ids:
			continue
		var missing_def := RelicRegistry.get_definition(missing_id)
		lines.append("Pick %s → unlock %s" % [missing_def.display_name, def.display_name])
	if lines.is_empty():
		return ""
	return "Synergy ready: " + "  |  ".join(lines)


## Shown on a relic card when you already own its synergy partner.
static func get_partner_hint(relic_id: String) -> String:
	_ensure_loaded()
	var lines: PackedStringArray = []
	for synergy_id in _definitions.keys():
		if is_active(synergy_id):
			continue
		var def: RelicSynergyDefinition = _definitions[synergy_id] as RelicSynergyDefinition
		if relic_id not in def.relic_ids:
			continue
		if not _would_complete_synergy(relic_id, def):
			continue
		for partner_id in def.relic_ids:
			if partner_id == relic_id:
				continue
			var partner_def := RelicRegistry.get_definition(partner_id)
			lines.append("Pairs with your %s" % partner_def.display_name)
	return "\n".join(lines)


static func _would_complete_synergy(relic_id: String, def: RelicSynergyDefinition) -> bool:
	for required_id in def.relic_ids:
		if required_id == relic_id:
			continue
		if not RunManager.has_relic(required_id):
			return false
	return true


static func _get_missing_relic_id(def: RelicSynergyDefinition) -> String:
	var owned_count := 0
	var missing_id := ""
	for relic_id in def.relic_ids:
		if RunManager.has_relic(relic_id):
			owned_count += 1
		else:
			missing_id = relic_id
	if owned_count != def.relic_ids.size() - 1:
		return ""
	return missing_id


static func _ensure_loaded() -> void:
	if not _definitions.is_empty():
		return
	_register(
		STORM_BOLTS,
		[RelicRegistry.CHAIN_LIGHTNING, RelicRegistry.PIERCING_BOLT],
		"Storm Bolts",
		"Chain lightning arcs pierce one extra enemy.",
	)
	_register(
		OVERCHARGED_ARC,
		[RelicRegistry.CHAIN_LIGHTNING, RelicRegistry.GLASS_CANNON],
		"Overcharged Arc",
		"Chain lightning procs 55% of the time (was 40%).",
	)
	_register(
		IMPLOSION_SHRAPNEL,
		[RelicRegistry.SHRAPNEL_CORE, RelicRegistry.COLLAPSING_WELL],
		"Implosion Shrapnel",
		"Well implosions trigger an extra shrapnel shockwave ring.",
	)
	_register(
		RAZOR_THORNS,
		[RelicRegistry.BRITTLE_CURSE, RelicRegistry.THORN_SHELL],
		"Razor Thorns",
		"Thorn Shell deals 75% more damage.",
	)
	_register(
		KINETIC_PIERCE,
		[RelicRegistry.MOMENTUM_CAST, RelicRegistry.PIERCING_BOLT],
		"Kinetic Pierce",
		"Bolts pierce one additional enemy (3 total).",
	)
	_register(
		VOLATILE_CASCADE,
		[RelicRegistry.VOLATILE_CRATES, RelicRegistry.SHRAPNEL_CORE],
		"Volatile Cascade",
		"Crate detonations are larger and hit harder.",
	)
	_register(
		BLOOD_PACT,
		[RelicRegistry.LIFE_DRAIN, RelicRegistry.GLASS_CANNON],
		"Blood Pact",
		"Life Drain heals 8 HP per kill. Glass Cannon penalty is +15% damage taken (was +25%).",
	)
	_register(
		LEECHING_IMPLOSION,
		[RelicRegistry.LIFE_DRAIN, RelicRegistry.COLLAPSING_WELL],
		"Leeching Implosion",
		"Well implosions heal 3 HP for each enemy caught in the blast.",
	)
	_register(
		BRITTLE_SHRAPNEL,
		[RelicRegistry.BRITTLE_CURSE, RelicRegistry.SHRAPNEL_CORE],
		"Brittle Shrapnel",
		"Shrapnel rings are wider and deal +4 bonus damage.",
	)
	_register(
		THERMAL_RUNAWAY,
		[RelicRegistry.OVERCHARGE_CORE, RelicRegistry.GLASS_CANNON],
		"Thermal Runaway",
		"Overcharge Core charges every 4.5s instead of 6s.",
	)
	_register(
		ANCHORED_COLLAPSE,
		[RelicRegistry.HOOKWELL_ANCHOR, RelicRegistry.COLLAPSING_WELL],
		"Anchored Collapse",
		"Hookwell wells implode like full Collapsing Wells on expiry.",
	)
	_register(
		RAMMING_MOMENTUM,
		[RelicRegistry.KINETIC_RAM, RelicRegistry.MOMENTUM_CAST],
		"Ramming Momentum",
		"Kinetic Ram triggers at lower sprint speed.",
	)
	_register(
		RICOCHET_PRISM,
		[RelicRegistry.RICOCHET_PARADOX, RelicRegistry.PIERCING_BOLT],
		"Ricochet Prism",
		"Bolts gain one extra terrain ricochet.",
	)


static func _register(
	synergy_id: String,
	relic_ids: Array[String],
	display_name: String,
	description: String,
) -> void:
	var def := RelicSynergyDefinition.new()
	def.id = synergy_id
	def.relic_ids = relic_ids
	def.display_name = display_name
	def.description = description
	_definitions[synergy_id] = def
