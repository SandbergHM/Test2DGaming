extends CanvasLayer

@onready var _margin: MarginContainer = $Margin
@onready var room_label: Label = $Margin/VBox/RoomLabel
@onready var health_label: Label = $Margin/VBox/HealthLabel
@onready var spells_label: Label = $Margin/VBox/SpellsLabel
@onready var relics_label: RichTextLabel = $Margin/VBox/RelicsLabel
@onready var stats_label: Label = $Margin/VBox/StatsLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_margin.process_mode = Node.PROCESS_MODE_ALWAYS
	RunManager.stats_changed.connect(refresh)
	RunManager.upgrade_applied.connect(_on_upgrade_applied)
	RunManager.relic_acquired.connect(_on_relic_acquired)
	RunManager.synergy_unlocked.connect(_on_synergy_unlocked)


func on_player_health_changed(_current: int, _maximum: int) -> void:
	refresh()


func refresh() -> void:
	var display_room: int = mini(RunManager.room_index + 1, RunManager.MAX_ROOMS)
	var room_text: String = "%s · Room %d / %d" % [
		RunManager.get_difficulty_display_name(),
		display_room,
		RunManager.MAX_ROOMS,
	]
	if RunManager.is_boss_room():
		room_text += "  [BOSS]"
	elif RunManager.is_elite_combat_room():
		var elite_count: int = RunManager.get_elite_spawn_count()
		if elite_count > 1:
			room_text += "  [Elite x%d]" % elite_count
		else:
			room_text += "  [Elite]"
	var modifier_name: String = RunManager.get_room_modifier_display_name()
	if not modifier_name.is_empty():
		room_text += "  ·  " + modifier_name
	room_label.text = room_text
	room_label.queue_redraw()
	_refresh_health()
	_refresh_spells()
	_refresh_relics()
	stats_label.text = RunManager.get_stats_display_text()
	stats_label.queue_redraw()


func _refresh_health() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		var health: Health = player.get_node("Health") as Health
		health_label.text = "HP: %d / %d (cap %d)" % [
			health.current_health,
			health.max_health,
			RunManager.get_player_max_health(),
		]
	else:
		health_label.text = "HP: %d max (+%d bonus)" % [
			RunManager.get_player_max_health(),
			RunManager.bonus_max_health,
		]
	health_label.queue_redraw()


func _refresh_spells() -> void:
	var spell_parts: PackedStringArray = PackedStringArray()
	for spell_id: String in RunManager.get_equipped_spells():
		var def: SpellDefinition = SpellRegistry.get_definition(spell_id)
		var level: int = RunManager.get_spell_level(spell_id)
		var dmg_mult: float = RunManager.get_effective_spell_damage_multiplier(spell_id)
		spell_parts.append("%s Lv%d (x%.2f)" % [def.display_name, level, dmg_mult])
	spells_label.text = (
		"Spells [1-4]: " + ", ".join(spell_parts) if not spell_parts.is_empty() else "Spells: —"
	)
	spells_label.queue_redraw()


func _refresh_relics() -> void:
	if RunManager.owned_relics.is_empty():
		relics_label.text = "Relics: —"
	else:
		var relic_parts: PackedStringArray = PackedStringArray()
		for relic_id: String in RunManager.owned_relics:
			var def: RelicDefinition = RelicRegistry.get_definition(relic_id)
			relic_parts.append(RelicRarityStyle.format_relic_bbcode(def.display_name, def.rarity))
		var synergy_line: String = _format_synergy_line()
		var body: String = ", ".join(relic_parts)
		if synergy_line.is_empty():
			relics_label.text = "Relics: " + body
		else:
			relics_label.text = "Relics: " + body + "\n" + synergy_line
	relics_label.queue_redraw()


func _on_upgrade_applied(_upgrade: RunUpgrade) -> void:
	refresh()


func _on_relic_acquired(_relic_id: String) -> void:
	refresh()


func _on_synergy_unlocked(_synergy_id: String) -> void:
	GameAudio.play_synergy_unlock()
	refresh()


func _format_synergy_line() -> String:
	var synergies: Array[RelicSynergyDefinition] = RelicSynergyRegistry.get_active_synergies()
	if synergies.is_empty():
		return ""
	var parts: PackedStringArray = PackedStringArray()
	for synergy: RelicSynergyDefinition in synergies:
		parts.append(synergy.display_name)
	return "Synergies: " + ", ".join(parts)
