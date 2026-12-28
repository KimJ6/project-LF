extends Node2D

const Tuning = preload("res://scripts/action_tuning.gd")
const RunnerScript = preload("res://scripts/runner_character.gd")

@export_range(0.0, 1.5, 0.1) var swap_cooldown_duration := 1.5
@export_range(0.0, 8.0, 0.5) var dodge_cooldown_duration := 8.0

@onready var party: Node2D = $Party
@onready var belt: Node2D = $EndlessBelt
@onready var camera: Camera2D = $Camera2D
@onready var input_router: Node = $InputRouter
@onready var actions: Node = $PlayerActions
@onready var debug_label: Label = $CanvasLayer/DebugLabel

var tuning := Tuning.new()
var selected_index := -1
var characters: Array[RunnerCharacter] = []
var _swap_cooldown_left := 0.0
var _dodge_cooldown_left := 0.0

func _ready() -> void:
	camera.position = get_viewport_rect().size * 0.5
	_spawn_party()
	input_router.tuning = tuning
	actions.tuning = tuning
	input_router.horizontal_axis_changed.connect(_on_horizontal_axis_changed)
	input_router.jump_pressed.connect(_on_jump_pressed)
	input_router.dash_requested.connect(_on_dash_requested)
	input_router.up_jump_requested.connect(_on_up_jump_requested)
	input_router.attack_pressed.connect(_on_attack_pressed)
	input_router.guard_changed.connect(actions.set_guarding)
	input_router.swap_requested.connect(_select_character)
	input_router.skill_pressed.connect(actions.request_skill)
	input_router.dodge_pressed.connect(_on_dodge_pressed)
	_select_character(0)

func _process(delta: float) -> void:
	_swap_cooldown_left = maxf(0.0, _swap_cooldown_left - delta)
	_dodge_cooldown_left = maxf(0.0, _dodge_cooldown_left - delta)
	if selected_index < 0:
		return
	var character := characters[selected_index]
	var viewport_size := get_viewport_rect().size
	character.global_position.x = clampf(character.global_position.x, 24.0, viewport_size.x - 24.0)
	character.global_position.y = clampf(character.global_position.y, 28.0, viewport_size.y - 28.0)
	character.update_visual(delta, actions.visible_attack_step(), actions.attack_airborne, actions.attack_facing, actions.is_guarding)
	_update_debug(character)

func _spawn_party() -> void:
	var specs := [
		["브레이커 1", Color("e66b59")],
		["슈터 2", Color("56b9d0")],
		["에어리얼 3", Color("9874df")],
		["브레이커 4", Color("70ba72")]
	]
	var start_position := Vector2(get_viewport_rect().size.x * 0.25, 570.0)
	for spec in specs:
		var character: RunnerCharacter = RunnerScript.new()
		character.character_label = spec[0]
		character.body_color = spec[1]
		character.tuning = tuning
		character.position = start_position
		character.set_physics_process(false)
		party.add_child(character)
		characters.append(character)

func _on_horizontal_axis_changed(axis: float) -> void:
	if selected_index >= 0:
		characters[selected_index].set_horizontal_axis(axis)

func _on_jump_pressed() -> void:
	if selected_index >= 0:
		characters[selected_index].request_jump()

func _on_dash_requested(direction: int) -> void:
	if selected_index >= 0:
		characters[selected_index].request_dash(direction)

func _on_up_jump_requested() -> void:
	if selected_index >= 0:
		characters[selected_index].request_up_jump()

func _on_attack_pressed() -> void:
	if selected_index >= 0:
		var character := characters[selected_index]
		actions.request_attack(character.is_airborne(), character.facing)

func _on_dodge_pressed() -> void:
	if selected_index < 0 or _dodge_cooldown_left > 0.0:
		return
	if not characters[selected_index].request_dodge():
		return
	_dodge_cooldown_left = dodge_cooldown_duration
	actions.report_dodge()

func _select_character(index: int) -> void:
	if index == selected_index or _swap_cooldown_left > 0.0:
		return
	var is_initial_selection := selected_index < 0
	if selected_index >= 0:
		characters[index].copy_motion_from(characters[selected_index])
	for i in range(characters.size()):
		var selected := i == index
		characters[i].set_physics_process(selected)
		characters[i].visible = selected
		characters[i].set_selected(selected)
	selected_index = index
	characters[index].set_horizontal_axis(input_router.horizontal_axis)
	if not is_initial_selection:
		_swap_cooldown_left = swap_cooldown_duration

func _update_debug(character: RunnerCharacter) -> void:
	var world_speed: float = belt.get("conveyor_speed")
	var jump_state := "%d/%d" % [character.jumps_used, character.jump_count_limit]
	var swap_text := "준비" if _swap_cooldown_left <= 0.0 else "%.1f초" % _swap_cooldown_left
	var dodge_text := "준비" if _dodge_cooldown_left <= 0.0 else "%.1f초" % _dodge_cooldown_left
	debug_label.text = "LAST FRONTIER | v1.1 input prototype\n선택: %s (Q/W/E/R) | 교체: %s\n화면 위치: %.1f, %.1f\n화면 수평 속도: %.1f | 벨트 속도: %.1f / 800\n점프: %s | 윗점: %d/%d | 회피: %s | 액션: %s\nFPS: %d\n\n← → 이동/같은 방향 두 번 대시 | ↑ 두 번 윗점 | X 점프/2단 점프 | Z 공격 | C 방어 | Space 회피 | A/S/D/F 스킬" % [character.character_label, swap_text, character.global_position.x, character.global_position.y, character.velocity.x, world_speed, jump_state, character.up_jumps_used, tuning.up_jump_limit, dodge_text, actions.status_text, Engine.get_frames_per_second()]

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("18232d"))
	for x in range(0, int(viewport_size.x), 160):
		draw_line(Vector2(x, 0.0), Vector2(x, viewport_size.y), Color("20313c"), 1.0)


