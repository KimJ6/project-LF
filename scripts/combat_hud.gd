extends Control

const FRAME = preload("res://resource/hud/hud_v2_portrait_with_speedo.png")
const PORTRAIT = preload("res://resource/hud/hud_v2_portrait_fox.png")
const HP_FRAME = preload("res://resource/hud/hud_v2_hpbar_frame_empty.png")
const HP_FILL = preload("res://resource/hud/hud_v2_hpbar_fill.png")
const HEART_FULL = preload("res://resource/hud/hud_v2_heart_full.png")
const HEART_EMPTY = preload("res://resource/hud/hud_v2_heart_empty.png")
const FRAME_SCALE := 0.42
const HUD_SCALE := 2.0 / 3.0
const SPEED_CONVERSION := 100.0 / 170.0

var game: Node
var current_speed := 0.0
var peak_speed := 0.0
var swap_effect := 0.0

func _ready() -> void:
	name = "CombatHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.player_health.hp_changed.connect(_on_health_changed)
	game.hearts_changed.connect(_on_hearts_changed)
	game.character_changed.connect(_on_character_changed)

func _on_health_changed(_current: int, _maximum: int) -> void:
	queue_redraw()

func _on_hearts_changed(_current: int, _maximum: int) -> void:
	queue_redraw()

func _on_character_changed(_index: int) -> void:
	swap_effect = 0.4
	queue_redraw()

func _process(delta: float) -> void:
	current_speed = game.belt.conveyor_speed
	var player: RunnerCharacter = game.active_player()
	if player != null:
		current_speed = maxf(0.0, current_speed + player.get_real_velocity().x)
	peak_speed = maxf(peak_speed, current_speed)
	swap_effect = maxf(0.0, swap_effect - delta)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(16, 12), 0.0, Vector2(HUD_SCALE, HUD_SCALE))
	var origin := Vector2.ZERO
	var frame_outline := PackedVector2Array([
		Vector2(0, 0), Vector2(560, 0), Vector2(560, 35),
		Vector2(536, 70), Vector2(511, 120), Vector2(487, 170),
		Vector2(463, 220), Vector2(439, 270), Vector2(414, 320),
		Vector2(385, 360), Vector2(300, 375), Vector2(275, 453), Vector2(0, 453),
	])
	var frame_points := PackedVector2Array()
	var frame_uv := PackedVector2Array()
	for point in frame_outline:
		frame_points.append(origin + point * FRAME_SCALE)
		frame_uv.append(point / Vector2(560, 453))
	draw_polygon(frame_points, PackedColorArray([Color.WHITE]), frame_uv, FRAME)

	var portrait_points := PackedVector2Array([
		origin + Vector2(236, 53) * FRAME_SCALE,
		origin + Vector2(454, 53) * FRAME_SCALE,
		origin + Vector2(430, 125) * FRAME_SCALE,
		origin + Vector2(337, 300) * FRAME_SCALE,
		origin + Vector2(198, 300) * FRAME_SCALE,
		origin + Vector2(143, 196) * FRAME_SCALE,
	])
	draw_colored_polygon(portrait_points, Color("151b25"))
	if game.selected_index == 0:
		var uv := PackedVector2Array()
		for point in portrait_points:
			var local := (point - origin) / FRAME_SCALE
			uv.append(Vector2((local.x - 143.0) / 311.0, 0.22 + (local.y - 53.0) * 803.0 / 311.0 / 1053.0))
		draw_polygon(portrait_points, PackedColorArray([Color.WHITE]), uv, PORTRAIT)
	if swap_effect > 0.0:
		draw_polyline(PackedVector2Array([portrait_points[0], portrait_points[1], portrait_points[2], portrait_points[3], portrait_points[4], portrait_points[5], portrait_points[0]]), Color(1.0, 0.8, 0.4, swap_effect / 0.4), 3.0, true)

	var bar := Rect2(origin + Vector2(220, 60), Vector2(300, 30))
	draw_texture_rect(HP_FRAME, bar, false)
	var ratio := clampf(float(game.player_health.hp) / float(game.player_health.max_hp), 0.0, 1.0)
	if ratio > 0.0:
		draw_texture_rect_region(HP_FILL, Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Rect2(0, 0, 480 * ratio, 48))
	var font := ThemeDB.fallback_font
	var hp_text := str(game.player_health.hp)
	var text_width := font.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string_outline(font, bar.position + Vector2((bar.size.x - text_width) * 0.5, 22), hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 4, Color.BLACK)
	draw_string(font, bar.position + Vector2((bar.size.x - text_width) * 0.5, 22), hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
	for i in game.MAX_HEARTS:
		var texture := HEART_FULL if i < game.hearts else HEART_EMPTY
		draw_texture_rect(texture, Rect2(origin + Vector2(227 + i * 51, 94), Vector2(46, 46)), false)
	var speed_text := "%d km/h" % roundi(current_speed * SPEED_CONVERSION)
	var peak_text := "MAX %d km/h" % roundi(peak_speed * SPEED_CONVERSION)
	draw_string_outline(font, origin + Vector2(222, 158), speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 3, Color.BLACK)
	draw_string(font, origin + Vector2(222, 158), speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	draw_string_outline(font, origin + Vector2(145, 203), peak_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 3, Color.BLACK)
	draw_string(font, origin + Vector2(145, 203), peak_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffd18c"))
