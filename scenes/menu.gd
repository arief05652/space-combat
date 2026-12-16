extends Control
## Main menu: parallax starfield + planet + asteroid decor (EnvironmentPack),
## ship preview, PLAY button and best score.

const ENV_BG := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Backgrounds/PNGs/Split up/"
const PLANET := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Planets/PNGs/Earth-Like planet.png"
const ASTEROID := "res://assets/Foozle_2DS0015_Void_EnvironmentPack/Asteroids/PNGs/Asteroid 01 - Base.png"

# [png path, scroll px/s]; scrolls the 5760x360 panorama horizontally.
const LAYERS := [
	[ENV_BG + "Starry background  - Layer 01 - Solid colour.png", 1.0],
	[ENV_BG + "Starry background  - Layer 03 - Stars.png", 4.0],
	[ENV_BG + "Starry background  - Layer 03 - Stars 2.png", 9.0],
	[ENV_BG + "Starry background - Layer X - Big Star.png", 14.0],
]

const FOZ := "res://assets/Foozle_2DS0011_Void_MainShip/Main Ship/Main Ship - "
const FOZ_BASE := FOZ + "Bases/PNGs/Main Ship - Base - Full health.png"
const FOZ_ENGINE := FOZ + "Engine Effects/PNGs/Main Ship - Engines - Base Engine - Idle.png"

var _layers: Array = []
var _asteroids: Array = []
var _preview_node: Node2D
var _bob := 0.0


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
	# panorama scaled so its height fills the portrait screen
	var scale := s.y / 360.0
	var region_w := s.x / scale
	for pair in LAYERS:
		var sp := Sprite2D.new()
		sp.texture = load(pair[0])
		sp.centered = false
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, region_w, 360)
		sp.scale = Vector2(scale, scale)
		sp.z_index = -1
		add_child(sp)
		_layers.append([sp, region_w, pair[1]])

	# big animated planet decor
	var planet := AnimatedSprite2D.new()
	planet.sprite_frames = Atlas.strip(PLANET, 96, 96, 77, 6)
	planet.scale = Vector2(2.2, 2.2)
	planet.position = Vector2(get_viewport_rect().size.x / 2.0, 140)
	planet.z_index = -1
	planet.play()
	add_child(planet)

	# drifting asteroid decor
	for i in 3:
		var ast := Sprite2D.new()
		ast.texture = load(ASTEROID)
		ast.scale = Vector2(0.3, 0.3)
		ast.position = Vector2(randf_range(20, s.x - 20), randf_range(s.y * 0.5, s.y + 60))
		ast.rotation = randf_range(-3.14, 3.14)
		ast.z_index = -1
		add_child(ast)
		_asteroids.append([ast, randf_range(4, 9)])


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
		l[0].region_rect.position.x += l[2] * delta
		if l[0].region_rect.position.x >= l[1]:
			l[0].region_rect.position.x = 0.0
	for a in _asteroids:
		a[0].position.y -= a[1] * delta
		var s := get_viewport_rect().size
		if a[0].position.y < -60:
			a[0].position.y = s.y + 60
	_bob += delta
	if is_instance_valid(_preview_node):
		_preview_node.position.y = get_viewport_rect().size.y / 2.0 - 40 + sin(_bob * 2.0) * 6.0