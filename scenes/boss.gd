extends Area2D
## Nairan boss, parametrized by level: small->big ships, HP + difficulty scale up.

const EFLEET := "res://assets/Foozle_2DS0013_Void_EnemyFleet_2/Nairan/"
const EN_BASE := EFLEET + "Designs - Base/PNGs/Nairan - %s - Base.png"
const EN_ENGINE := EFLEET + "Engine Effects/PNGs/Nairan - %s - Engine.png"
const EN_DESTR := EFLEET + "Destruction/PNGs/Nairan - %s -  Destruction.png"
const EN_BOLT := EFLEET + "Weapon Effects - Projectiles/PNGs/Nairan - Bolt.png"

# Level -> boss: ship, texture frame size, on-screen scale, base HP (before +40/level).
const BOSS_ROSTER := [
	{"ship": "Fighter", "size": 64, "scale": 1.3, "base_hp": 45.0},
	{"ship": "Bomber", "size": 64, "scale": 1.3, "base_hp": 75.0},
	{"ship": "Frigate", "size": 64, "scale": 1.5, "base_hp": 120.0},
	{"ship": "Battlecruiser", "size": 128, "scale": 0.95, "base_hp": 170.0},
	{"ship": "Dreadnought", "size": 128, "scale": 1.0, "base_hp": 220.0},
]

var _ship := "Fighter"
var _size := 64
var _scale := 1.0
var _base_hp := 45.0
var hp := 45.0
var phase := 1
var phase_t := 0.0
var phase_state := "idle"
var t := 0.0
var _base: Sprite2D
var _engine: AnimatedSprite2D
var _flash_mat: ShaderMaterial
var _dead := false
var _flash := 0.0
var _fired := false


func setup(level: int) -> void:
	var cfg: Dictionary = BOSS_ROSTER[mini(level - 1, BOSS_ROSTER.size() - 1)]
	_ship = cfg.ship
	_size = cfg.size
	_scale = cfg.scale
	_base_hp = cfg.base_hp + (level - 1) * 60.0
	hp = _base_hp

	z_index = 1
	collision_layer = Game.L_ENEMY
	collision_mask = Game.L_PBULLET
	add_to_group("enemies")
	add_to_group("boss")
	var ss := get_viewport_rect().size
	position = Vector2(ss.x / 2.0, -_size * _scale)

	_engine = AnimatedSprite2D.new()
	_engine.sprite_frames = Atlas.strip(EN_ENGINE % _ship, _size, _size, 8, 12)
	_engine.scale = Vector2(_scale, _scale)
	_engine.z_index = -1
	_engine.play()
	add_child(_engine)

	_base = Sprite2D.new()
	_base.texture = load(EN_BASE % _ship)
	_base.scale = Vector2(_scale, _scale)
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = preload("res://shaders/flash.gdshader")
	_base.material = _flash_mat
	add_child(_base)

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = _size * 0.5 * _scale * 0.85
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
			if phase_t >= 1.0:
				phase_state = "telegraph"
				phase_t = 0.0
				Sfx.play("warn", 1.5)
		"telegraph":
			if phase_t >= 0.6:
				phase_state = "attack"
				phase_t = 0.0
		"attack":
			if phase_t >= 0.4 and not _fired:
				_fired = true
				do_attack()
			if phase_t >= 0.9:
				phase_state = "idle"
				_fired = false
				phase_t = 0.0

	if _flash > 0.0:
		_flash -= delta
	_flash_mat.set_shader_parameter("flash", clampf(_flash / 0.12, 0.0, 1.0))


func do_attack() -> void:
	var p := Game.player
	var target := Vector2(0, 1)
	if p != null:
		target = (p.position - position).normalized()
	var origin := position + Vector2(0, _size * 0.6 * _scale)
	match phase:
		1:
			for i in range(-1, 2):
				fire(target.rotated(i * 0.16), origin)
		2:
			for i in range(-2, 3):
				fire(target.rotated(i * 0.13), origin)
			if int(t * 4) % 2 == 0:
				fire(Vector2(0, 1) + Vector2(0.3, 0), origin + Vector2(-_size * _scale * 0.5, 0))
				fire(Vector2(0, 1) + Vector2(-0.3, 0), origin + Vector2(_size * _scale * 0.5, 0))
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
	_flash = 0.12
	Game.boss_damaged.emit(hp / _base_hp)
	if phase < 3 and hp <= _base_hp * (3 - phase) / 3.0:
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
	var destr_path := EN_DESTR % _ship
	if ResourceLoader.exists(destr_path):
		var d := AnimatedSprite2D.new()
		var tex: Texture2D = load(destr_path)
		var frames := maxi(1, int(tex.get_width() / _size))
		d.sprite_frames = Atlas.strip(destr_path, _size, _size, frames, 14)
		d.sprite_frames.set_animation_loop("default", false)
		d.scale = Vector2(_scale, _scale)
		d.position = position
		d.z_index = 2
		d.play()
		d.add_to_group("explosions")
		Game.world.add_child(d)
		d.animation_finished.connect(d.queue_free)
	Sfx.play("boom")
	Sfx.play("win", 0.9)
	Game.add_score(2000)
	Game.add_kill()
	Game.boss_cleared.emit()
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("player_bullet"):
		return
	take_damage(area.damage)
	area.queue_free()