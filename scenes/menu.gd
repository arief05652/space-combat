extends Control
## Main menu: shows the same stage maps as in-game (via Maps), cycling through them
## while the ship flies forward. Background uses the kit zone layers + EnvironmentPack
## planet and asteroid decor.

# Menu scroll is faster than in-game so the "flying forward" feels lively.
const LAYER_SPEEDS := [30.0, 60.0, 95.0, 160.0]
const ZONE_INTERVAL := 7.0
const DECOR_DRIFT := 10.0  # px/s asteroid decor drifts down

const FOZ := "res://assets/Foozle_2DS0011_Void_MainShip/Main Ship/Main Ship - "
const FOZ_BASE := FOZ + "Bases/PNGs/Main Ship - Base - Full health.png"
const FOZ_ENGINE := FOZ + "Engine Effects/PNGs/Main Ship - Engines - Base Engine - Idle.png"

const SHIP_FORWARD := 28.0  # px/s the ship flies up = forward

var _layers: Array = []
var _decor: Array = []
var _preview_node: Node2D
var _bg: Node2D
var _zone_idx := 0
var _zone_timer := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var s := get_viewport_rect().size
	_background(s)
	_title(s)
	_preview(s)
	_buttons(s)


func _background(s: Vector2) -> void:
	var base := ColorRect.new()
	base.color = Color(0.01, 0.01, 0.04)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.z_index = -100  # keep the opaque base behind the negative-z parallax layers
	add_child(base)
	_bg = Node2D.new()
	add_child(_bg)
	_build_zone()


func _build_zone() -> void:
	for child in _bg.get_children():
		child.queue_free()
	_layers.clear()
	_decor.clear()
	var m: Dictionary = Maps.map_at(_zone_idx + 1)
	var zone: String = m.zone
	var names: Array = Maps.ZONE_LAYERS[zone]
	for i in names.size():
		_layers.append(_bg_layer("res://assets/backgrounds/%s/%s.png" % [zone, names[i]], LAYER_SPEEDS[i], -90 + i, Color.WHITE))
	# the same nebula drawn over the ship: it slips under the cloud and out again
	if "nebula" in names:
		_layers.append(_bg_layer("res://assets/backgrounds/%s/nebula.png" % zone, 140.0, 8, Color(1, 1, 1, 0.5)))
	if m.planet != "":
		var planet := AnimatedSprite2D.new()
		planet.sprite_frames = Atlas.strip(m.planet, 96, 96, Maps.PLANET_FRAMES, 6)
		planet.scale = Vector2(1.4, 1.4)
		planet.position = Vector2(get_viewport_rect().size.x / 2.0, get_viewport_rect().size.y * 0.36)
		planet.z_index = -80
		planet.modulate = Color(0.45, 0.45, 0.55)
		planet.play()
		_bg.add_child(planet)
	var ss := get_viewport_rect().size
	for i in m.asteroids:
		var ast := Sprite2D.new()
		ast.texture = load(Maps.ASTEROID)
		var sc := randf_range(0.35, 0.6)
		ast.scale = Vector2(sc, sc)
		ast.position = Vector2(randf_range(20, ss.x - 20), randf_range(-40, ss.y + 40))
		ast.rotation = randf_range(-3.14, 3.14)
		ast.z_index = -75
		_bg.add_child(ast)
		_decor.append(ast)


# One parallax layer sized to the real viewport, so no gaps on any screen.
func _bg_layer(path: String, speed: float, z: int, tint: Color) -> Array:
	var ss := get_viewport_rect().size
	var sp := Sprite2D.new()
	sp.texture = load(path)
	sp.centered = false
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sp.region_enabled = true
	var th := float(sp.texture.get_height())
	sp.region_rect = Rect2(0, 0, ss.x, ss.y + th)
	sp.position = Vector2(0, 0)
	sp.z_index = z
	sp.modulate = tint
	_bg.add_child(sp)
	return [sp, speed, th]


func _change_zone() -> void:
	var bg := _bg
	var tw := create_tween()
	tw.tween_property(bg, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		_zone_idx += 1
		_build_zone()
		bg.modulate.a = 0.0
		var tw2 := create_tween()
		tw2.tween_property(bg, "modulate:a", 1.0, 0.5)
	)


func _title(s: Vector2) -> void:
	var top := ScreenFit.insets(s).y
	var t := PixelText.new()
	t.text = "SPACE COMBAT"
	t.glyph_scale = 2.0
	t.set_font_colour("gold")
	t.centered = true
	t.position = Vector2(s.x / 2.0, top + s.y * 0.12)
	add_child(t)

	var hi := PixelText.new()
	hi.text = "BEST %d" % Game.high_score
	hi.glyph_scale = 1.0
	hi.set_font_colour("white")
	hi.centered = true
	hi.position = Vector2(s.x / 2.0, top + s.y * 0.20)
	add_child(hi)


func _preview(s: Vector2) -> void:
	var ship := Node2D.new()
	ship.position = Vector2(s.x / 2.0, ScreenFit.insets(s).y + s.y * 0.46)
	add_child(ship)
	var engine := AnimatedSprite2D.new()
	engine.sprite_frames = Atlas.strip(FOZ_ENGINE, 48, 48, 3, 12)
	engine.scale = Vector2(2, 2)
	engine.z_index = -1
	engine.play()
	ship.add_child(engine)
	var hull := Sprite2D.new()
	hull.texture = load(FOZ_BASE)
	hull.scale = Vector2(2, 2)
	ship.add_child(hull)
	_preview_node = ship


func _buttons(s: Vector2) -> void:
	var play := TextureButton.new()
	play.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_start_normal")
	play.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_start_pressed")
	play.scale = Vector2(2, 2)
	play.position = Vector2(s.x / 2.0 - 64, ScreenFit.insets(s).y + s.y * 0.64)
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://main.tscn"))
	add_child(play)


func _process(delta: float) -> void:
	var ss := get_viewport_rect().size
	for l in _layers:
		l[0].position.y += l[1] * delta
		if l[0].position.y > 0.0:
			l[0].position.y -= l[2]
	for d in _decor:
		d.position.y += DECOR_DRIFT * delta
		if d.position.y > ss.y + 60:
			d.position.y = -60

	_zone_timer += delta
	if _zone_timer >= ZONE_INTERVAL:
		_zone_timer = 0.0
		_change_zone()

	if is_instance_valid(_preview_node):
		_preview_node.position.y -= SHIP_FORWARD * delta
		if _preview_node.position.y < -40:
			_preview_node.position.y = ss.y + 40