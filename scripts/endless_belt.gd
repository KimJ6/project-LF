extends Node2D

@export_range(0.0, 800.0, 10.0) var conveyor_speed := 170.0:
	set(value):
		conveyor_speed = clampf(value, 0.0, 800.0)
@export var segment_width := 640.0
@export_range(3, 20) var segment_count := 10
@export_range(0.0, 1.0) var ground_obstacle_chance := 0.72
@export_range(0.0, 1.0) var air_obstacle_chance := 0.55

var _segments: Array[Node2D] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	for i in range(segment_count):
		var segment := Node2D.new()
		segment.position.x = i * segment_width
		add_child(segment)
		_segments.append(segment)
		_fill_segment(segment, i == 0)

func _physics_process(delta: float) -> void:
	for segment in _segments:
		segment.position.x -= conveyor_speed * delta
	for segment in _segments:
		if segment.position.x + segment_width <= 0.0:
			segment.position.x = _rightmost_segment_x() + segment_width
			_fill_segment(segment)
	queue_redraw()

func _rightmost_segment_x() -> float:
	var rightmost := -INF
	for segment in _segments:
		rightmost = maxf(rightmost, segment.position.x)
	return rightmost

func _fill_segment(segment: Node2D, reserve_start: bool = false) -> void:
	for child in segment.get_children():
		child.queue_free()
	_add_collider(segment, Vector2(segment_width * 0.5, 610.0), Vector2(segment_width, 80.0), "floor")
	if not reserve_start and _rng.randf() < ground_obstacle_chance:
		var height: float = [24.0, 34.0, 48.0][_rng.randi_range(0, 2)]
		var width := _rng.randf_range(38.0, 64.0)
		var x := _rng.randf_range(110.0, segment_width - 110.0)
		_add_collider(segment, Vector2(x, 570.0 - height * 0.5), Vector2(width, height), "ground")
	if _rng.randf() < air_obstacle_chance:
		var x := _rng.randf_range(110.0, segment_width - 110.0)
		var y := _rng.randf_range(350.0, 465.0)
		var width := _rng.randf_range(72.0, 120.0)
		_add_collider(segment, Vector2(x, y), Vector2(width, 30.0), "air")

func _add_collider(parent: Node2D, center: Vector2, size: Vector2, kind: String) -> void:
	var body := StaticBody2D.new()
	body.position = center
	body.set_meta("kind", kind)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	body.add_child(shape)
	parent.add_child(body)

func _draw() -> void:
	for segment in _segments:
		for body in segment.get_children():
			if not body is StaticBody2D:
				continue
			var shape := body.get_child(0) as CollisionShape2D
			var rectangle := shape.shape as RectangleShape2D
			var rect := Rect2(segment.position + body.position - rectangle.size * 0.5, rectangle.size)
			var kind: String = body.get_meta("kind")
			var color := Color("62705c")
			if kind == "ground":
				color = Color("9b8561")
			elif kind == "air":
				color = Color("5c9ba6")
			draw_rect(rect, color)
			draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color("c4ad75"), 4.0 if kind == "floor" else 2.0)




