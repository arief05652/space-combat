extends Area2D
## One bullet, reused for player and enemy shots. Direction/layer from setup().

var vel := Vector2.ZERO
var damage := 1
var is_enemy := false
var life := 4.0


func setup(anim: String, pos: Vector2, dir: Vector2, speed: float, layer: int, mask: int, dmg: int, scale_mul := 1.0, enemy := false) -> void:
	setup_frames(Atlas.fx(), anim, pos, dir, speed, layer, mask, dmg, scale_mul, enemy)


func setup_frames(frames: SpriteFrames, anim: String, pos: Vector2, dir: Vector2, speed: float, layer: int, mask: int, dmg: int, scale_mul := 1.0, enemy := false) -> void:
	position = pos
	vel = dir * speed
	damage = dmg
	is_enemy = enemy
	collision_layer = layer
	collision_mask = mask
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	if frames.has_animation(anim):
		s.animation = anim
	s.scale = Vector2(scale_mul, scale_mul)
	# Static first frame: projectiles like "Big Space Gun" loop an expanding blast
	# that reads as an explosion; a single compact frame is cleaner.
	s.frame = 0
	s.stop()
	add_child(s)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 6.0 * scale_mul
	cs.shape = sh
	add_child(cs)
	add_to_group("enemy_bullet" if is_enemy else "player_bullet")
	area_entered.connect(_on_area_entered)


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAY:
		return
	position += vel * delta
	life -= delta
	var ss := get_viewport_rect().size
	if life <= 0.0 or position.y < -40 or position.y > ss.y + 40 or position.x < -40 or position.x > ss.x + 40:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if is_enemy:
		if area.has_method("take_damage") and area.is_in_group("player"):
			area.take_damage(damage)
			queue_free()
	else:
		if area.has_method("take_damage") and area.is_in_group("enemies"):
			area.take_damage(damage)
			queue_free()