extends CharacterBody2D

const Health = preload("res://scripts/combat_health.gd")
const Hurtbox = preload("res://scripts/combat_hurtbox.gd")
const Tuning = preload("res://scripts/action_tuning.gd")
const SHEETS := {
	"run": preload("res://resource/sprites/undead/undead_run_6f.png"),
	"attack": preload("res://resource/sprites/undead/undead_attack_3f.png"),
	"hit": preload("res://resource/sprites/undead/undead_hit_2f.png"),
	"death": preload("res://resource/sprites/undead/undead_death_4f.png"),
	"jump": preload("res://resource/sprites/undead/undead_jump_4f.png"),
}
const DEATH_MOTION := 0.6

var tuning: Tuning
var game: Node
var health: Health
var hurtbox: Hurtbox
var facing := -1
var attack_time := 0.0
var attack_hit_time := 0.0
var attack_has_hit := false
var attack_direction := -1
var jump_cooldown := 0.0
var hit_time := 0.0
var death_time := 0.0
var death_falling := false
var follow_jump_requested := false
var sprite: Sprite2D
var pose := ""
var pose_time := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var body := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 18.0
	capsule.height = 90.0
	body.shape = capsule
	body.position.y = -45.0
	add_child(body)
	health = Health.new(tuning.undead_hp)
	health.hp_changed.connect(_on_health_changed)
	health.hit.connect(_on_hit)
	health.died.connect(_on_death)
	hurtbox = Hurtbox.new()
	hurtbox.team = Hurtbox.Team.MONSTER
	hurtbox.health = health
	hurtbox.add_rectangle(Vector2(42, 90), Vector2(0, -45))
	add_child(hurtbox)
	sprite = Sprite2D.new()
	sprite.position.y = -66.0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	_set_pose("run")

func follow_player_jump(player: RunnerCharacter) -> void:
	if health.is_alive() and is_on_floor() and attack_time <= 0.0 and jump_cooldown <= 0.0 and absf(player.global_position.x - global_position.x) <= tuning.undead_follow_jump_distance:
		follow_jump_requested = true

func _obstacle_ahead() -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -20),
		global_position + Vector2(facing * tuning.undead_obstacle_distance, -20), 1, [get_rid()])
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	return not result.is_empty() and result.collider.get_meta("kind", "") == "ground"

func _physics_process(delta: float) -> void:
	if not health.is_alive():
		global_position.x -= game.belt.conveyor_speed * delta
		if global_position.x < -100.0 or global_position.y > get_viewport_rect().size.y + 100.0:
			queue_free()
			return
		if death_falling:
			velocity.y += 980.0 * delta
			move_and_slide()
			if is_on_floor():
				death_falling = false
				velocity = Vector2.ZERO
				pose = ""
			_update_visual(delta)
			return
		death_time += delta
		_update_visual(delta)
		if death_time >= DEATH_MOTION + tuning.undead_death_flash_duration:
			queue_free()
		return
	jump_cooldown = maxf(0.0, jump_cooldown - delta)
	hit_time = maxf(0.0, hit_time - delta)
	var player: RunnerCharacter = game.active_player()
	var grounded := is_on_floor()
	if hit_time > 0.0:
		follow_jump_requested = false
		velocity.x = 0.0
	elif attack_time > 0.0:
		var previous := attack_time
		attack_time = maxf(0.0, attack_time - delta)
		if not attack_has_hit and previous > attack_hit_time and attack_time <= attack_hit_time:
			attack_has_hit = true
			if player != null and grounded:
				Hurtbox.strike(get_world_2d().direct_space_state, Hurtbox.Team.MONSTER,
					global_position + Vector2(attack_direction * tuning.undead_attack_distance * 0.5, -45),
					Vector2(tuning.undead_attack_distance, 90), tuning.undead_damage)
		velocity.x = 0.0
	elif player != null:
		var distance := player.global_position.x - global_position.x
		if absf(distance) > 1.0:
			facing = 1 if distance > 0 else -1
		var should_jump := grounded and jump_cooldown <= 0.0 and (follow_jump_requested or _obstacle_ahead())
		follow_jump_requested = false
		if should_jump:
			velocity.y = -tuning.undead_jump_speed
			jump_cooldown = tuning.undead_jump_cooldown
			grounded = false
		if grounded and absf(distance) <= tuning.undead_attack_distance and absf(player.global_position.y - global_position.y) < 80.0:
			attack_direction = facing
			attack_time = tuning.undead_attack_windup + tuning.undead_attack_recovery
			attack_hit_time = tuning.undead_attack_recovery
			attack_has_hit = false
			velocity.x = 0.0
		else:
			velocity.x = facing * tuning.undead_speed
	else:
		follow_jump_requested = false
		velocity.x = 0.0
	velocity.y += 980.0 * delta
	move_and_slide()
	_update_visual(delta)

func _on_hit(_damage: int) -> void:
	hit_time = tuning.undead_hit_duration
	attack_time = 0.0
	attack_has_hit = true
	follow_jump_requested = false
	pose = ""

func _on_health_changed(_current: int, _maximum: int) -> void:
	queue_redraw()

func _on_death() -> void:
	hurtbox.enabled = false
	attack_time = 0.0
	death_falling = not is_on_floor() or velocity.y < 0.0
	velocity = Vector2(0.0, maxf(velocity.y, 0.0))
	death_time = 0.0
	pose = ""
	queue_redraw()

func _set_pose(value: String) -> void:
	pose = value
	pose_time = 0.0
	sprite.texture = SHEETS[value]
	sprite.hframes = sprite.texture.get_width() / 240
	sprite.frame = 0

func _update_visual(delta: float) -> void:
	var next_pose := "run"
	if death_falling:
		next_pose = "hit"
	elif not health.is_alive():
		next_pose = "death"
	elif hit_time > 0.0:
		next_pose = "hit"
	elif attack_time > 0.0:
		next_pose = "attack"
	elif not is_on_floor():
		next_pose = "jump"
	if next_pose != pose:
		_set_pose(next_pose)
	sprite.flip_h = (attack_direction if attack_time > 0.0 else facing) > 0
	pose_time += delta
	if next_pose == "death":
		sprite.frame = mini(int(death_time / DEATH_MOTION * 4), 3)
	elif next_pose == "attack":
		var duration := tuning.undead_attack_windup + tuning.undead_attack_recovery
		sprite.frame = mini(int((1.0 - attack_time / duration) * 3), 2)
	elif next_pose == "run":
		sprite.frame = int(pose_time * 12.0) % sprite.hframes
	else:
		sprite.frame = mini(int(pose_time * 8.0), sprite.hframes - 1)
	var flashing := hit_time > 0.0 if health.is_alive() or death_falling else death_time >= DEATH_MOTION
	sprite.modulate = Color(0.7, 0.3, 1.0) if flashing and int(pose_time * 12.0) % 2 == 0 else Color.WHITE

func _draw() -> void:
	if health == null or not health.is_alive():
		return
	var bar := Rect2(-30, -115, 60, 6)
	draw_rect(bar.grow(1), Color("10151c"))
	draw_rect(bar, Color("4a1d27"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(health.hp) / health.max_hp, bar.size.y)), Color("f25e68"))
