extends Area2D
## Falling asteroid obstacle: destroyed by player bullets, damages the player on contact.

const AST_BASE := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Asteroids/PNGs/Asteroid 01 - Base.png"
const AST_EXPLODE := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Asteroids/PNGs/Asteroid 01 - Explode.png"
const SIZE := 96
const SCALE := 0.5

var speed := 130.0
var rot_speed := 0.5
var _base: Sprite2D
var _dead := false


func setup(pos: Vector2, spd: float, rot: float) -> void:
	position = pos
	speed = spd
	rot_speed = rot
	z_index = 1
	collision_layer = Game.L_ENEMY
	collision_mask = Game.L_PBULLET
	_base = Sprite2D.new()
	_base.texture = load(AST_BASE)
	_base.scale = Vector2(SCALE, SCALE)
	add_child(_base)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = SIZE * 0.5 * SCALE * 0.7
	cs.shape = sh
	add_child(cs)
	add_to_group("enemies")
	area_entered.connect(_on_area_entered)


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAY:
		return
	position.y += speed * delta
	rotation += rot_speed * delta
	var ss := get_viewport_rect().size
	if position.y > ss.y + 80:
		queue_free()


func take_damage(_dmg: int) -> void:
	die()


func die() -> void:
	if _dead:
		return
	_dead = true
	Game.add_score(30)
	Game.add_kill()
	Save.add_coins(1)
	var d := AnimatedSprite2D.new()
	d.sprite_frames = Atlas.strip(AST_EXPLODE, SIZE, SIZE, 8, 14)
	d.scale = Vector2(SCALE, SCALE)
	d.position = position
	d.z_index = 2
	d.play()
	Game.world.add_child(d)
	d.animation_finished.connect(d.queue_free)
	Sfx.play("boom_s")
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_bullet"):
		take_damage(area.damage)
		area.queue_free()