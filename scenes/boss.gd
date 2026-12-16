extends Area2D
## Boss (rift_raider). 3 phases, each cycling idle -> telegraph -> attack.

const NAME := "rift_raider"
const MAX_HP := 150

var hp := MAX_HP
var phase := 1
var phase_t := 0.0
var phase_state := "idle"
var t := 0.0
var _sprite: AnimatedSprite2D
var _dead := false
var _flash := 0.0
var _fired := false


func setup() -> void:
	z_index = 1
	collision_layer = Game.L_ENEMY
	collision_mask = Game.L_PBULLET
	add_to_group("enemies")
	add_to_group("boss")
	var ss := get_viewport_rect().size
	position = Vector2(ss.x / 2.0, -80)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Atlas.frames("res://assets/sprites/bosses.json", "res://assets/sprites/bosses.png")
	_sprite.scale = Vector2(2.0, 2.0)
	_sprite.play(_anim("idle"))
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 40.0
	cs.shape = sh
	add_child(cs)
	area_entered.connect(_on_area_entered)
	Game.boss_damaged.emit(1.0)
	Sfx.play("warn")


func _anim(suffix: String) -> String:
	return "%s_p%d_%s" % [NAME, phase, suffix]


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAY or _dead:
		return
	t += delta
	# entrance
	var ss := get_viewport_rect().size
	if position.y < 90:
		position.y = move_toward(position.y, 90, 40.0 * delta)
		return
	# hover
	position.x = ss.x / 2.0 + sin(t * 0.8) * (ss.x * 0.28)

	phase_t += delta
	match phase_state:
		"idle":
			if phase_t >= 1.4:
				phase_state = "telegraph"
				phase_t = 0.0
				_sprite.play(_anim("telegraph"))
				Sfx.play("warn", 1.5)
		"telegraph":
			if phase_t >= 0.8:
				phase_state = "attack"
				phase_t = 0.0
				_sprite.play(_anim("attack"))
		"attack":
			if phase_t >= 0.5 and not _fired:
				_fired = true
				do_attack()
			if phase_t >= 1.1:
				phase_state = "idle"
				_fired = false
				phase_t = 0.0
				_sprite.play(_anim("idle"))

	if _flash > 0.0:
		_flash -= delta
		_sprite.modulate = Color(1, 0.4, 0.4)
	else:
		_sprite.modulate = Color(1, 1, 1)


func do_attack() -> void:
	var p := Game.player
	var target := Vector2(0, 1)
	if p != null:
		target = (p.position - position).normalized()
	var origin := position + Vector2(0, 30)
	match phase:
		1:
			# 3-shot fan aimed at player
			for i in range(-1, 2):
				var dir := target.rotated(i * 0.16)
				fire(dir, origin)
		2:
			# 5-shot fan
			for i in range(-2, 3):
				var dir := target.rotated(i * 0.13)
				fire(dir, origin)
			# homing side shots every other burst
			if int(t * 4) % 2 == 0:
				fire(Vector2(0, 1) + Vector2(0.3, 0), origin + Vector2(-50, 20))
				fire(Vector2(0, 1) + Vector2(-0.3, 0), origin + Vector2(50, 20))
		3:
			# rapid alternating fan
			for i in range(-3, 4):
				var dir := target.rotated(i * 0.11 + (0.1 if int(t * 4) % 2 == 0 else 0.0))
				fire(dir, origin)


func fire(dir: Vector2, origin: Vector2) -> void:
	Game.spawn_bullet("bullet_orb_magenta", origin, dir.normalized(), 170.0, Game.L_EBULLET, Game.L_PLAYER, 1, 1.0, true)
	Sfx.play("shoot2", 0.7)


func take_damage(dmg: int) -> void:
	if _dead:
		return
	hp -= dmg
	_flash = 0.06
	Game.boss_damaged.emit(float(hp) / float(MAX_HP))
	if phase < 3 and hp <= MAX_HP * (3 - phase) / 3.0:
		phase += 1
		Game.spawn_explosion("explosion_shockwave", position, 2.0)
		Sfx.play("boom")
	if hp <= 0:
		die()


func die() -> void:
	_dead = true
	Game.spawn_explosion("explosion_fire_xl", position, 3.0)
	Game.spawn_explosion("explosion_shockwave", position, 2.0)
	Game.spawn_explosion("explosion_plasma", position + Vector2(-30, 10), 1.5)
	Game.spawn_explosion("explosion_void", position + Vector2(34, -6), 1.5)
	Sfx.play("boom")
	Sfx.play("win", 0.9)
	Game.add_score(2000)
	Game.boss_cleared.emit()
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_bullet"):
		return
	take_damage(area.damage)
	area.queue_free()