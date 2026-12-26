extends "res://scripts/character_base.gd"
class_name RunnerCharacter

@export var belt_speed := 170.0
@export var movement_speed := 420.0
@export var dash_speed := 900.0
@export var dash_distance := 150.0
@export var dodge_speed := 850.0
@export var dodge_duration := 0.18
@export var jump_speed := 390.0
@export var double_jump_speed := 370.0
@export var gravity := 980.0
@export_range(1, 2) var jump_count_limit := 2

var drift_backward_without_input := false
var _horizontal_axis := 0.0
var _jump_requested := false
var _dash_direction := 1
var _dash_distance_left := 0.0
var _dodge_direction := 1
var _dodge_time_left := 0.0
var _last_direction := 1
var jumps_used := 0

func set_horizontal_axis(axis: float) -> void:
	_horizontal_axis = axis
	if not is_zero_approx(axis):
		_last_direction = 1 if axis > 0.0 else -1

func request_jump() -> void:
	_jump_requested = true

func request_dash(direction: int) -> void:
	_dash_direction = direction
	_dash_distance_left = maxf(0.0, dash_distance)

func request_dodge() -> void:
	_dodge_direction = _last_direction
	_dodge_time_left = dodge_duration

func copy_motion_from(source: RunnerCharacter) -> void:
	global_position = source.global_position
	velocity = source.velocity
	jumps_used = source.jumps_used
	_last_direction = source._last_direction

func _physics_process(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		jumps_used = 0
	if _jump_requested:
		if jumps_used < jump_count_limit:
			velocity.y = -jump_speed if jumps_used == 0 else -double_jump_speed
			jumps_used += 1
		_jump_requested = false

	var relative_speed := _horizontal_axis * movement_speed
	if is_zero_approx(_horizontal_axis) and drift_backward_without_input:
		relative_speed = -belt_speed
	if _dodge_time_left > 0.0:
		_dodge_time_left = maxf(0.0, _dodge_time_left - delta)
		relative_speed = _dodge_direction * dodge_speed
	elif _dash_distance_left > 0.0:
		if dash_speed > 0.0:
			var dash_step := minf(_dash_distance_left, dash_speed * delta)
			relative_speed = _dash_direction * dash_step / delta
			_dash_distance_left -= dash_step
		else:
			_dash_distance_left = 0.0

	velocity.x = relative_speed
	if not is_on_floor():
		velocity.y += gravity * delta
	move_and_slide()
