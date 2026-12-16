extends Area2D
## Player ship: move (keyboard + touch drag), banking anim, auto-fire when enemies are on screen.

const SHIP := "delta_wing"
const COLOUR := "azure"

var speed := 210.0
var fire_cooldown := 0.16
var weapon_level := 1
var _fire_timer := 0.0
var _invuln := 0.0
var _touch_index := -1
var _sprite: AnimatedSprite2D
var _rapid := 0.0
var _dead := false


func setup() -> void:
	z_index = 0
	var ss := get_viewport_rect().size
	position = Vector2(ss.x / 2.0, ss.y - 60)
	collision_layer = Game.L_PLAYER
	collision_mask = Game.L_ENEMY | Game.L_EBULLET | Game.L_PICKUP
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Atlas.frames("res://assets/sprites/ships.json", "res://assets/sprites/ships.png")
	_sprite.animation = SHIP + "_" + COLOUR + "_idle"
	_sprite.play()
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 10.0
	cs.shape = sh
	add_child(cs)
	add_to_group("player")
	Game.player = self
	area_entered.connect(_on_area_entered)
	reset_health()


func reset_health() -> void:
	Game.set_health(Game.max_health)
	Game.set_shield(0)


func add_weapon_level() -> void:
	weapon_level = mini(weapon_level + 1, 3)


func rapid_fire(dur: float) -> void:
	_rapid = dur


func take_damage(n: int) -> void:
	if _invuln > 0.0 or _dead:
		return
	if Game.shield > 0:
		Game.set_shield(Game.shield - 1)
		_flash()
		Sfx.play("hit", 0.8)
	else:
		Game.set_health(Game.health - n)
		_flash()
		Sfx.play("hit")
		if Game.health <= 0:
			die()


func _flash() -> void:
	_sprite.modulate = Color(1, 0.5, 0.5)
	get_tree().create_timer(0.12).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_sprite.modulate = Color(1, 1, 1)
	)


func die() -> void:
	_dead = true
	visible = false
	Game.spawn_explosion("explosion_fire_xl", position, 1.5)
	Sfx.play("boom")
	Game.lose_life()
	if Game.state == Game.State.PLAY:
		_respawn()


func _respawn() -> void:
	var ss := get_viewport_rect().size
	await get_tree().create_timer(1.0).timeout
	if Game.state != Game.State.PLAY:
		return
	position = Vector2(ss.x / 2.0, ss.y - 60)
	visible = true
	_dead = false
	_invuln = 2.0
	reset_health()


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAY:
		return
	if _dead:
		return
	var ss := get_viewport_rect().size
	var mv := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	position += mv * speed * delta
	position.x = clampf(position.x, 16, ss.x - 16)
	position.y = clampf(position.y, 16, ss.y - 16)

	_bank(mv.x)

	if _invuln > 0.0:
		_invuln -= delta
		_sprite.visible = int(_invuln * 10) % 2 == 0
	else:
		_sprite.visible = true

	# Auto-fire only while enemies/boss are on screen.
	if Game.enemies_alive():
		var cd := fire_cooldown * (0.6 if _rapid > 0.0 else 1.0)
		_fire_timer += delta
		if _fire_timer >= cd:
			_fire_timer = 0.0
			_fire()

	if _rapid > 0.0:
		_rapid -= delta


func _bank(vx: float) -> void:
	var bank := "idle"
	if vx < -0.3:
		bank = "bl1" if absf(vx) < 0.7 else "bl2"
	elif vx > 0.3:
		bank = "br1" if absf(vx) < 0.7 else "br2"
	var want := SHIP + "_" + COLOUR + "_" + bank
	if _sprite.animation != want:
		_sprite.play(want)


func _fire() -> void:
	var muzzle := position + Vector2(0, -14)
	var anim := "bullet_needle_cyan"
	match weapon_level:
		1:
			Game.spawn_bullet(anim, muzzle, Vector2(0, -1), 430.0, Game.L_PBULLET, Game.L_ENEMY, 1)
		2:
			Game.spawn_bullet("bullet_needle_cyan", muzzle, Vector2(0, -1), 430.0, Game.L_PBULLET, Game.L_ENEMY, 1)
			Game.spawn_bullet("bullet_crescent_cyan", muzzle + Vector2(4, 0), Vector2(0.25, -1).normalized(), 400.0, Game.L_PBULLET, Game.L_ENEMY, 1)
			Game.spawn_bullet("bullet_crescent_cyan", muzzle - Vector2(4, 0), Vector2(-0.25, -1).normalized(), 400.0, Game.L_PBULLET, Game.L_ENEMY, 1)
		_:
			Game.spawn_bullet("bullet_needle_cyan", muzzle, Vector2(0, -1), 430.0, Game.L_PBULLET, Game.L_ENEMY, 1)
			Game.spawn_bullet("bullet_crescent_cyan", muzzle + Vector2(8, 2), Vector2(0.45, -1).normalized(), 380.0, Game.L_PBULLET, Game.L_ENEMY, 1)
			Game.spawn_bullet("bullet_crescent_cyan", muzzle - Vector2(8, 2), Vector2(-0.45, -1).normalized(), 380.0, Game.L_PBULLET, Game.L_ENEMY, 1)
			Game.spawn_bullet("bullet_orb_cyan", muzzle + Vector2(0, 6), Vector2(0, -1), 360.0, Game.L_PBULLET, Game.L_ENEMY, 1, 0.8)
	Game.spawn_explosion("muzzle_round_cyan", muzzle, 0.6)
	Sfx.play("shoot", 1.0 + randf_range(-0.05, 0.05))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			position += event.relative
			var ss := get_viewport_rect().size
			position.x = clampf(position.x, 16, ss.x - 16)
			position.y = clampf(position.y, 16, ss.y - 16)


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_bullet"):
		take_damage(area.damage)
		area.queue_free()
	elif area.is_in_group("enemies"):
		take_damage(1)
		if not area.is_in_group("boss"):
			area.die()
	elif area.is_in_group("pickup"):
		Game.apply_pickup(area.kind)
		area.queue_free()