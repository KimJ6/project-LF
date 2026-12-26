extends Node

signal horizontal_axis_changed(axis: float)
signal jump_pressed
signal dash_requested(direction: int)
signal attack_pressed
signal guard_changed(is_guarding: bool)
signal swap_requested(slot: int)
signal skill_pressed(slot: int)
signal dodge_pressed

@export var double_tap_window := 0.28

var horizontal_axis := 0.0
var _left_down := false
var _right_down := false
var _last_tap_direction := 0
var _last_tap_time_ms := -10000

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	var axis_changed := false
	if event.is_action_pressed("move_left"):
		_left_down = true
		axis_changed = true
		if event is InputEventKey and event.pressed:
			_register_direction_tap(-1)
	elif event.is_action_released("move_left"):
		_left_down = false
		axis_changed = true
	if event.is_action_pressed("move_right"):
		_right_down = true
		axis_changed = true
		if event is InputEventKey and event.pressed:
			_register_direction_tap(1)
	elif event.is_action_released("move_right"):
		_right_down = false
		axis_changed = true
	if axis_changed:
		horizontal_axis = (1.0 if _right_down else 0.0) - (1.0 if _left_down else 0.0)
		horizontal_axis_changed.emit(horizontal_axis)

	if event.is_action_pressed("jump"):
		jump_pressed.emit()
	if event.is_action_pressed("attack"):
		attack_pressed.emit()
	if event.is_action_pressed("guard"):
		guard_changed.emit(true)
	elif event.is_action_released("guard"):
		guard_changed.emit(false)
	if event.is_action_pressed("dodge"):
		dodge_pressed.emit()
	for index in range(4):
		if event.is_action_pressed("swap_%d" % (index + 1)):
			swap_requested.emit(index)
		if event.is_action_pressed("skill_%d" % (index + 1)):
			skill_pressed.emit(index)

func _register_direction_tap(direction: int) -> void:
	var now := Time.get_ticks_msec()
	var elapsed := float(now - _last_tap_time_ms) / 1000.0
	if direction == _last_tap_direction and elapsed <= double_tap_window:
		dash_requested.emit(direction)
		_last_tap_direction = 0
		_last_tap_time_ms = -10000
	else:
		_last_tap_direction = direction
		_last_tap_time_ms = now

