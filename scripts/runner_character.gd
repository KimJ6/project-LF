extends "res://scripts/character_base.gd"
class_name RunnerCharacter

signal jumped

const Tuning = preload("res://scripts/action_tuning.gd")
const Hurtbox = preload("res://scripts/combat_hurtbox.gd")
const SPRITE_GROUND_OFFSET_Y := -56.0
const REFERENCE_BELT_SPEED := 170.0
const SHEETS := {
	"idle": preload("res://resource/sprites/katana_fox/idle.png"),
	"run": preload("res://resource/sprites/katana_fox/run.png"),
	"jump": preload("res://resource/sprites/katana_fox/jump.png"),
	"double_jump": preload("res://resource/sprites/katana_fox/double_jump.png"),
	"dash": preload("res://resource/sprites/katana_fox/dash.png"),
	"attack_ground": preload("res://resource/sprites/katana_fox/attack_ground_3f.png"),
	"attack_air": preload("res://resource/sprites/katana_fox/attack_air_3f.png"),
	"block_run": preload("res://resource/sprites/katana_fox/block_run.png"),
	"block_air": preload("res://resource/sprites/katana_fox/block_air.png"),
	"hit": preload("res://resource/sprites/katana_fox/hit.png"),
}

@export var air_turn_resistance := 2800.0
@export var jump_speed := 390.0
@export var double_jump_speed := 370.0
@export var gravity := 980.0
@export_range(1, 2) var jump_count_limit := 2

var tuning: Tuning
var grounded := false
var facing := 1
var jumps_used := 0
var up_jumps_used := 0
var _air_jump_used := false
var _horizontal_axis := 0.0
var _jump_requested := false
var _dash_direction := 1
var _dash_distance_left := 0.0
var _active_dash_speed := 0.0
var _up_distance_left := 0.0
var _active_up_speed := 0.0
var _up_was_moving := false
var _dodge_direction := 1
var _dodge_time_left := 0.0
var _active_dodge_speed := 0.0
var _invulnerability_left := 0.0
var hurtbox: Hurtbox
var _horizontal_pose := false
var _horizontal_pose_direction := 1
var _sprite := Sprite2D.new()
var _pose := ""
var _pose_time := 0.0
var respawn_falling := false
var _hit_time := 0.0

func _ready() -> void:
	super._ready()
	# The grounded frames end at row 127; the last 16 px are transparent.
	_sprite.position.y = SPRITE_GROUND_OFFSET_Y
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	update_visual(0.0, 0, false, 1, false)

func _draw() -> void:
	pass

func set_horizontal_axis(axis: float) -> void:
	_horizontal_axis = axis
	if not is_zero_approx(axis):
		facing = 1 if axis > 0.0 else -1

func request_jump() -> void:
	_jump_requested = true

func is_airborne() -> bool:
	return not grounded or _up_distance_left > 0.0 or (_jump_requested and _can_jump())

func request_dash(direction: int) -> void:
	if is_airborne() and not tuning.air_dash:
		return
	_dash_direction = direction
	_dash_distance_left = tuning.dash_distance
	_active_dash_speed = tuning.dash_speed

func request_up_jump() -> void:
	if not (tuning.air_up_jump if is_airborne() else tuning.ground_up_jump):
		return
	if up_jumps_used >= tuning.up_jump_limit:
		return
	if tuning.share_second_jump and (_air_jump_used or up_jumps_used > 0):
		return
	if tuning.up_jump_distance <= 0.0 or tuning.up_jump_speed <= 0.0:
		return
	up_jumps_used += 1
	_up_distance_left = tuning.up_jump_distance
	_active_up_speed = tuning.up_jump_speed
	jumped.emit()

func request_dodge() -> bool:
	if (is_airborne() and not tuning.air_dodge) or tuning.dodge_duration <= 0.0:
		return false
	_dodge_direction = facing
	_dodge_time_left = tuning.dodge_duration
	_active_dodge_speed = tuning.dodge_speed
	_invulnerability_left = tuning.dodge_invulnerability
	return true

func is_invulnerable() -> bool:
	return _invulnerability_left > 0.0

func show_hit() -> void:
	_hit_time = tuning.player_hit_duration
	_pose = ""

func cancel_motion() -> void:
	_horizontal_axis = 0.0
	_jump_requested = false
	_dash_distance_left = 0.0
	_dodge_time_left = 0.0
	_invulnerability_left = 0.0
	_up_distance_left = 0.0
	_up_was_moving = false
	_horizontal_pose = false
	velocity = Vector2.ZERO
	_hit_time = 0.0

func copy_motion_from(source: RunnerCharacter) -> void:
	global_position = source.global_position
	velocity = source.velocity
	grounded = source.grounded
	jumps_used = source.jumps_used
	up_jumps_used = source.up_jumps_used
	_air_jump_used = source._air_jump_used
	facing = source.facing
	_jump_requested = false
	_dash_distance_left = 0.0
	_dodge_time_left = 0.0
	_invulnerability_left = 0.0
	_up_distance_left = source._up_distance_left
	_active_up_speed = source._active_up_speed
	_up_was_moving = source._up_was_moving
	_horizontal_pose = false
	_hit_time = source._hit_time
	source._hit_time = 0.0

func _can_jump() -> bool:
	return jumps_used < jump_count_limit and (not tuning.share_second_jump or up_jumps_used == 0)

func _physics_process(delta: float) -> void:
	if respawn_falling:
		velocity.x = 0.0
		velocity.y += gravity * delta
		move_and_slide()
		grounded = is_on_floor()
		if grounded:
			jumps_used = 0
			up_jumps_used = 0
			_air_jump_used = false
		return
	_invulnerability_left = maxf(0.0, _invulnerability_left - delta)
	var was_grounded := grounded
	var jumping := _jump_requested and _can_jump()
	if jumping:
		jumped.emit()
		_air_jump_used = _air_jump_used or not grounded
		velocity.y = -jump_speed if jumps_used == 0 else -double_jump_speed
		jumps_used += 1
	_jump_requested = false

	var speed := _horizontal_axis * tuning.movement_speed
	if is_zero_approx(_horizontal_axis) and tuning.drift:
		speed = -tuning.effective_belt_speed()
	_horizontal_pose = false
	if _dodge_time_left > 0.0:
		speed = _dodge_direction * _active_dodge_speed * minf(_dodge_time_left, delta) / delta
		_dodge_time_left = maxf(0.0, _dodge_time_left - delta)
		_horizontal_pose = true
		_horizontal_pose_direction = _dodge_direction
	elif _dash_distance_left > 0.0 and _active_dash_speed > 0.0:
		var dash_step := minf(_dash_distance_left, _active_dash_speed * delta)
		speed = _dash_direction * dash_step / delta
		_dash_distance_left -= dash_step
		_horizontal_pose = true
		_horizontal_pose_direction = _dash_direction

	if not grounded and not _horizontal_pose and air_turn_resistance > 0.0 and not is_zero_approx(speed) and not is_zero_approx(velocity.x):
		if signf(speed) != signf(velocity.x):
			speed = move_toward(velocity.x, 0.0, air_turn_resistance * delta)
	velocity.x = speed

	var moving_up := _up_distance_left > 0.0
	if moving_up:
		var step := minf(_up_distance_left, _active_up_speed * delta)
		velocity.y = -step / delta
		_up_distance_left -= step
	else:
		if _up_was_moving and not jumping:
			velocity.y = 0.0
		velocity.y += gravity * delta
	_up_was_moving = moving_up
	move_and_slide()
	var viewport_size := get_viewport_rect().size
	global_position = global_position.clamp(Vector2(24.0, 28.0), viewport_size - Vector2(24.0, 28.0))
	grounded = is_on_floor()
	if is_on_ceiling():
		_up_distance_left = 0.0
	if grounded and (not was_grounded or moving_up):
		jumps_used = 0
		up_jumps_used = 0
		_air_jump_used = false
		_up_distance_left = 0.0

func update_visual(delta: float, attack_step: int, attack_airborne: bool, attack_facing: int, guarding: bool, dying := false, flashing := false) -> void:
	var pose := "idle"
	var direction := facing
	var belt_speed := tuning.effective_belt_speed()
	var has_move_input := not is_zero_approx(_horizontal_axis)
	if dying:
		pose = "hit"
	elif _hit_time > 0.0:
		pose = "hit"
	elif attack_step > 0:
		pose = "attack_air" if attack_airborne else "attack_ground"
		direction = attack_facing
	elif _up_was_moving:
		pose = "jump"
	elif _horizontal_pose:
		pose = "dash"
		direction = _horizontal_pose_direction
	elif guarding:
		pose = "block_run" if grounded else "block_air"
	elif not grounded:
		pose = "double_jump" if jumps_used > 1 else "jump"
	elif has_move_input or belt_speed > 0.0:
		pose = "run"
		if not has_move_input:
			direction = 1

	if pose != _pose:
		_pose = pose
		_pose_time = 0.0
		_sprite.texture = SHEETS[pose]
		_sprite.hframes = int(_sprite.texture.get_width() / 192.0)
	_sprite.flip_h = direction < 0
	if flashing and int(_pose_time * 10.0) % 2 == 0:
		_sprite.modulate = Color(1, 1, 1, 0.2)
	elif not dying and _hit_time > 0.0 and int(_pose_time * 16.0) % 2 == 0:
		_sprite.modulate = Color(1.0, 0.45, 0.45)
	else:
		_sprite.modulate = Color.WHITE
	if pose in ["attack_air", "attack_ground"]:
		_sprite.frame = attack_step - 1
	else:
		var playback_scale := tuning.animation_speed
		if pose == "run":
			var belt_scale := clampf(belt_speed / REFERENCE_BELT_SPEED, 0.25, 2.5)
			if has_move_input:
				var direction_scale := tuning.run_left_speed_scale if _horizontal_axis < 0.0 else tuning.run_right_speed_scale
				playback_scale *= maxf(1.0, belt_scale) * direction_scale
			else:
				playback_scale *= belt_scale
		_pose_time += delta * playback_scale
		var frame := int(_pose_time * 12.0)
		if pose in ["jump", "double_jump", "dash", "hit"]:
			_sprite.frame = mini(frame, _sprite.hframes - 1)
		else:
			_sprite.frame = frame % _sprite.hframes
	_hit_time = maxf(0.0, _hit_time - delta)
