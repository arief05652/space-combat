extends Area2D
## Player ship. Two modes:
##  - Foozle (default): detailed hull + engine fx + weapon + shield; endless in-run levels change look.
##  - Kit: one of the 99 sprite variants with banking anims.

const FOZ := "res://assets/Foozle_2DS0011_Void_MainShip/Main Ship/Main Ship - "
const FOZ_BASE := FOZ + "Bases/PNGs/Main Ship - Base - %s.png"
const FOZ_ENGINE := FOZ + "Engine Effects/PNGs/Main Ship - Engines - %s Engine - Idle.png"
const FOZ_WEAPON := FOZ + "Weapons/PNGs/Main Ship - Weapons - %s.png"
const FOZ_SHIELD := FOZ + "Shields/PNGs/Main Ship - Shields - %s.png"
const FOZ_PROJ := "res://assets/Foozle_2DS0011_Void_MainShip/Main ship weapons/PNGs/Main ship weapon - Projectile - %s.png"

const ENGINE_ORDER := ["Base", "Burst", "Big Pulse", "Supercharged"]
const ENGINE_FRAMES := {"Base": 3, "Burst": 7, "Big Pulse": 4, "Supercharged": 4}
const WEAPON_ORDER := ["Auto Cannon", "Big Space Gun", "Rockets", "Zapper"]
const WEAPON_FRAMES := {"Auto Cannon": 7, "Big Space Gun": 12, "Rockets": 17, "Zapper": 14}
const WEAPON_PROJ := ["Auto cannon bullet", "Big Space Gun", "Rocket", "Zapper"]
const WEAPON_PROJ_FRAMES := {"Auto cannon bullet": 4, "Big Space Gun": 10, "Rocket": 3, "Zapper": 8}
const SHIELD_ORDER := ["Front Shield", "Front and Side Shield", "Round Shield", "Invincibility Shield"]
const SHIELD_FRAMES := {"Front": 10, "Front and Side": 6, "Round": 12, "Invincibility": 10}
const HULL_TEXTURES := ["Full health", "Slight damage", "Very damaged", "Damaged"]

var speed := 210.0
var fire_cooldown := 0.16
var weapon_level := 1
var is_foozle := true

var _fire_timer := 0.0
var _invuln := 0.0
var _touch_index := -1
var _rapid := 0.0
var _dead := false
var _weapon_timer := 0.0

var _hull_tex := {}
var _hull: Sprite2D
var _engine_fx: AnimatedSprite2D
var _weapon: AnimatedSprite2D
var _shield: AnimatedSprite2D
var _kit: AnimatedSprite2D
var _engine_tier := -1
var _weapon_tier := -1
var _shield_tier := -1


func setup() -> void:
	z_index = 0
	var ss := get_viewport_rect().size
	position = Vector2(ss.x / 2.0, ss.y - 60)
	collision_layer = Game.L_PLAYER
	collision_mask = Game.L_ENEMY | Game.L_EBULLET | Game.L_PICKUP
	add_to_group("player")
	Game.player = self

	is_foozle = Save.selected == ShipCatalog.FOOZLE
	if is_foozle:
		_build_foozle()
	else:
		_build_kit(Save.selected)

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 12.0
	cs.shape = sh
	add_child(cs)
	area_entered.connect(_on_area_entered)
	Game.health_changed.connect(_update_hull)
	Game.level_changed.connect(_on_level_changed)
	tree_exiting.connect(func() -> void:
		Game.health_changed.disconnect(_update_hull)
		Game.level_changed.disconnect(_on_level_changed)
	)
	reset_health()


func _build_foozle() -> void:
	for name in HULL_TEXTURES:
		_hull_tex[name] = load(FOZ_BASE % name)

	_engine_fx = AnimatedSprite2D.new()
	_engine_fx.z_index = -1
	add_child(_engine_fx)

	_hull = Sprite2D.new()
	add_child(_hull)

	_weapon = AnimatedSprite2D.new()
	_weapon.z_index = 1
	add_child(_weapon)

	_shield = AnimatedSprite2D.new()
	_shield.z_index = 2
	_shield.visible = false
	add_child(_shield)

	_apply_tiers()
	_update_hull(Game.health)


func _build_kit(selected: String) -> void:
	_kit = AnimatedSprite2D.new()
	_kit.sprite_frames = Atlas.frames("res://assets/sprites/ships.json", "res://assets/sprites/ships.png")
	_kit.animation = selected + "_idle"
	_kit.play()
	add_child(_kit)


func _engine_tier_of() -> int:
	return int(((Game.level - 1) / 2)) % ENGINE_ORDER.size()


func _weapon_tier_of() -> int:
	return int(((Game.level - 1) / 3)) % WEAPON_ORDER.size()


func _shield_tier_of() -> int:
	return mini(int((Game.level - 1) / 4), SHIELD_ORDER.size() - 1)


func _apply_tiers() -> void:
	var et := _engine_tier_of()
	var wt := _weapon_tier_of()
	var st := _shield_tier_of()
	var engine_changed := et != _engine_tier
	var weapon_changed := wt != _weapon_tier
	_engine_tier = et
	_weapon_tier = wt
	_shield_tier = st
	if engine_changed:
		var e: String = ENGINE_ORDER[et]
		_engine_fx.sprite_frames = Atlas.strip(FOZ_ENGINE % e, 48, 48, ENGINE_FRAMES[e], 12)
		_engine_fx.play("default")
	if weapon_changed:
		var w: String = WEAPON_ORDER[wt]
		_weapon.sprite_frames = Atlas.strip(FOZ_WEAPON % w, 48, 48, WEAPON_FRAMES[w], 12)
		_weapon.stop()
		_weapon.frame = 0
	_apply_shield()


func _apply_shield() -> void:
	var show := Game.shield > 0
	_shield.visible = show
	if show:
		var s: String = SHIELD_ORDER[_shield_tier]
		_shield.sprite_frames = Atlas.strip(FOZ_SHIELD % s, 64, 64, SHIELD_FRAMES[s], 8)
		_shield.play("default")


func _update_hull(_hp: int) -> void:
	if not is_foozle:
		return
	var r := float(Game.health) / float(Game.max_health)
	var idx := 0
	if r <= 0.0:
		idx = 3
	elif r < 0.34:
		idx = 2
	elif r < 0.67:
		idx = 1
	_hull.texture = _hull_tex[HULL_TEXTURES[idx]]


func _on_level_changed(_level: int) -> void:
	if is_foozle:
		_apply_tiers()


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
	modulate = Color(1, 0.5, 0.5)
	get_tree().create_timer(0.12).timeout.connect(func() -> void:
		if is_instance_valid(self):
			modulate = Color(1, 1, 1)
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

	if is_foozle:
		rotation = clampf(mv.x * 0.06, -0.2, 0.2)
		if _weapon_timer > 0.0:
			_weapon_timer -= delta
			if _weapon_timer <= 0.0:
				_weapon.stop()
				_weapon.frame = 0
	else:
		_bank(mv.x)

	if _invuln > 0.0:
		_invuln -= delta
		visible = int(_invuln * 10) % 2 == 0
	else:
		visible = true

	if Game.enemies_alive():
		var cd := fire_cooldown * (0.6 if _rapid > 0.0 else 1.0)
		_fire_timer += delta
		if _fire_timer >= cd:
			_fire_timer = 0.0
			_fire()

	if _rapid > 0.0:
		_rapid -= delta


func _bank(vx: float) -> void:
	if _kit == null:
		return
	var bank := "idle"
	if vx < -0.3:
		bank = "bl1" if absf(vx) < 0.7 else "bl2"
	elif vx > 0.3:
		bank = "br1" if absf(vx) < 0.7 else "br2"
	var want := Save.selected + "_" + bank
	if _kit.animation != want:
		_kit.play(want)


func _fire() -> void:
	var muzzle := position + Vector2(0, -24)
	if is_foozle:
		_fire_foozle(muzzle)
		return
	_fire_kit(muzzle)


func _fire_foozle(muzzle: Vector2) -> void:
	var proj: String = WEAPON_PROJ[_weapon_tier]
	var frames := Atlas.strip(FOZ_PROJ % proj, 32, 32, WEAPON_PROJ_FRAMES[proj], 20)
	Game.spawn_bullet_frames(frames, muzzle, Vector2(0, -1), 430.0, Game.L_PBULLET, Game.L_ENEMY, 1)
	_weapon.play("default")
	_weapon_timer = 0.1
	Sfx.play("shoot", 1.0 + randf_range(-0.05, 0.05))


func _fire_kit(muzzle: Vector2) -> void:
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