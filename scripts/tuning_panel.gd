extends CanvasLayer

@onready var prototype: Node = get_parent()
@onready var belt: Node = prototype.get_node("EndlessBelt")

var _belt_speed: SpinBox
var _movement_speed: SpinBox
var _dash_speed: SpinBox
var _dash_distance: SpinBox
var _drift_toggle: CheckBox
var _message: Label

func _ready() -> void:
	_build_panel()
	call_deferred("_sync_from_prototype")

func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -374.0
	panel.offset_right = -16.0
	panel.offset_top = 16.0
	panel.offset_bottom = 352.0
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "기획 수치 실시간 조정"
	heading.add_theme_font_size_override("font_size", 18)
	layout.add_child(heading)

	_belt_speed = _add_spin_row(layout, "맵 벨트 속도 (최대 800)", 0.0, 800.0, 10.0, " px/s")
	_movement_speed = _add_spin_row(layout, "캐릭터 좌우 속도", 0.0, 2000.0, 10.0, " px/s")
	_dash_speed = _add_spin_row(layout, "대시 속도", 0.0, 3000.0, 10.0, " px/s")
	_dash_distance = _add_spin_row(layout, "대시 거리", 0.0, 500.0, 5.0, " px")
	_belt_speed.value_changed.connect(_on_belt_speed_changed)
	_movement_speed.value_changed.connect(_on_movement_speed_changed)
	_dash_speed.value_changed.connect(_on_dash_speed_changed)
	_dash_distance.value_changed.connect(_on_dash_distance_changed)

	_drift_toggle = CheckBox.new()
	_drift_toggle.text = "무입력 시 벨트에 밀려 뒤로 이동"
	_drift_toggle.focus_mode = Control.FOCUS_NONE
	layout.add_child(_drift_toggle)
	_drift_toggle.toggled.connect(_on_drift_toggled)

	_message = Label.new()
	_message.text = "수치 칸을 클릭해 키보드로 입력하거나 마우스 화살표/휠로 조절하세요. 수치 입력 중에는 게임 조작 키가 적용되지 않습니다. 대시 거리는 다음 대시부터 적용됩니다."
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_message)

func _add_spin_row(parent: VBoxContainer, title: String, minimum: float, maximum: float, step: float, suffix: String) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = step
	spin.suffix = suffix
	spin.editable = true
	spin.focus_mode = Control.FOCUS_ALL
	spin.custom_minimum_size.x = 112.0
	row.add_child(spin)
	return spin

func _sync_from_prototype() -> void:
	_belt_speed.value = belt.conveyor_speed
	var characters: Array = prototype.get("characters")
	if characters.is_empty():
		return
	var first: RunnerCharacter = characters[0]
	_movement_speed.value = first.movement_speed
	_dash_speed.value = first.dash_speed
	_dash_distance.value = first.dash_distance
	_drift_toggle.button_pressed = first.drift_backward_without_input

func _on_belt_speed_changed(value: float) -> void:
	belt.conveyor_speed = value
	for character in _characters():
		character.belt_speed = value

func _on_movement_speed_changed(value: float) -> void:
	for character in _characters():
		character.movement_speed = value

func _on_dash_speed_changed(value: float) -> void:
	for character in _characters():
		character.dash_speed = value

func _on_dash_distance_changed(value: float) -> void:
	for character in _characters():
		character.dash_distance = value

func _on_drift_toggled(enabled: bool) -> void:
	for character in _characters():
		character.drift_backward_without_input = enabled

func _characters() -> Array:
	return prototype.get("characters")



