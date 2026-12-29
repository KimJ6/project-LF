extends Node2D

const Hurtbox = preload("res://scripts/combat_hurtbox.gd")
const RADIUS := 7.0
const LIFETIME := 8.0

var direction := Vector2.LEFT
var speed := 300.0
var damage := 10
var game: Node
var lifetime := 0.0

func _physics_process(delta: float) -> void:
	if game.active_player() == null:
		queue_free()
		return
	var movement := direction * speed * delta
	var shape := RectangleShape2D.new()
	shape.size = Vector2(movement.length() + RADIUS * 2.0, RADIUS * 2.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(movement.angle(), global_position + movement * 0.5)
	query.collision_mask = Hurtbox.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_2d().direct_space_state.intersect_shape(query):
		var target := result.collider as Hurtbox
		if target != null and target.enabled and target.team == Hurtbox.Team.PLAYER and target.health.is_alive():
			target.receive_hit(Hurtbox.Team.MONSTER, damage)
			queue_free()
			return
	global_position += movement
	lifetime += delta
	var bounds := Rect2(Vector2(-64, -64), get_viewport_rect().size + Vector2(128, 128))
	if lifetime >= LIFETIME or not bounds.has_point(global_position):
		queue_free()

func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, Color("ff79bd"))
	draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
