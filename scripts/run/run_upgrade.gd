class_name RunUpgrade
extends Resource

enum Type {
	UNLOCK_SPELL,
	SPELL_LEVEL,
	MAX_HEALTH,
	MOVE_SPEED,
	CAST_SPEED,
	SPELL_DAMAGE,
	SPELL_FORCE,
	CRIT_CHANCE,
	CRIT_DAMAGE,
}

@export var title: String = ""
@export var description: String = ""
@export var type: Type = Type.MAX_HEALTH
@export var spell_id: String = ""
@export var value: float = 0.0
