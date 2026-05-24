class_name RelicDefinition
extends Resource

enum Rarity { NORMAL, RARE, EPIC, LEGENDARY }

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var flavor: String = ""
@export var rarity: Rarity = Rarity.NORMAL
## Player must own every listed spell before this relic can appear as a reward.
@export var required_spell_ids: Array[String] = []


static func rarity_display_name(rarity: Rarity) -> String:
	match rarity:
		Rarity.LEGENDARY:
			return "Legendary"
		Rarity.EPIC:
			return "Epic"
		Rarity.RARE:
			return "Rare"
		_:
			return "Normal"
