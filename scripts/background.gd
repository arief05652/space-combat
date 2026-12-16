class_name Background
extends Node2D
## Parallax star field shared by the menu and the game.
## The sprites live in scenes/background.tscn so the art is visible in the editor;
## this script only assigns the map textures and tiles each layer to the real
## viewport, so there is never a gap on any screen size.

const DIR := "res://assets/backgrounds/%s/%s.png"

# Scroll speed (px/s) per layer, slowest (far) to fastest (near).
@export var speeds := [12.0, 26.0, 48.0, 110.0]
@export var cloud_speed := 80.0
@export var cloud_alpha := 0.5
@export var decor_drift := 8.0
# Planet position as a fraction of the viewport, and its far-away tint.
@export var planet_anchor := Vector2(0.5, 0.1625)
@export var planet_tint := Color(0.38, 0.38, 0.48)
@export var planet_scale := 1.3

@onready var _layers: Array[Sprite2D] = [$Layer0, $Layer1, $Layer2, $Layer3]
@onready var _cloud: Sprite2D = $Cloud
@onready var _planet: AnimatedSprite2D = $Planet
@onready var _decor: Node2D = $Asteroids

var _scroll: Array = []
var _size := Vector2.ZERO


func show_map(map: Dictionary) -> void:
	_size = get_viewport_rect().size
	var zone: String = map.zone
	var names: Array = Maps.ZONE_LAYERS[zone]
	_scroll.clear()
	for i in _layers.size():
		var l := _layers[i]
		l.texture = load(DIR % [zone, names[i]])
		_tile(l)
		_scroll.append([l, speeds[i], float(l.texture.get_height())])

	# The same nebula drawn over the ships: they slip under the cloud, then out of it.
	_cloud.visible = "nebula" in names
	if _cloud.visible:
		_cloud.texture = load(DIR % [zone, "nebula"])
		_cloud.modulate = Color(1, 1, 1, cloud_alpha)
		_tile(_cloud)
		_scroll.append([_cloud, cloud_speed, float(_cloud.texture.get_height())])

	_planet.visible = map.planet != ""
	if _planet.visible:
		_planet.sprite_frames = Atlas.strip(map.planet, 96, 96, Maps.PLANET_FRAMES, 6)
		_planet.position = _size * planet_anchor
		_planet.scale = Vector2(planet_scale, planet_scale)
		_planet.modulate = planet_tint
		_planet.play()

	for a in _decor.get_children():
		a.queue_free()
	for i in map.asteroids:
		var ast := Sprite2D.new()
		ast.texture = load(Maps.ASTEROID)
		var sc := randf_range(0.25, 0.5)
		ast.scale = Vector2(sc, sc)
		ast.position = Vector2(randf_range(20.0, _size.x - 20.0), randf_range(-40.0, _size.y))
		ast.rotation = randf_range(-3.14, 3.14)
		_decor.add_child(ast)


# Region taller than the screen by one texture height, so wrapping is seamless.
func _tile(s: Sprite2D) -> void:
	var th := float(s.texture.get_height())
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, _size.x, _size.y + th)
	s.position = Vector2.ZERO


func _process(delta: float) -> void:
	for e in _scroll:
		var s: Sprite2D = e[0]
		s.position.y += e[1] * delta
		if s.position.y > 0.0:
			s.position.y -= e[2]
	for a in _decor.get_children():
		a.position.y += decor_drift * delta
		if a.position.y > _size.y + 60.0:
			a.position.y = -60.0
