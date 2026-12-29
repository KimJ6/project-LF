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

@export var player_attack_damage := 25
@export var player_attack_range := 90.0
@export var player_attack_height := 72.0
@export var guard_reduction := 0.5
@export var dodge_invulnerability := 0.18
@export var player_hit_duration := 0.3
@export var undead_hp := 50
@export var undead_damage := 20
@export var undead_speed := 240.0
@export var undead_attack_distance := 70.0
@export var undead_attack_windup := 0.45
@export var undead_attack_recovery := 0.55
@export var undead_jump_speed := 430.0
@export var undead_jump_cooldown := 1.0
@export var undead_follow_jump_distance := 180.0
@export var undead_obstacle_distance := 55.0
@export var undead_hit_duration := 0.25
@export var undead_death_flash_duration := 2.0
@export var undead_spawn_interval := 5.0
@export var undead_spawn_limit := 3
@export var player_death_motion_duration := 0.4
@export var player_death_flash_duration := 2.0
@export var player_respawn_delay := 1.5
@export var player_respawn_x := 100.0
@export var player_respawn_y := 100.0
@export var flying_hp := 25
@export var flying_damage := 10
@export var flying_speed := 180.0
@export var flying_min_distance := 200.0
@export var flying_max_distance := 300.0
@export var flying_vertical_offset := 90.0
@export var flying_projectile_speed := 300.0
@export var flying_fire_interval := 2.0
@export var flying_spawn_interval := 7.0
@export var flying_spawn_limit := 2

func effective_belt_speed() -> float:
	return 0.0 if belt_paused else belt_speed
