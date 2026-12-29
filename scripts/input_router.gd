extends Node

signal horizontal_axis_changed(axis: float)
signal jump_pressed
signal dash_requested(direction: int)
signal up_jump_requested
signal attack_pressed
signal guard_changed(is_guarding: bool)
signal swap_requested(slot: int)
signal skill_pressed(slot: int)
signal dodge_pressed

@export var double_tap_window := 0.28

const Tuning = preload("res://scripts/action_tuning.gd")

var tuning: Tuning
var game_input_enabled := true
var horizontal_axis := 0.0
var _left_down := false
var _right_down := false
var _last_tap_direction := 0
var _last_tap_time_ms := -10000
var _last_up_tap_time_ms := -10000

func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)

func _on_gui_focus_changed(_control: Control) -> void:
	if _is_editing_tuning_value():
		_clear_game_input()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_game_input()

func _clear_game_input() -> void:
	_left_down = false
	_right_down = false
	_last_tap_direction = 0
	_last_tap_time_ms = -10000
	_last_up_tap_time_ms = -10000
	if horizontal_axis != 0.0:
		horizontal_axis = 0.0
		horizontal_axis_changed.emit(0.0)
	guard_changed.emit(false)

func _input(event: InputEvent) -> void:
	# SpinBox의 LineEdit가 포커스를 가진 동안에는 입력 문자를 게임 조작으로도 처리하지 않는다.
	# 패널 밖에서는 기존대로 게임 입력을 받으므로 패널 사용 후 바로 플레이할 수 있다.
	if not game_input_enabled or _is_editing_tuning_value():
		return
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
	if event.is_action_pressed("move_up") and event is InputEventKey and event.pressed:
		var now := Time.get_ticks_msec()
		var elapsed := float(now - _last_up_tap_time_ms) / 1000.0
		if elapsed <= tuning.up_tap_window:
			up_jump_requested.emit()
			_last_up_tap_time_ms = -10000
		else:
			_last_up_tap_time_ms = now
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

func _is_editing_tuning_value() -> bool:
	var focus_owner := get_viewport().gui_get_focus_owner()
	if not focus_owner is LineEdit:
		return false
	var parent := focus_owner.get_parent()
	while parent != null:
		if parent is SpinBox:
			return parent.editable
		parent = parent.get_parent()
	return false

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

