class_name EnemyDefinition
extends Resource

enum Behavior { CHASE, CHASE_FLEE, LUNGE, SHOOT, SHIELD }

@export var id: String = ""
@export var display_name: String = ""
@export var scene: PackedScene
@export var behavior: Behavior = Behavior.CHASE
@export var mass: float = 1.2
@export var linear_damp: float = 1.5
@export var chase_force: float = 380.0
@export var aggro_range: float = 520.0
@export var health_mult: float = 1.0
@export var contact_damage: int = 10
@export var contact_cooldown: float = 0.55
@export var hurtbox_radius: float = 20.0
@export var flee_speed_threshold: float = 200.0
@export var lunge_impulse: float = 0.0
@export var lunge_cooldown: float = 2.4
@export var lunge_min_range: float = 90.0
@export var lunge_max_range: float = 320.0
@export var spawn_weight: int = 10
@export var visual_color: Color = Color(0.9, 0.3, 0.35, 1.0)
@export var visual_scale: float = 1.0
@export var is_elite: bool = false
@export var is_boss: bool = false
@export var damage_reduction: float = 0.0
@export var use_lunge_telegraph: bool = false
@export var lunge_windup: float = 0.55
@export var shoot_min_range: float = 150.0
@export var shoot_max_range: float = 400.0
@export var shoot_cooldown: float = 2.2
@export var shoot_windup: float = 0.5
@export var shoot_damage: int = 9
@export var shoot_projectile_speed: float = 360.0
@export var frontal_damage_reduction: float = 0.0
@export var frontal_arc_degrees: float = 120.0
