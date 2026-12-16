extends Area2D
## Enemy with a handful of movement/fire patterns.

var hp := 1
var score_value := 100
var speed := 150.0
var pattern := "straight"
var fire_interval := 0.0
var base_x := 0.0
var t := 0.0
var fire_timer := 0.0
var _radius := 11.0
var _base_anim := ""
var _sprite: AnimatedSprite2D
var _flash := 0.0
var _dead := false


func setup(type: Dictionary, pos: Vector2) -> void:
	position = pos
	hp = type.hp
	score_value = type.score
	speed = type.speed
	pattern = type.pattern
	fire_interval = type.get("fire", 0.0)
	_base_anim = type.anim
	base_x = pos.x
	z_index = 1
	collision_layer = Game.L_ENEMY
	collision_mask = Game.L_PBULLET
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Atlas.frames("res://assets/sprites/enemies.json", "res://assets/sprites/enemies.png")
	_sprite.animation = _base_anim + "_idle"
	_sprite.play()
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = _radius
	cs.shape = sh
	add_child(cs)
	add_to_group("enemies")
	area_entered.connect(_on_area_entered)


func take_damage(dmg: int) -> void:
	if _dead:
		return
	hp -= dmg
	_flash = 0.08
	if hp <= 0:
		die()
	else:
		Sfx.play("hit", 1.3)


func die() -> void:
	_dead = true
	Game.add_score(score_value)
	Game.spawn_explosion("explosion_fire_m", position, 1.0)
	Sfx.play("boom_s")
	_drop()
	queue_free()


func _drop() -> void:
	var roll := randf()
	var kind := ""
	if pattern == "shooter" and roll < 0.5:
		kind = "power_up"
	elif roll < 0.16:
		kind = "health"
	elif roll < 0.30:
		kind = "shield"
	elif roll < 0.38:
		kind = "extra_life"
	elif roll < 0.52:
		kind = "rapid_fire"
	if kind != "":
		Game.spawn_pickup(kind, position)


func fire_at_player() -> void:
	var p := Game.player
	var dir := Vector2(0, 1)
	if p != null:
		dir = (p.position - position).normalized()
	Game.spawn_bullet("bullet_orb_magenta", position, dir, 150.0, Game.L_EBULLET, Game.L_PLAYER, 1, 1.0, true)
	Game.spawn_explosion("muzzle_round_magenta", position + Vector2(0, 8), 0.5)
	Sfx.play("shoot2", 0.8)


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAY:
		return
	t += delta
	var ss := get_viewport_rect().size
	var p := Game.player
	match pattern:
		"straight":
			position.y += speed * delta
		"sine":
			position.y += speed * delta
			position.x = base_x + sin(t * 3.0) * 42.0
		"dive":
			if p != null:
				position.x = move_toward(position.x, p.position.x, 55.0 * delta)
			position.y += speed * delta
		"shooter":
			position.y += speed * delta
			fire_timer += delta
			if fire_interval > 0.0 and fire_timer >= fire_interval:
				fire_timer = 0.0
				_sprite.play(_base_anim + "_attack")
				fire_at_player()

	if _flash > 0.0:
		_flash -= delta
		_sprite.modulate = Color(1, 0.4, 0.4)
	else:
		_sprite.modulate = Color(1, 1, 1)

	if position.y > ss.y + 40:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_bullet"):
		return
	take_damage(area.damage)
	area.queue_free()