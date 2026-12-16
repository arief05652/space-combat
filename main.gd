extends Node2D
## Game root: cycling parallax background, procedural stage waves, boss, stage transition.

const PlayerScene := preload("res://scenes/player.tscn")
const HudScene := preload("res://scenes/hud.tscn")
const AsteroidScene := preload("res://scenes/asteroid.tscn")

# Map definitions shared with the main menu (Maps) so both show the same zones.

const ENEMY := {
	"scout": {"ship": "Scout", "hp": 1, "score": 100, "speed": 200, "pattern": "straight", "size": 64, "scale": 0.55},
	"raider": {"ship": "Fighter", "hp": 2, "score": 200, "speed": 150, "pattern": "sine", "size": 64, "scale": 0.55},
	"wasp": {"ship": "Fighter", "hp": 1, "score": 150, "speed": 260, "pattern": "dive", "size": 64, "scale": 0.55},
	"bomber": {"ship": "Bomber", "hp": 5, "score": 400, "speed": 90, "pattern": "shooter", "fire": 2.2, "size": 64, "scale": 0.55},
	"carrier": {"ship": "Frigate", "hp": 8, "score": 600, "speed": 70, "pattern": "shooter", "fire": 2.6, "size": 64, "scale": 0.55},
	# Kit enemies from enemies.png for variety (idle animation from the atlas).
	"drone": {"kit": "scout_drone", "hp": 1, "score": 90, "speed": 240, "pattern": "straight", "size": 32, "scale": 1.05},
	"ram": {"kit": "ram", "hp": 3, "score": 200, "speed": 280, "pattern": "dive", "size": 32, "scale": 1.05},
	"shuriken": {"kit": "shuriken", "hp": 1, "score": 120, "speed": 320, "pattern": "sine", "size": 32, "scale": 1.0},
	"watcher": {"kit": "watcher", "hp": 2, "score": 160, "speed": 150, "pattern": "sine", "size": 32, "scale": 1.05},
	"gunner": {"kit": "gun_pod", "hp": 4, "score": 300, "speed": 120, "pattern": "shooter", "fire": 2.0, "size": 32, "scale": 1.1},
	"corvette": {"kit": "corvette", "hp": 6, "score": 500, "speed": 100, "pattern": "shooter", "fire": 2.4, "size": 32, "scale": 1.15},
}

var hud: Hud
var _base: ColorRect
var player: Node2D
var _layers: Array = []
var _decor: Array = []
var _waves: Array = []
var wi := 0
var spawned := 0
var wtime := 0.0
var _boss_spawned := false
var _asteroid_timer := 0.0
var _over_elapsed := 0.0
const ASTEROID_INTERVAL := 3.5


func _ready() -> void:
	Game.world = self
	_base = ColorRect.new()
	_base.color = Color(0.02, 0.02, 0.06)
	_base.size = get_viewport_rect().size
	_base.z_index = -100
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_base)
	hud = HudScene.instantiate()
	add_child(hud)
	_rebuild_background()
	_spawn_player()
	Game.reset()
	_start_stage()
	Game.boss_cleared.connect(_on_boss_cleared)
	get_viewport().size_changed.connect(_rebuild_background)


# One parallax layer sized to the real viewport, so no gaps on any screen.
func _bg_layer(path: String, speed: float, z: int, tint: Color) -> Array:
	var ss := get_viewport_rect().size
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	var th := float(s.texture.get_height())
	s.region_rect = Rect2(0, 0, ss.x, ss.y + th)
	s.position = Vector2(0, 0)
	s.z_index = z
	s.modulate = tint
	add_child(s)
	return [s, speed, th]


func _rebuild_background() -> void:
	_base.size = get_viewport_rect().size
	for l in _layers:
		l[0].queue_free()
	_layers.clear()
	for d in _decor:
		d.queue_free()
	_decor.clear()
	var m: Dictionary = Maps.map_at(Game.level)
	var zone: String = m.zone
	var names: Array = Maps.ZONE_LAYERS[zone]
	for i in names.size():
		_layers.append(_bg_layer("res://assets/backgrounds/%s/%s.png" % [zone, names[i]], Maps.LAYER_SPEEDS[i], -90 + i, Color.WHITE))
	# the same nebula drawn over the ships: they slip under the cloud, then out of it
	if "nebula" in names:
		_layers.append(_bg_layer("res://assets/backgrounds/%s/nebula.png" % zone, 80.0, 8, Color(1, 1, 1, 0.5)))
	# distant animated planet decor (z 0, under player z 0 added later)
	if m.planet != "":
		var planet := AnimatedSprite2D.new()
		planet.sprite_frames = Atlas.strip(m.planet, 96, 96, Maps.PLANET_FRAMES, 6)
		planet.scale = Vector2(1.3, 1.3)
		planet.position = Vector2(get_viewport_rect().size.x / 2.0, 130)
		planet.z_index = -80
		# dark, blue-grey tint = reads as a planet very far behind the ship
		planet.modulate = Color(0.38, 0.38, 0.48)
		planet.play()
		add_child(planet)
	# drifting asteroid decor (background only)
	var ss := get_viewport_rect().size
	for i in m.asteroids:
		var ast := Sprite2D.new()
		ast.texture = load(Maps.ASTEROID)
		var sc := randf_range(0.25, 0.5)
		ast.scale = Vector2(sc, sc)
		ast.position = Vector2(randf_range(20, ss.x - 20), randf_range(-40, ss.y))
		ast.rotation = randf_range(-3.14, 3.14)
		ast.z_index = -75
		ast.modulate.a = 0.7
		add_child(ast)
		_decor.append(ast)


func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	add_child(player)
	player.setup()


func _start_stage() -> void:
	_waves = _build_waves(Game.level)
	wi = 0
	spawned = 0
	wtime = 0.0
	_boss_spawned = false
	Game.wave_changed.emit(1)


# Higher level = more waves + more enemies per wave (longer, harder stage).
func _build_waves(level: int) -> Array:
	var waves: Array = []
	var wave_count := 3 + level
	for w in range(wave_count):
		var wave: Array = []
		var n := 4 + level + w
		var t := 0.0
		for i in range(n):
			wave.append([t, _pick_enemy(level), randf_range(0.12, 0.88)])
			t += randf_range(0.3, 0.6)
		waves.append(wave)
	return waves


func _pick_enemy(level: int) -> String:
	var pool: Array
	if level >= 5:
		pool = ["scout", "raider", "bomber", "carrier", "wasp", "drone", "gunner", "corvette", "shuriken", "ram", "watcher"]
	elif level >= 4:
		pool = ["scout", "raider", "bomber", "wasp", "drone", "shuriken", "gunner", "watcher", "ram"]
	elif level >= 3:
		pool = ["scout", "raider", "bomber", "wasp", "drone", "shuriken", "ram", "gunner"]
	elif level >= 2:
		pool = ["scout", "raider", "wasp", "drone", "ram", "shuriken"]
	else:
		pool = ["scout", "wasp", "drone", "ram"]
	return pool[randi() % pool.size()]


func _process(delta: float) -> void:
	for l in _layers:
		l[0].position.y += l[1] * delta
		if l[0].position.y > 0.0:
			l[0].position.y -= l[2]

	var ss := get_viewport_rect().size
	for d in _decor:
		d.position.y += 8.0 * delta
		if d.position.y > ss.y + 40:
			d.position.y = -40

	if Game.state == Game.State.OVER:
		_over_elapsed += delta
	else:
		_over_elapsed = 0.0

	if Game.state != Game.State.PLAY or _boss_spawned:
		return
	wtime += delta
	if wi < _waves.size():
		var w: Array = _waves[wi]
		while spawned < w.size() and w[spawned][0] <= wtime:
			_spawn_enemy(w[spawned])
			spawned += 1
		if spawned >= w.size() and not Game.enemies_alive():
			wi += 1
			spawned = 0
			wtime = 0.0
			if wi >= _waves.size():
				_boss_spawned = true
				Game.spawn_boss(Game.level)
			else:
				Game.wave_changed.emit(wi + 1)

	_asteroid_timer += delta
	if _asteroid_timer >= ASTEROID_INTERVAL:
		_asteroid_timer = 0.0
		_spawn_asteroid()


func _spawn_enemy(item: Array) -> void:
	var ss := get_viewport_rect().size
	var type: Dictionary = ENEMY[item[1]].duplicate()
	var l := Game.level
	type.hp = maxi(1, int(type.hp * (1.0 + (l - 1) * 0.20)))
	type.speed = type.speed * (1.0 + (l - 1) * 0.05)
	var pos := Vector2(ss.x * item[2] + randf_range(-14.0, 14.0), -32)
	Game.spawn_enemy(type, pos)


func _spawn_asteroid() -> void:
	var ss := get_viewport_rect().size
	var a := AsteroidScene.instantiate()
	add_child(a)
	a.setup(
		Vector2(randf_range(30.0, ss.x - 30.0), -50),
		randf_range(110.0, 170.0),
		randf_range(-1.2, 1.2)
	)


func _clear_transients() -> void:
	for g in ["enemies", "enemy_bullet", "player_bullet", "pickup", "explosions"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()


# Boss died: ship to top-center, darken, show LEVEL N, change map, then resume.
func _on_boss_cleared() -> void:
	Game.set_state(Game.State.TRANSITION)
	_clear_transients()
	var ss := get_viewport_rect().size
	var t1 := create_tween()
	t1.tween_property(player, "position", Vector2(ss.x / 2.0, 90.0), 1.0)
	t1.tween_callback(func() -> void: player.rotation = 0.0)
	await t1.finished
	hud.show_stage_transition("LEVEL %d" % (Game.level + 1))
	await get_tree().create_timer(1.6).timeout
	Game.set_level(Game.level + 1)
	_rebuild_background()
	_start_stage()
	var t2 := create_tween()
	t2.tween_property(player, "position", Vector2(ss.x / 2.0, ss.y - 60.0), 0.9)
	await t2.finished
	hud.hide_stage_transition()
	Game.set_state(Game.State.PLAY)
	if is_instance_valid(player) and not player.visible:
		player._respawn()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and Game.state in [Game.State.PLAY, Game.State.PAUSED]:
		Game.toggle_pause()
	elif Game.state == Game.State.OVER and _over_elapsed > 1.0:
		# Let the game over screen show for a moment, then tap/click anywhere to restart.
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventScreenTouch and event.pressed):
			get_tree().reload_current_scene()