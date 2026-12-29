extends Node2D

const Health = preload("res://scripts/combat_health.gd")
const Hurtbox = preload("res://scripts/combat_hurtbox.gd")
const Projectile = preload("res://scripts/enemy_projectile.gd")
const Tuning = preload("res://scripts/action_tuning.gd")

var tuning: Tuning
var game: Node
var health: Health
var hurtbox: Hurtbox
var fire_time := 1.0
var hit_time := 0.0
var death_time := 0.0
var death_falling := false
var death_velocity_y := 0.0

func _ready() -> void:
	health = Health.new(tuning.flying_hp)
	health.hit.connect(_on_hit)
	health.died.connect(_on_death)
	hurtbox = Hurtbox.new()
	hurtbox.health = health
	hurtbox.team = Hurtbox.Team.MONSTER
	hurtbox.add_rectangle(Vector2(54, 40), Vector2.ZERO)
	add_child(hurtbox)

func _physics_process(delta: float) -> void:
	if not health.is_alive():
		global_position.x -= game.belt.conveyor_speed * delta
		if global_position.x < -64.0 or global_position.y > get_viewport_rect().size.y + 64.0:
			queue_free()
			return
		if death_falling:
			death_velocity_y += 980.0 * delta
			var start := global_position + Vector2(0, 20)
			var end := start + Vector2(0, death_velocity_y * delta)
			var query := PhysicsRayQueryParameters2D.create(start, end, 1)
			var result := get_world_2d().direct_space_state.intersect_ray(query)
			if result.is_empty():
				global_position.y += death_velocity_y * delta
			else:
				global_position.y = result.position.y - 20.0
				death_falling = false
				death_velocity_y = 0.0
			queue_redraw()
			return
		death_time += delta
		queue_redraw()
		if death_time >= tuning.undead_death_flash_duration:
			queue_free()
		return
	hit_time = maxf(0.0, hit_time - delta)
	var player: RunnerCharacter = game.active_player()
	if player != null:
		var horizontal := player.global_position.x - global_position.x
		var distance := absf(horizontal)
		var minimum := minf(tuning.flying_min_distance, tuning.flying_max_distance)
		var maximum := maxf(tuning.flying_min_distance, tuning.flying_max_distance)
		var direction := signf(horizontal)
		if is_zero_approx(direction):
			direction = -1.0
		var move_x := 0.0
		if distance > maximum:
			move_x = direction * minf(tuning.flying_speed * delta, distance - maximum)
		elif distance < minimum:
			move_x = -direction * minf(tuning.flying_speed * delta, minimum - distance)
		var target_y := player.global_position.y - tuning.flying_vertical_offset
		global_position.x += move_x
		global_position.y = move_toward(global_position.y, target_y, tuning.flying_speed * delta)
		global_position = global_position.clamp(Vector2(28, 35), get_viewport_rect().size - Vector2(28, 35))
		fire_time -= delta
		if fire_time <= 0.0:
			var shot := Projectile.new()
			shot.direction = (player.global_position + Vector2(0, -37) - global_position).normalized()
			shot.speed = tuning.flying_projectile_speed
			shot.damage = tuning.flying_damage
			shot.game = game
			shot.position = global_position
			game.projectiles.add_child(shot)
			fire_time = tuning.flying_fire_interval
	queue_redraw()

func _on_hit(_damage: int) -> void:
	hit_time = 0.25

func _on_death() -> void:
	hurtbox.enabled = false
	death_time = 0.0
	death_falling = true
	death_velocity_y = 0.0

func _draw() -> void:
	var color := Color("cb87e3")
	if not health.is_alive() and not death_falling:
		color.a = 0.2 if int(death_time * 10.0) % 2 == 0 else 1.0
	elif hit_time > 0.0:
		color = Color.WHITE
	draw_colored_polygon(PackedVector2Array([Vector2(-27, 0), Vector2(0, -20), Vector2(27, 0), Vector2(0, 20)]), color)
	draw_circle(Vector2.ZERO, 6.0, Color("5c254e"))
	if health.is_alive():
		var bar := Rect2(-30, -35, 60, 6)
		draw_rect(bar.grow(1), Color("10151c"))
		draw_rect(bar, Color("4a1d27"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(health.hp) / health.max_hp, bar.size.y)), Color("f25e68"))
