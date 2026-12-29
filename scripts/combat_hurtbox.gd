extends Area2D
class_name LFCombatHurtbox

const Health = preload("res://scripts/combat_health.gd")
const LAYER := 1 << 1

enum Team { PLAYER, MONSTER }

var health: Health
var team: Team
var enabled := true
var damage_modifier: Callable

func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false

func add_rectangle(size: Vector2, offset: Vector2) -> void:
	var collider := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	collider.shape = rectangle
	collider.position = offset
	add_child(collider)

func receive_hit(source_team: Team, damage: int) -> int:
	if not enabled or team == source_team or not health.is_alive():
		return 0
	if damage_modifier.is_valid():
		damage = damage_modifier.call(damage)
	return health.apply_damage(damage)

# Each call resolves one attack. Results may include several shapes for one life pool.
static func strike(
	space: PhysicsDirectSpaceState2D, source_team: Team, center: Vector2,
	size: Vector2, damage: int
) -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = rectangle
	query.transform = Transform2D(0.0, center)
	query.collision_mask = LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit_lives := {}
	for result in space.intersect_shape(query):
		var target := result.collider as LFCombatHurtbox
		if target == null:
			continue
		if not target.enabled or target.team == source_team or hit_lives.has(target.health):
			continue
		hit_lives[target.health] = true
		target.receive_hit(source_team, damage)
