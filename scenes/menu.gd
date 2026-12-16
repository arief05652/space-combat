extends Control
## Main menu: background cycles between the stage map zones (like in-game) while the
## ship flies forward, plus PLAY button and best score.

# Map zones cycle so the menu background keeps changing.
const ZONE_ORDER := ["nebula_rim", "gas_giant", "asteroid_belt", "dead_station"]
const ZONE_LAYERS := {
	"nebula_rim": ["stars_far", "nebula", "stars_near", "dust"],
	"gas_giant": ["stars_far", "nebula", "stars_near", "dust"],
	"asteroid_belt": ["stars_far", "nebula", "stars_near", "asteroid_silhouettes"],
	"dead_station": ["stars_far", "nebula", "stars_near", "structure"],
}
const LAYER_SPEEDS := [30.0, 60.0, 95.0, 160.0]
const ZONE_INTERVAL := 7.0

const ASTEROID := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Asteroids/PNGs/Asteroid 01 - Base.png"

const FOZ := "res://assets/Foozle_2DS0011_Void_MainShip/Main Ship/Main Ship - "
const FOZ_BASE := FOZ + "Bases/PNGs/Main Ship - Base - Full health.png"
const FOZ_ENGINE := FOZ + "Engine Effects/PNGs/Main Ship - Engines - Base Engine - Idle.png"

const SHIP_FORWARD := 28.0  # px/s the ship flies up = forward

var _layers: Array = []
var _asteroids: Array = []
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
	add_child(base)
	_bg = Node2D.new()
	add_child(_bg)
	_build_zone()

	for i in 3:
		var ast := Sprite2D.new()
		ast.texture = load(ASTEROID)
		ast.scale = Vector2(0.3, 0.3)
		ast.position = Vector2(randf_range(20, s.x - 20), randf_range(s.y * 0.5, s.y + 60))
		ast.rotation = randf_range(-3.14, 3.14)
		add_child(ast)
		_asteroids.append([ast, randf_range(4, 9)])


func _build_zone() -> void:
	for child in _bg.get_children():
		child.queue_free()
	_layers.clear()
	var zone: String = ZONE_ORDER[_zone_idx % ZONE_ORDER.size()]
	var names: Array = ZONE_LAYERS[zone]
	for i in names.size():
		var sp := Sprite2D.new()
		sp.texture = load("res://assets/backgrounds/%s/%s.png" % [zone, names[i]])
		sp.centered = false
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, 320, 1024)
		sp.position = Vector2(0, -512)
		sp.z_index = _layers.size() + 1
		_bg.add_child(sp)
		_layers.append([sp, LAYER_SPEEDS[i]])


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
	var t := PixelText.new()
	t.text = "SPACE COMBAT"
	t.glyph_scale = 2.0
	t.set_font_colour("gold")
	t.centered = true
	t.position = Vector2(s.x / 2.0, 56)
	add_child(t)

	var hi := PixelText.new()
	hi.text = "BEST %d" % Game.high_score
	hi.glyph_scale = 1.0
	hi.set_font_colour("white")
	hi.centered = true
	hi.position = Vector2(s.x / 2.0, 96)
	add_child(hi)


func _preview(s: Vector2) -> void:
	var ship := Node2D.new()
	ship.position = Vector2(s.x / 2.0, 240)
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
	play.position = Vector2(s.x / 2.0 - 64, 320)
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://main.tscn"))
	add_child(play)


func _process(delta: float) -> void:
	for l in _layers:
		l[0].position.y += l[1] * delta
		if l[0].position.y > 0.0:
			l[0].position.y -= 512.0

	_zone_timer += delta
	if _zone_timer >= ZONE_INTERVAL:
		_zone_timer = 0.0
		_change_zone()

	for a in _asteroids:
		a[0].position.y -= a[1] * delta
		var s := get_viewport_rect().size
		if a[0].position.y < -60:
			a[0].position.y = s.y + 60

	if is_instance_valid(_preview_node):
		_preview_node.position.y -= SHIP_FORWARD * delta
		var s := get_viewport_rect().size
		if _preview_node.position.y < -40:
			_preview_node.position.y = s.y + 40