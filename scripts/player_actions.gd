extends Node

@export var combo_window := 0.45
@export_range(1, 5) var combo_steps := 3
@export var feedback_duration := 0.8

var is_guarding := false
var combo_index := 0
var _combo_time_left := 0.0
var _feedback_time_left := 0.0
var status_text := "대기"

func _process(delta: float) -> void:
	_combo_time_left = maxf(0.0, _combo_time_left - delta)
	_feedback_time_left = maxf(0.0, _feedback_time_left - delta)
	if _feedback_time_left <= 0.0 and not is_guarding:
		status_text = "대기"

func request_attack() -> void:
	combo_index = combo_index % combo_steps + 1 if _combo_time_left > 0.0 else 1
	_combo_time_left = combo_window
	_show_feedback("기본 공격 %d 입력" % combo_index)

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
