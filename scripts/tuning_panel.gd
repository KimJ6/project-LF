extends CanvasLayer

const Tuning = preload("res://scripts/action_tuning.gd")
const SAVE_PATH := "user://phase1_tuning.cfg"
const SECTIONS := {
	"이동": {
		"belt_paused": ["맵 벨트 일시 정지"],
		"belt_speed": ["맵 벨트 속도", 0, 800, 1, " px/s"],
		"movement_speed": ["좌우 이동 속도", 0, 2000, 1, " px/s"],
		"run_left_speed_scale": ["왼쪽 달리기 모션", 0.5, 3, 0.05, " 배"],
		"run_right_speed_scale": ["오른쪽 달리기 모션", 0.5, 3, 0.05, " 배"],
		"drift": ["무입력 시 벨트에 밀림"],
		"air_dash": ["공중 대시 허용"],
		"dash_speed": ["대시 속도", 0, 3000, 1, " px/s"],
		"dash_distance": ["대시 거리", 0, 500, 1, " px"],
		"air_dodge": ["공중 회피 허용"],
		"dodge_speed": ["회피 속도", 0, 3000, 1, " px/s"],
		"dodge_duration": ["회피 지속 시간", 0.01, 1, 0.01, " 초"],
	},
	"윗점": {
		"ground_up_jump": ["지상 윗점 허용"],
		"air_up_jump": ["공중 윗점 허용"],
		"up_jump_limit": ["착지 전 최대 횟수", 0, 5, 1, " 회"],
		"share_second_jump": ["2단 점프와 추가 도약 1회 공유"],
		"up_tap_window": ["위 방향 연속 입력 시간", 0.05, 1, 0.01, " 초"],
		"up_jump_speed": ["윗점 속도", 1, 3000, 1, " px/s"],
		"up_jump_distance": ["윗점 상승 거리", 1, 500, 0.5, " px"],
	},
	"공격 / 표시": {
		"cross_environment_combo": ["지상·공중 콤보 연계"],
		"hold_final_combo": ["3단 유지 (끄면 1단 순환)"],
		"allow_attack_during_motion": ["모션 중 유효 입력으로 다음 공격"],
		"combo_window": ["콤보 초기화 시간", 0, 3, 0.01, " 초"],
		"attack_interval": ["공격 최소 간격", 0, 1, 0.01, " 초"],
		"attack_pose_time": ["공격 프레임 표시 시간", 0.01, 1, 0.01, " 초"],
		"attack_recovery": ["모션 종료 후 입력 제한", 0, 1, 0.01, " 초"],
		"animation_speed": ["이동 애니메이션 속도", 0.1, 4, 0.1, " 배"],
	},
	"전투": {
		"player_attack_damage": ["기본 공격력", 1, 200, 1, ""],
		"player_attack_range": ["공격 전방 범위", 1, 300, 1, " px"],
		"player_attack_height": ["공격 높이", 1, 240, 1, " px"],
		"guard_reduction": ["방어 피해 감소 비율", 0, 1, 0.05, ""],
		"dodge_invulnerability": ["회피 무적 시간", 0, 1, 0.01, " 초"],
		"player_hit_duration": ["플레이어 피격 연출", 0.05, 2, 0.05, " 초"],
	},
	"언데드": {
		"undead_hp": ["최대 체력 (생성 시)", 1, 500, 1, ""],
		"undead_damage": ["공격력", 1, 200, 1, ""],
		"undead_speed": ["이동 속도", 0, 1000, 1, " px/s"],
		"undead_attack_distance": ["공격 거리", 10, 200, 1, " px"],
		"undead_attack_windup": ["공격 준비", 0.05, 2, 0.05, " 초"],
		"undead_attack_recovery": ["공격 후 시간", 0.05, 2, 0.05, " 초"],
		"undead_jump_speed": ["점프 속도", 100, 1000, 10, " px/s"],
		"undead_jump_cooldown": ["점프 재사용", 0, 5, 0.1, " 초"],
		"undead_follow_jump_distance": ["점프 추종 거리", 0, 500, 1, " px"],
		"undead_obstacle_distance": ["장애물 감지", 10, 200, 1, " px"],
		"undead_hit_duration": ["피격 점멸", 0.05, 2, 0.05, " 초"],
		"undead_death_flash_duration": ["사망 점멸", 0, 5, 0.1, " 초"],
		"undead_spawn_interval": ["생성 간격", 0.5, 30, 0.5, " 초"],
		"undead_spawn_limit": ["최대 개체 수", 1, 20, 1, " 마리"],
	},
	"생존": {
		"player_death_motion_duration": ["사망 모션", 0.1, 3, 0.1, " 초"],
		"player_death_flash_duration": ["사망 점멸", 0, 5, 0.1, " 초"],
		"player_respawn_delay": ["부활 대기", 0, 5, 0.1, " 초"],
		"player_respawn_x": ["부활 위치 X", 24, 1256, 1, " px"],
		"player_respawn_y": ["부활 위치 Y", 28, 500, 1, " px"],
	},
	"비행 몬스터": {
		"flying_hp": ["최대 체력 (생성 시)", 1, 500, 1, ""],
		"flying_damage": ["투사체 공격력", 1, 200, 1, ""],
		"flying_speed": ["이동 속도", 0, 1000, 1, " px/s"],
		"flying_min_distance": ["최소 유지 거리", 0, 600, 1, " px"],
		"flying_max_distance": ["최대 유지 거리", 0, 800, 1, " px"],
		"flying_vertical_offset": ["플레이어 위 고도", 0, 400, 1, " px"],
		"flying_projectile_speed": ["투사체 속도", 1, 1500, 1, " px/s"],
		"flying_fire_interval": ["발사 간격", 0.1, 10, 0.1, " 초"],
		"flying_spawn_interval": ["생성 간격", 0.5, 30, 0.5, " 초"],
		"flying_spawn_limit": ["최대 개체 수", 1, 20, 1, " 마리"],
	},
}

@onready var prototype: Node = get_parent()
@onready var tuning: Tuning = prototype.tuning
@onready var belt: Node = prototype.get_node("EndlessBelt")

var _controls := {}
var _message: Label

func _ready() -> void:
	_build_panel()
	_sync_controls()

func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -345.0
	panel.offset_right = -16.0
	panel.offset_top = 16.0
	panel.offset_bottom = -16.0
	add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var fold := _add_button(layout, "기획 수치 조정 접기")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(fields)
	for section in SECTIONS:
		var heading := Label.new()
		heading.text = section
		fields.add_child(heading)
		for key in SECTIONS[section]:
			_add_setting(fields, key, SECTIONS[section][key])

	var buttons := HBoxContainer.new()
	layout.add_child(buttons)
	_add_button(buttons, "기본값").pressed.connect(_restore_defaults)
	_add_button(buttons, "저장").pressed.connect(_save_settings)
	_add_button(buttons, "불러오기").pressed.connect(_load_settings)
	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.text = "숫자 칸 편집 중에는 게임 키 입력을 받지 않습니다."
	layout.add_child(_message)
	fold.pressed.connect(func() -> void:
		var expanded := not scroll.visible
		scroll.visible = expanded
		buttons.visible = expanded
		_message.visible = expanded
		panel.anchor_bottom = 1.0 if expanded else 0.0
		panel.offset_bottom = -16.0 if expanded else 16.0 + fold.size.y + 8.0
		fold.text = "기획 수치 조정 접기" if expanded else "기획 수치 조정 열기"
	)

func _add_button(parent: Container, title: String) -> Button:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button

func _add_setting(parent: VBoxContainer, key: String, spec: Array) -> void:
	if spec.size() == 1:
		var toggle := CheckBox.new()
		toggle.text = spec[0]
		toggle.focus_mode = Control.FOCUS_NONE
		parent.add_child(toggle)
		_controls[key] = toggle
		toggle.toggled.connect(func(value: bool) -> void: _apply_value(key, value))
		return

	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = spec[0]
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = spec[1]
	spin.max_value = spec[2]
	spin.step = spec[3]
	spin.suffix = spec[4]
	spin.custom_minimum_size.x = 112.0
	row.add_child(spin)
	_controls[key] = spin
	spin.value_changed.connect(func(value: float) -> void: _apply_value(key, value))

func _apply_value(key: String, value: Variant) -> void:
	tuning.set(key, int(value) if tuning.get(key) is int else value)
	if key == "belt_speed" or key == "belt_paused":
		belt.conveyor_speed = tuning.effective_belt_speed()

func _sync_controls() -> void:
	for key in _controls:
		var control: Control = _controls[key]
		if control is CheckBox:
			control.set_pressed_no_signal(tuning.get(key))
		elif control is SpinBox:
			control.set_value_no_signal(tuning.get(key))
	belt.conveyor_speed = tuning.effective_belt_speed()

func _restore_defaults() -> void:
	var defaults := Tuning.new()
	for key in _controls:
		_apply_value(key, defaults.get(key))
	_sync_controls()
	_message.text = "기본값을 적용했습니다."

func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in _controls:
		config.set_value("tuning", key, tuning.get(key))
	var result := config.save(SAVE_PATH)
	_message.text = "저장했습니다." if result == OK else "저장 실패: " + error_string(result)

func _load_settings() -> void:
	var config := ConfigFile.new()
	var result := config.load(SAVE_PATH)
	if result != OK:
		_message.text = "불러오기 실패: " + error_string(result)
		return
	for key in _controls:
		var value: Variant = config.get_value("tuning", key, tuning.get(key))
		var control: Control = _controls[key]
		if control is CheckBox and value is bool:
			_apply_value(key, value)
		elif control is SpinBox and (value is int or value is float) and is_finite(float(value)):
			_apply_value(key, clampf(float(value), control.min_value, control.max_value))
	_sync_controls()
	_message.text = "저장한 값을 불러왔습니다."
