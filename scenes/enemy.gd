extends Area2D
## Nairan enemy: base sprite + animated engine + destruction animation on death.

const EFLEET := "res://assets/Foozle_2DS0013_Void_EnemyFleet_2/Nairan/"
const EN_BASE := EFLEET + "Designs - Base/PNGs/Nairan - %s - Base.png"
const EN_ENGINE := EFLEET + "Engine Effects/PNGs/Nairan - %s - Engine.png"
const EN_DESTR := EFLEET + "Destruction/PNGs/Nairan - %s -  Destruction.png"
const EN_BOLT := EFLEET + "Weapon Effects - Projectiles/PNGs/Nairan - Bolt.png"
const EN_ROCKET := EFLEET + "Weapon Effects - Projectiles/PNGs/Nairan - Rocket.png"
const ENEMIES_JSON := "res://assets/sprites/enemies.json"
const ENEMIES_PNG := "res://assets/sprites/enemies.png"

const DESTR_FRAMES := {64: 16, 128: 18}

var hp := 1
var score_value := 100
var speed := 150.0
var pattern := "straight"
var fire_interval := 0.0
var base_x := 0.0
var t := 0.0
var fire_timer := 0.0
var _ship := "Scout"
var _kit := ""
var _size := 64
var _scale := 0.55
var _base: Sprite2D
var _body: AnimatedSprite2D
var _engine: AnimatedSprite2D
var _flash := 0.0
var _dead := false


func setup(type: Dictionary, pos: Vector2) -> void:
	position = pos
	hp = type.hp
	score_value = type.score
	speed = type.speed
	pattern = type.pattern
	fire_interval = type.get("fire", 0.0)
	_ship = type.get("ship", "")
	_kit = type.get("kit", "")
	_size = type.get("size", 64)
	_scale = type.get("scale", 0.55)
	base_x = pos.x
	z_index = 1
	collision_layer = Game.L_ENEMY
	collision_mask = Game.L_PBULLET

	if _kit != "":
		_body = AnimatedSprite2D.new()
		_body.sprite_frames = Atlas.frames(ENEMIES_JSON, ENEMIES_PNG)
		_body.animation = _kit + "_idle"
		_body.scale = Vector2(_scale, _scale)
		_body.play()
		add_child(_body)
	else:
		_engine = AnimatedSprite2D.new()
		_engine.sprite_frames = Atlas.strip(EN_ENGINE % _ship, _size, _size, 8, 12)
		_engine.scale = Vector2(_scale, _scale)
		_engine.z_index = -1
		_engine.play()
		add_child(_engine)

		_base = Sprite2D.new()
		_base.texture = load(EN_BASE % _ship)
		_base.scale = Vector2(_scale, _scale)
		add_child(_base)

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = _size * 0.5 * _scale * 0.8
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
	Game.add_kill()
	Game.spawn_explosion("explosion_fire_m", position, 1.0)
	Sfx.play("boom_s")
	_drop()
	_spawn_destruction()
	queue_free()


func _spawn_destruction() -> void:
	if _kit != "":
		return
	var d := AnimatedSprite2D.new()
	d.sprite_frames = Atlas.strip(EN_DESTR % _ship, _size, _size, DESTR_FRAMES[_size], 14)
	d.scale = Vector2(_scale, _scale)
	d.position = position
	d.z_index = 2
	d.play()
	Game.world.add_child(d)
	d.animation_finished.connect(d.queue_free)


func _drop() -> void:
	var roll := randf()
	var kind := ""
	if pattern == "shooter" and roll < 0.30:
		kind = "power_up"
	elif roll < 0.08:
		kind = "health"
	elif roll < 0.15:
		kind = "shield"
	elif roll < 0.19:
		kind = "extra_life"
	elif roll < 0.26:
		kind = "rapid_fire"
	if kind != "":
		Game.spawn_pickup(kind, position)


func fire_at_player() -> void:
	var p := Game.player
	var dir := Vector2(0, 1)
	if p != null:
		dir = (p.position - position).normalized()
	var proj := EN_BOLT
	var fw := 45
	var fh := 9
	if _ship == "Torpedo Ship":
		proj = EN_ROCKET
		fw = 36
		fh = 16
	Game.spawn_bullet_frames(Atlas.strip(proj, fw, fh, 1, 1), position, dir, 150.0, Game.L_EBULLET, Game.L_PLAYER, 1, 0.7, true)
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
				fire_at_player()

	if _flash > 0.0:
		_flash -= delta
		if _kit != "":
			_body.modulate = Color(1, 0.4, 0.4)
		else:
			_base.modulate = Color(1, 0.4, 0.4)
	else:
		if _kit != "":
			_body.modulate = Color(1, 1, 1)
		else:
			_base.modulate = Color(1, 1, 1)

	if position.y > ss.y + 80:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_bullet"):
		return
	take_damage(area.damage)
	area.queue_free()