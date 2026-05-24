class_name RelicRarityStyle
extends RefCounted
## Shared rarity colors for HUD (BBCode) and reward picker (StyleBox).


static func get_base_pick_weight(rarity: RelicDefinition.Rarity) -> int:
	match rarity:
		RelicDefinition.Rarity.LEGENDARY:
			return 1
		RelicDefinition.Rarity.EPIC:
			return 2
		RelicDefinition.Rarity.RARE:
			return 5
		_:
			return 10


static func get_pick_weight(rarity: RelicDefinition.Rarity) -> int:
	return get_base_pick_weight(rarity)


static func get_font_color(rarity: RelicDefinition.Rarity) -> Color:
	match rarity:
		RelicDefinition.Rarity.RARE:
			return Color(0.72, 0.86, 1.0, 1.0)
		RelicDefinition.Rarity.EPIC:
			return Color(0.9, 0.78, 1.0, 1.0)
		RelicDefinition.Rarity.LEGENDARY:
			return Color(1.0, 0.78, 0.38, 1.0)
		_:
			return Color(0.92, 0.9, 0.82, 1.0)


static func get_bbcode_hex(rarity: RelicDefinition.Rarity) -> String:
	return get_font_color(rarity).to_html(false)


static func format_relic_bbcode(display_name: String, rarity: RelicDefinition.Rarity) -> String:
	var hex := get_bbcode_hex(rarity)
	if rarity == RelicDefinition.Rarity.NORMAL:
		return "[color=#%s]%s[/color]" % [hex, display_name]
	var tag := RelicDefinition.rarity_display_name(rarity)
	return "[color=#%s]%s %s[/color]" % [hex, tag, display_name]


static func get_picker_palette(rarity: RelicDefinition.Rarity) -> Dictionary:
	match rarity:
		RelicDefinition.Rarity.RARE:
			return {
				"bg": Color(0.1, 0.16, 0.34, 0.95),
				"bg_hover": Color(0.14, 0.22, 0.44, 0.98),
				"bg_pressed": Color(0.08, 0.12, 0.28, 1.0),
				"border": Color(0.38, 0.58, 0.98, 1.0),
				"border_hover": Color(0.52, 0.72, 1.0, 1.0),
				"font": get_font_color(rarity),
			}
		RelicDefinition.Rarity.EPIC:
			return {
				"bg": Color(0.2, 0.1, 0.32, 0.95),
				"bg_hover": Color(0.28, 0.14, 0.42, 0.98),
				"bg_pressed": Color(0.14, 0.07, 0.24, 1.0),
				"border": Color(0.72, 0.38, 0.98, 1.0),
				"border_hover": Color(0.85, 0.55, 1.0, 1.0),
				"font": get_font_color(rarity),
			}
		RelicDefinition.Rarity.LEGENDARY:
			return {
				"bg": Color(0.34, 0.18, 0.06, 0.95),
				"bg_hover": Color(0.42, 0.24, 0.08, 0.98),
				"bg_pressed": Color(0.26, 0.12, 0.04, 1.0),
				"border": Color(1.0, 0.58, 0.12, 1.0),
				"border_hover": Color(1.0, 0.72, 0.28, 1.0),
				"font": get_font_color(rarity),
			}
		_:
			return {}
