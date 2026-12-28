extends Resource

@export var air_dash := false
@export var air_dodge := true
@export var ground_up_jump := true
@export var air_up_jump := true
@export var up_jump_limit := 1
@export var share_second_jump := false
@export var cross_environment_combo := true
@export var hold_final_combo := false
@export var allow_attack_during_motion := true

@export var belt_speed := 170.0
@export var belt_paused := false
@export var movement_speed := 420.0
@export var drift := false
@export var dash_speed := 900.0
@export var dash_distance := 150.0
@export var dodge_speed := 850.0
@export var dodge_duration := 0.18
@export var up_tap_window := 0.28
@export var up_jump_speed := 900.0
@export var up_jump_distance := 184.5
@export var combo_window := 0.45
@export var attack_interval := 0.10
@export var attack_pose_time := 0.18
@export var attack_recovery := 0.0
@export var animation_speed := 1.0
@export var run_left_speed_scale := 1.2
@export var run_right_speed_scale := 1.4

func effective_belt_speed() -> float:
	return 0.0 if belt_paused else belt_speed
