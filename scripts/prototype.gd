extends Node2D

const GroundScript = preload("res://scripts/ground_character.gd")
const AirScript = preload("res://scripts/air_character.gd")

@onready var party: Node2D = $Party
@onready var camera: Camera2D = $Camera2D
@onready var debug_label: Label = $CanvasLayer/DebugLabel

var selected_index := -1
var characters: Array[LFCharacter] = []

func _ready() -> void:
	camera.position = get_viewport_rect().size * 0.5
	_spawn_party()
	_select_character(0)

func _physics_process(_delta: float) -> void:
	for index in range(characters.size()):
		if Input.is_action_just_pressed("select_%d" % (index + 1)):
			_select_character(index)
	_update_debug()

func _process(_delta: float) -> void:
	if selected_index < 0:
		return
	var character := characters[selected_index]
	var viewport_size := get_viewport_rect().size
	character.global_position.x = clampf(character.global_position.x, 24.0, viewport_size.x - 24.0)
	character.global_position.y = clampf(character.global_position.y, 28.0, viewport_size.y - 28.0)

func _spawn_party() -> void:
	var specs := [
		[GroundScript, "전사 (지상)", Color("e66b59")],
		[AirScript, "사수 (공중)", Color("56b9d0")],
		[AirScript, "마법사 (공중)", Color("9874df")],
		[GroundScript, "지원가 (지상)", Color("70ba72")]
	]
	var start_position := Vector2(get_viewport_rect().size.x * 0.25, 570.0)
	for spec in specs:
		var character: LFCharacter = spec[0].new()
		character.character_label = spec[1]
		character.body_color = spec[2]
		character.position = start_position
		character.set_physics_process(false)
		party.add_child(character)
		characters.append(character)

func _select_character(index: int) -> void:
	if index == selected_index:
		return
	if selected_index >= 0:
		var previous := characters[selected_index]
		characters[index].global_position = previous.global_position
		characters[index].velocity = previous.velocity
	for i in range(characters.size()):
		var selected := i == index
		characters[i].set_physics_process(selected)
		characters[i].visible = selected
		characters[i].set_selected(selected)
	selected_index = index

func _update_debug() -> void:
	if selected_index < 0:
		return
	var character := characters[selected_index]
	var state := "달리기"
	if character.movement_type == "Ground":
		if not character.is_on_floor():
			state = "점프/낙하"
		elif Input.is_action_pressed("move_down"):
			state = "숙이기"
	else:
		state = "상승" if character.velocity.y < -1.0 else ("하강" if character.velocity.y > 1.0 else "호버링")
	debug_label.text = "LAST FRONTIER | Phase 1\n선택: %s (F%d)\n타입: %s\n좌표: (%.1f, %.1f)\n속도: X %.1f / Y %.1f\n지면 접촉: %s\n상태: %s\nFPS: %d\n\n← → 좌우 이동 | 지상: ↑/C 점프, ↓ 숙이기 | 공중: ↑↓ 비행" % [character.character_label, selected_index + 1, character.movement_type, character.global_position.x, character.global_position.y, character.velocity.x, character.velocity.y, str(character.is_on_floor()), state, Engine.get_frames_per_second()]

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("18232d"))
	for x in range(0, int(viewport_size.x), 160):
		draw_line(Vector2(x, 0.0), Vector2(x, viewport_size.y), Color("20313c"), 1.0)

