extends Node

const Tuning = preload("res://scripts/action_tuning.gd")
const COMBO_STEPS := 3

@export var feedback_duration := 0.8

var tuning: Tuning
var is_guarding := false
var combo_index := 0
var attack_airborne := false
var attack_facing := 1
var _combo_time_left := 0.0
var _interval_left := 0.0
var _pose_left := 0.0
var _recovery_left := 0.0
var _feedback_time_left := 0.0
var status_text := "대기"

func _process(delta: float) -> void:
	_combo_time_left = maxf(0.0, _combo_time_left - delta)
	_interval_left = maxf(0.0, _interval_left - delta)
	_pose_left = maxf(0.0, _pose_left - delta)
	_recovery_left = maxf(0.0, _recovery_left - delta)
	_feedback_time_left = maxf(0.0, _feedback_time_left - delta)
	if _feedback_time_left <= 0.0:
		status_text = "방어 입력 중" if is_guarding else "대기"

func visible_attack_step() -> int:
	return combo_index if _pose_left > 0.0 else 0

func request_attack(airborne: bool, facing: int) -> bool:
	if _interval_left > 0.0:
		return false
	if _pose_left > 0.0:
		if not tuning.allow_attack_during_motion:
			return false
	elif _recovery_left > 0.0:
		return false
	var continues := _combo_time_left > 0.0 and (tuning.cross_environment_combo or airborne == attack_airborne)
	if not continues:
		combo_index = 1
	elif not tuning.hold_final_combo or combo_index < COMBO_STEPS:
		combo_index = combo_index % COMBO_STEPS + 1
	attack_airborne = airborne
	attack_facing = facing
	_combo_time_left = tuning.combo_window
	_interval_left = tuning.attack_interval
	_pose_left = tuning.attack_pose_time
	_recovery_left = _pose_left + tuning.attack_recovery
	_show_feedback("기본 공격 %d 입력" % combo_index)
	return true

func cancel_combat() -> void:
	combo_index = 0
	_combo_time_left = 0.0
	_interval_left = 0.0
	_pose_left = 0.0
	_recovery_left = 0.0
	set_guarding(false)

func set_guarding(value: bool) -> void:
	is_guarding = value
	status_text = "방어 입력 중" if value else "대기"
	_feedback_time_left = 0.0

func request_skill(slot: int) -> void:
	_show_feedback("스킬 %s 입력" % ["A", "S", "D", "F"][slot])

func report_dodge() -> void:
	_show_feedback("회피")

func _show_feedback(message: String) -> void:
	status_text = message
	_feedback_time_left = feedback_duration
