extends Node2D

const Tuning = preload("res://scripts/action_tuning.gd")
const RunnerScript = preload("res://scripts/runner_character.gd")
const Health = preload("res://scripts/combat_health.gd")
const Hurtbox = preload("res://scripts/combat_hurtbox.gd")
const Undead = preload("res://scripts/undead.gd")
const FlyingMonster = preload("res://scripts/flying_monster.gd")
const CombatHUD = preload("res://scripts/combat_hud.gd")

signal hearts_changed(current: int, maximum: int)
signal character_changed(index: int)
enum SurvivalState { ALIVE, DEATH_MOTION, DEATH_FLASH, WAITING, FALLING, GAME_OVER }
const MAX_HEARTS := 5

class PendingAttack:
	var offset: Vector2
	var size: Vector2
	var damage: int

@export_range(0.0, 1.5, 0.1) var swap_cooldown_duration := 1.5
@export_range(0.0, 8.0, 0.5) var dodge_cooldown_duration := 8.0

@onready var party: Node2D = $Party
@onready var belt: Node2D = $EndlessBelt
@onready var camera: Camera2D = $Camera2D
@onready var input_router: Node = $InputRouter
@onready var actions: Node = $PlayerActions
@onready var debug_label: Label = $CanvasLayer/DebugLabel

var tuning := Tuning.new()
var player_health := Health.new(200)
var hearts := MAX_HEARTS
var survival_state := SurvivalState.ALIVE
var survival_time := 0.0
var game_over_ui: Control
var _pending_attacks: Array[PendingAttack] = []
var selected_index := -1
var characters: Array[RunnerCharacter] = []
var _swap_cooldown_left := 0.0
var _dodge_cooldown_left := 0.0
var monsters: Node2D
var projectiles: Node2D
var _spawn_time := 2.0
var _flying_spawn_time := 4.0

func _ready() -> void:
	process_physics_priority = 10
	camera.position = get_viewport_rect().size * 0.5
	_spawn_party()
	monsters = Node2D.new()
	monsters.name = "Monsters"
	add_child(monsters)
	projectiles = Node2D.new()
	projectiles.name = "Projectiles"
	add_child(projectiles)
	var hud := CombatHUD.new()
	hud.game = self
	$CanvasLayer.add_child(hud)
	debug_label.visible = has_node("TuningPanel")
	input_router.tuning = tuning
	actions.tuning = tuning
	input_router.horizontal_axis_changed.connect(_on_horizontal_axis_changed)
	input_router.jump_pressed.connect(_on_jump_pressed)
	input_router.dash_requested.connect(_on_dash_requested)
	input_router.up_jump_requested.connect(_on_up_jump_requested)
	input_router.attack_pressed.connect(_on_attack_pressed)
	input_router.guard_changed.connect(_on_guard_changed)
	input_router.swap_requested.connect(_select_character)
	input_router.skill_pressed.connect(_on_skill_pressed)
	input_router.dodge_pressed.connect(_on_dodge_pressed)
	player_health.died.connect(_on_player_died)
	player_health.hit.connect(_on_player_hit)
	_select_character(0)

func _process(delta: float) -> void:
	belt.conveyor_speed = tuning.effective_belt_speed()
	_swap_cooldown_left = maxf(0.0, _swap_cooldown_left - delta)
	_dodge_cooldown_left = maxf(0.0, _dodge_cooldown_left - delta)
	if selected_index < 0:
		return
	var character := characters[selected_index]
	var dying := survival_state == SurvivalState.DEATH_MOTION or survival_state == SurvivalState.DEATH_FLASH
	character.update_visual(delta, actions.visible_attack_step(), actions.attack_airborne, actions.attack_facing, actions.is_guarding, dying, survival_state == SurvivalState.DEATH_FLASH)
	_update_debug(character)

func active_player() -> RunnerCharacter:
	return characters[selected_index] if selected_index >= 0 and survival_state == SurvivalState.ALIVE and player_health.is_alive() else null

func _physics_process(_delta: float) -> void:
	_update_survival(_delta)
	if active_player() != null:
		_spawn_time -= _delta
		if _spawn_time <= 0.0:
			var undead_count := 0
			for child in monsters.get_children():
				if child.get_script() == Undead:
					undead_count += 1
			if undead_count < tuning.undead_spawn_limit:
				var monster := Undead.new()
				monster.tuning = tuning
				monster.game = self
				monster.position = Vector2(get_viewport_rect().size.x - 80.0, 570.0)
				monsters.add_child(monster)
			_spawn_time = tuning.undead_spawn_interval
		_flying_spawn_time -= _delta
		if _flying_spawn_time <= 0.0:
			var flying_count := 0
			for child in monsters.get_children():
				if child.get_script() == FlyingMonster:
					flying_count += 1
			if flying_count < tuning.flying_spawn_limit:
				var flying := FlyingMonster.new()
				flying.tuning = tuning
				flying.game = self
				flying.position = Vector2(get_viewport_rect().size.x - 80.0, 350.0)
				monsters.add_child(flying)
			_flying_spawn_time = tuning.flying_spawn_interval
	var character := active_player()
	if character != null:
		for attack in _pending_attacks:
			Hurtbox.strike(get_world_2d().direct_space_state, Hurtbox.Team.PLAYER,
				character.global_position + attack.offset, attack.size, attack.damage)
	_pending_attacks.clear()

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
		character.jumped.connect(_on_player_jumped.bind(character))
		var hurtbox := Hurtbox.new()
		hurtbox.health = player_health
		hurtbox.team = Hurtbox.Team.PLAYER
		hurtbox.enabled = false
		hurtbox.damage_modifier = _modify_player_damage.bind(character)
		hurtbox.add_rectangle(Vector2(36.0, 74.0), Vector2(0.0, -37.0))
		character.add_child(hurtbox)
		character.hurtbox = hurtbox
		characters.append(character)

func _on_player_jumped(character: RunnerCharacter) -> void:
	if character != active_player() or monsters == null:
		return
	for monster in monsters.get_children():
		if monster.has_method("follow_player_jump"):
			monster.follow_player_jump(character)

func _modify_player_damage(amount: int, character: RunnerCharacter) -> int:
	if character.is_invulnerable():
		return 0
	return ceili(amount * (1.0 - tuning.guard_reduction)) if actions.is_guarding else amount

func _on_player_hit(_damage: int) -> void:
	var character := active_player()
	if character != null:
		character.show_hit()

func _on_player_died() -> void:
	if survival_state != SurvivalState.ALIVE:
		return
	var character := characters[selected_index]
	survival_state = SurvivalState.DEATH_MOTION
	survival_time = 0.0
	hearts -= 1
	hearts_changed.emit(hearts, MAX_HEARTS)
	_pending_attacks.clear()
	for projectile in projectiles.get_children():
		projectile.queue_free()
	actions.cancel_combat()
	character.cancel_motion()
	character.hurtbox.enabled = false
	character.set_physics_process(false)
	input_router.game_input_enabled = false
	input_router._clear_game_input()

func _update_survival(delta: float) -> void:
	if survival_state == SurvivalState.ALIVE or survival_state == SurvivalState.GAME_OVER:
		return
	var character := characters[selected_index]
	survival_time += delta
	match survival_state:
		SurvivalState.DEATH_MOTION:
			if survival_time >= tuning.player_death_motion_duration:
				survival_state = SurvivalState.DEATH_FLASH
				survival_time = 0.0
		SurvivalState.DEATH_FLASH:
			if survival_time >= tuning.player_death_flash_duration:
				character.visible = false
				survival_time = 0.0
				if hearts == 0:
					_enter_game_over()
				else:
					survival_state = SurvivalState.WAITING
		SurvivalState.WAITING:
			if survival_time >= tuning.player_respawn_delay:
				character.cancel_motion()
				character.global_position = Vector2(tuning.player_respawn_x, tuning.player_respawn_y)
				character.grounded = false
				character.respawn_falling = true
				character.visible = true
				player_health.restore()
				survival_state = SurvivalState.FALLING
				character.set_physics_process(true)
		SurvivalState.FALLING:
			if character.grounded:
				character.respawn_falling = false
				character.hurtbox.enabled = true
				survival_state = SurvivalState.ALIVE
				input_router._clear_game_input()
				input_router.game_input_enabled = true

func _enter_game_over() -> void:
	survival_state = SurvivalState.GAME_OVER
	belt.set_physics_process(false)
	for monster in monsters.get_children():
		monster.set_physics_process(false)
	for projectile in projectiles.get_children():
		projectile.set_physics_process(false)
	var panel := CenterContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	$CanvasLayer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(layout)
	var label := Label.new()
	label.text = "GAME OVER"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 48)
	layout.add_child(label)
	var restart := Button.new()
	restart.text = "다시 시작"
	restart.pressed.connect(func() -> void: get_tree().reload_current_scene())
	layout.add_child(restart)
	restart.grab_focus()
	game_over_ui = panel

func _on_guard_changed(value: bool) -> void:
	if active_player() != null:
		actions.set_guarding(value)

func _on_skill_pressed(slot: int) -> void:
	if active_player() != null:
		actions.request_skill(slot)

func _on_horizontal_axis_changed(axis: float) -> void:
	if active_player() != null:
		characters[selected_index].set_horizontal_axis(axis)

func _on_jump_pressed() -> void:
	if active_player() != null:
		characters[selected_index].request_jump()

func _on_dash_requested(direction: int) -> void:
	if active_player() != null:
		characters[selected_index].request_dash(direction)

func _on_up_jump_requested() -> void:
	if active_player() != null:
		characters[selected_index].request_up_jump()

func _on_attack_pressed() -> void:
	var character := active_player()
	if character != null and actions.request_attack(character.is_airborne(), character.facing):
		var attack := PendingAttack.new()
		attack.size = Vector2(tuning.player_attack_range, tuning.player_attack_height)
		attack.offset = Vector2(attack.size.x * 0.5 * character.facing, -37.0)
		attack.damage = tuning.player_attack_damage
		_pending_attacks.append(attack)

func _on_dodge_pressed() -> void:
	if active_player() == null or _dodge_cooldown_left > 0.0:
		return
	if not characters[selected_index].request_dodge():
		return
	_dodge_cooldown_left = dodge_cooldown_duration
	actions.report_dodge()

func _select_character(index: int) -> void:
	if survival_state != SurvivalState.ALIVE or not player_health.is_alive() or index == selected_index or _swap_cooldown_left > 0.0:
		return
	var is_initial_selection := selected_index < 0
	if selected_index >= 0:
		_pending_attacks.clear()
		characters[index].copy_motion_from(characters[selected_index])
	for i in range(characters.size()):
		var selected := i == index
		characters[i].set_physics_process(selected)
		characters[i].visible = selected
		characters[i].set_selected(selected)
		characters[i].hurtbox.enabled = selected
	selected_index = index
	character_changed.emit(index)
	characters[index].set_horizontal_axis(input_router.horizontal_axis)
	if not is_initial_selection:
		_swap_cooldown_left = swap_cooldown_duration

func _update_debug(character: RunnerCharacter) -> void:
	var world_speed: float = belt.get("conveyor_speed")
	var jump_state := "%d/%d" % [character.jumps_used, character.jump_count_limit]
	var swap_text := "준비" if _swap_cooldown_left <= 0.0 else "%.1f초" % _swap_cooldown_left
	var dodge_text := "준비" if _dodge_cooldown_left <= 0.0 else "%.1f초" % _dodge_cooldown_left
	debug_label.text = "LAST FRONTIER | v1.1 input prototype\n선택: %s (Q/W/E/R) | 교체: %s\n화면 위치: %.1f, %.1f\n화면 수평 속도: %.1f | 벨트 속도: %.1f / 800\n점프: %s | 윗점: %d/%d | 회피: %s | 액션: %s\nFPS: %d\n\n← → 이동/같은 방향 두 번 대시 | ↑ 두 번 윗점 | X 점프/2단 점프 | Z 공격 | C 방어 | Space 회피 | A/S/D/F 스킬" % [character.character_label, swap_text, character.global_position.x, character.global_position.y, character.velocity.x, world_speed, jump_state, character.up_jumps_used, tuning.up_jump_limit, dodge_text, actions.status_text, Engine.get_frames_per_second()]
	debug_label.text += "\n전투 테스트 HP: %d | 하트: %d / %d" % [player_health.hp, hearts, MAX_HEARTS]

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("18232d"))
	for x in range(0, int(viewport_size.x), 160):
		draw_line(Vector2(x, 0.0), Vector2(x, viewport_size.y), Color("20313c"), 1.0)
