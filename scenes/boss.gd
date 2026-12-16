extends Area2D
## Boss: Nairan Dreadnought. 3 phases, each cycling idle -> telegraph -> attack.

const EFLEET := "res://assets/Foozle_2DS0013_Void_EnemyFleet_2/Nairan/"
const EN_BASE := EFLEET + "Designs - Base/PNGs/Nairan - Dreadnought - Base.png"
const EN_ENGINE := EFLEET + "Engine Effects/PNGs/Nairan - Dreadnought - Engine.png"
const EN_DESTR := EFLEET + "Destruction/PNGs/Nairan - Dreadnought -  Destruction.png"
const EN_BOLT := EFLEET + "Weapon Effects - Projectiles/PNGs/Nairan - Bolt.png"

const SIZE := 128
const SCALE := 0.9
const MAX_HP := 160

var hp := MAX_HP
var phase := 1
var phase_t := 0.0
var phase_state := "idle"
var t := 0.0
var _base: Sprite2D
var _engine: AnimatedSprite2D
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
	position = Vector2(ss.x / 2.0, -SIZE * SCALE)

	_engine = AnimatedSprite2D.new()
	_engine.sprite_frames = Atlas.strip(EN_ENGINE, SIZE, SIZE, 8, 12)
	_engine.scale = Vector2(SCALE, SCALE)
	_engine.z_index = -1
	_engine.play()
	add_child(_engine)

	_base = Sprite2D.new()
	_base.texture = load(EN_BASE)
	_base.scale = Vector2(SCALE, SCALE)
	add_child(_base)

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = SIZE * 0.5 * SCALE * 0.85
	cs.shape = sh
	add_child(cs)
	area_entered.connect(_on_area_entered)
	Game.boss_damaged.emit(1.0)
	Sfx.play("warn")


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAY or _dead:
		return
	t += delta
	var ss := get_viewport_rect().size
	if position.y < 110:
		position.y = move_toward(position.y, 110, 36.0 * delta)
		return
	position.x = ss.x / 2.0 + sin(t * 0.8) * (ss.x * 0.24)

	phase_t += delta
	match phase_state:
		"idle":
			if phase_t >= 1.4:
				phase_state = "telegraph"
				phase_t = 0.0
				Sfx.play("warn", 1.5)
		"telegraph":
			if phase_t >= 0.8:
				phase_state = "attack"
				phase_t = 0.0
		"attack":
			if phase_t >= 0.5 and not _fired:
				_fired = true
				do_attack()
			if phase_t >= 1.1:
				phase_state = "idle"
				_fired = false
				phase_t = 0.0

	if _flash > 0.0:
		_flash -= delta
		_base.modulate = Color(1, 0.4, 0.4)
	else:
		_base.modulate = Color(1, 1, 1)


func do_attack() -> void:
	var p := Game.player
	var target := Vector2(0, 1)
	if p != null:
		target = (p.position - position).normalized()
	var origin := position + Vector2(0, SIZE * 0.6 * SCALE)
	match phase:
		1:
			for i in range(-1, 2):
				fire(target.rotated(i * 0.16), origin)
		2:
			for i in range(-2, 3):
				fire(target.rotated(i * 0.13), origin)
			if int(t * 4) % 2 == 0:
				fire(Vector2(0, 1) + Vector2(0.3, 0), origin + Vector2(-SIZE * SCALE * 0.5, 0))
				fire(Vector2(0, 1) + Vector2(-0.3, 0), origin + Vector2(SIZE * SCALE * 0.5, 0))
		3:
			for i in range(-3, 4):
				fire(target.rotated(i * 0.11 + (0.1 if int(t * 4) % 2 == 0 else 0.0)), origin)


func fire(dir: Vector2, origin: Vector2) -> void:
	Game.spawn_bullet_frames(Atlas.strip(EN_BOLT, 45, 9, 1, 1), origin, dir.normalized(), 180.0, Game.L_EBULLET, Game.L_PLAYER, 1, 0.8, true)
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
	Game.spawn_explosion("explosion_plasma", position + Vector2(-40, 10), 1.5)
	Game.spawn_explosion("explosion_void", position + Vector2(44, -6), 1.5)
	var d := AnimatedSprite2D.new()
	d.sprite_frames = Atlas.strip(EN_DESTR, SIZE, SIZE, 18, 14)
	d.scale = Vector2(SCALE, SCALE)
	d.position = position
	d.z_index = 2
	d.play()
	Game.world.add_child(d)
	d.animation_finished.connect(d.queue_free)
	Sfx.play("boom")
	Sfx.play("win", 0.9)
	Game.add_score(2000)
	Game.add_kill()
	Save.add_coins(10)
	Game.boss_cleared.emit()
	Game.set_state(Game.State.WIN)
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_bullet"):
		return
	take_damage(area.damage)
	area.queue_free()