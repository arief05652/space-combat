extends Node2D
## Game root: parallax background, wave spawner, boss trigger, restart flow.

const PlayerScene := preload("res://scenes/player.tscn")
const HudScene := preload("res://scenes/hud.tscn")
const AsteroidScene := preload("res://scenes/asteroid.tscn")
const BG := "res://assets/backgrounds/nebula_rim/%s.png"

const ENEMY := {
	"scout": {"ship": "Scout", "hp": 1, "score": 100, "speed": 200, "pattern": "straight", "size": 64, "scale": 0.55},
	"raider": {"ship": "Fighter", "hp": 2, "score": 200, "speed": 150, "pattern": "sine", "size": 64, "scale": 0.55},
	"wasp": {"ship": "Fighter", "hp": 1, "score": 150, "speed": 260, "pattern": "dive", "size": 64, "scale": 0.55},
	"bomber": {"ship": "Bomber", "hp": 5, "score": 400, "speed": 90, "pattern": "shooter", "fire": 2.2, "size": 64, "scale": 0.55},
	"carrier": {"ship": "Frigate", "hp": 8, "score": 600, "speed": 70, "pattern": "shooter", "fire": 2.6, "size": 64, "scale": 0.55},
}

# Each wave: [delay_from_wave_start, enemy_key, x_fraction]
const WAVES := [
	[
		[0.0, "scout", 0.2], [0.0, "scout", 0.5], [0.0, "scout", 0.8],
		[0.6, "scout", 0.35], [0.6, "scout", 0.65],
	],
	[
		[0.0, "raider", 0.3], [0.4, "raider", 0.7], [0.8, "raider", 0.15],
		[1.2, "wasp", 0.5], [1.2, "wasp", 0.62], [1.6, "wasp", 0.25], [2.0, "raider", 0.5],
	],
	[
		[0.0, "bomber", 0.5], [1.0, "scout", 0.1], [1.0, "scout", 0.9],
		[1.6, "bomber", 0.2], [2.2, "scout", 0.4], [2.2, "scout", 0.6],
		[2.8, "wasp", 0.5], [3.2, "bomber", 0.8],
	],
	[
		[0.0, "raider", 0.25], [0.5, "carrier", 0.5], [1.0, "raider", 0.75],
		[1.8, "wasp", 0.15], [1.8, "wasp", 0.85], [2.4, "carrier", 0.3],
		[3.0, "raider", 0.5], [3.4, "wasp", 0.6],
	],
	[
		[0.0, "bomber", 0.3], [0.5, "bomber", 0.7], [1.0, "scout", 0.2], [1.0, "scout", 0.8],
		[1.5, "carrier", 0.5], [2.2, "raider", 0.4], [2.2, "raider", 0.6],
		[2.8, "bomber", 0.2], [3.2, "scout", 0.5], [3.6, "wasp", 0.3], [4.0, "bomber", 0.8],
	],
]

var hud: Hud
var player: Node2D
var _layers: Array = []
var wi := 0
var spawned := 0
var wtime := 0.0
var _boss_spawned := false
var _asteroid_timer := 0.0
const ASTEROID_INTERVAL := 2.2


func _ready() -> void:
	Game.world = self
	_build_background()
	hud = HudScene.instantiate()
	add_child(hud)
	_spawn_player()
	Game.reset()
	Game.wave_changed.emit(1)
	get_viewport().size_changed.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.02, 0.02, 0.06))


func _build_background() -> void:
	for pair in [["stars_far", 12.0], ["nebula", 26.0], ["stars_near", 48.0], ["dust", 110.0]]:
		var s := Sprite2D.new()
		s.texture = load(BG % pair[0])
		s.centered = false
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, 320, 1024)
		s.position = Vector2(0, -512)
		s.z_index = _layers.size() + 1
		add_child(s)
		_layers.append([s, pair[1]])


func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	add_child(player)
	player.setup()


func _process(delta: float) -> void:
	for l in _layers:
		l[0].position.y += l[1] * delta
		if l[0].position.y > 0.0:
			l[0].position.y -= 512.0

	if Game.state != Game.State.PLAY or _boss_spawned:
		return
	wtime += delta
	if wi < WAVES.size():
		var w: Array = WAVES[wi]
		while spawned < w.size() and w[spawned][0] <= wtime:
			_spawn_enemy(w[spawned])
			spawned += 1
		if spawned >= w.size() and not Game.enemies_alive():
			wi += 1
			spawned = 0
			wtime = 0.0
			if wi >= WAVES.size():
				_boss_spawned = true
				Game.spawn_boss()
			else:
				Game.wave_changed.emit(wi + 1)

	_asteroid_timer += delta
	if _asteroid_timer >= ASTEROID_INTERVAL:
		_asteroid_timer = 0.0
		_spawn_asteroid()


func _spawn_enemy(item: Array) -> void:
	var ss := get_viewport_rect().size
	var type: Dictionary = ENEMY[item[1]]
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


func restart() -> void:
	for g in ["enemies", "enemy_bullet", "player_bullet", "pickup"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	wi = 0
	spawned = 0
	wtime = 0.0
	_boss_spawned = false
	_asteroid_timer = 0.0
	hud.show_boss(false)
	_spawn_player()
	Game.reset()
	Game.wave_changed.emit(1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and Game.state in [Game.State.PLAY, Game.State.PAUSED]:
		Game.toggle_pause()
	elif Game.state in [Game.State.OVER, Game.State.WIN]:
		if (event is InputEventKey and event.pressed) or (event is InputEventScreenTouch and event.pressed):
			restart()