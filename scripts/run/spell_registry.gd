class_name SpellRegistry
extends RefCounted

const BOLT := "bolt"
const BURST := "burst"
const WELL := "well"
const GRAPPLE := "grapple"

static var _definitions: Dictionary = {}


static func get_definition(spell_id: String) -> SpellDefinition:
	_ensure_loaded()
	return _definitions.get(spell_id) as SpellDefinition


static func get_all_ids() -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for key in _definitions.keys():
		ids.append(key)
	return ids


static func _ensure_loaded() -> void:
	if not _definitions.is_empty():
		return
	_register(
		BOLT,
		"Bolt",
		"Fast physics projectile with knockback.",
		preload("res://scenes/spell/spell_bolt.tscn"),
	)
	_register(
		BURST,
		"Force Burst",
		"Instant radial knockback at your aim point.",
		preload("res://scenes/spell/spell_burst.tscn"),
	)
	_register(
		WELL,
		"Gravity Well",
		"Pulls rigid bodies inward and deals damage over time.",
		preload("res://scenes/spell/spell_gravity_well.tscn"),
	)
	_register(
		GRAPPLE,
		"Grapple Hook",
		"Latch onto terrain and pull yourself to the hook point.",
		preload("res://scenes/spell/spell_grapple.tscn"),
	)


static func _register(id: String, display_name: String, description: String, scene: PackedScene) -> void:
	var def := SpellDefinition.new()
	def.id = id
	def.display_name = display_name
	def.description = description
	def.spell_scene = scene
	_definitions[id] = def
