extends CharacterBody2D
class_name LFCharacter

@export var lateral_speed := 230.0
@export var character_label := "Character"
@export var body_color := Color.CORNFLOWER_BLUE
var movement_type := "Base"
var is_selected := false
var _crouched := false

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 18.0
	capsule.height = 74.0
	shape.shape = capsule
	shape.position.y = -37.0
	shape.disabled = not is_selected
	add_child(shape)
	queue_redraw()

func set_selected(value: bool) -> void:
	is_selected = value
	if is_inside_tree() and get_child_count() > 0:
		(get_child(0) as CollisionShape2D).set_deferred("disabled", not value)
	queue_redraw()

func _draw() -> void:
	var body_height := 32.0 if _crouched else 56.0
	var head_radius := 8.0 if _crouched else 9.0
	draw_rect(Rect2(-15.0, -body_height, 30.0, body_height), body_color)
	draw_circle(Vector2(0.0, -body_height - head_radius), head_radius, body_color.lightened(0.2))

func horizontal_velocity() -> float:
	return Input.get_axis("move_left", "move_right") * lateral_speed

func set_crouched(value: bool) -> void:
	if _crouched == value:
		return
	_crouched = value
	var shape := get_child(0) as CollisionShape2D
	var capsule := shape.shape as CapsuleShape2D
	capsule.height = 48.0 if value else 74.0
	shape.position.y = -capsule.height * 0.5
	queue_redraw()

