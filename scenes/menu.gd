extends Control
## Main menu: title, selected-ship preview, PLAY / SHOP, coin balance.

const BG := "res://assets/backgrounds/nebula_rim/%s.png"
const FOZ_BASE := "res://assets/Foozle_2DS0011_Void_MainShip/Main Ship/Main Ship - Bases/PNGs/Main Ship - Base - Full health.png"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var s := get_viewport_rect().size

	_bg()

	var title := _text("SPACE COMBAT", "gold", 2.0)
	title.centered = true
	title.position = Vector2(s.x / 2.0, 70)

	var coin_icon := TextureRect.new()
	coin_icon.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_icon_coin")
	coin_icon.position = Vector2(s.x - 60, 10)
	coin_icon.size = Vector2(9, 9)
	add_child(coin_icon)
	var coin := _text(str(Save.coins), "gold", 1.0)
	coin.position = Vector2(s.x - 46, 8)

	_preview(s)

	var play := _btn("ion_btn_start", Vector2(s.x / 2.0 - 32, 270))
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://main.tscn"))
	var shop := _btn("ion_btn_shop", Vector2(s.x / 2.0 - 32, 320))
	shop.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/shop.tscn"))


func _bg() -> void:
	var s := get_viewport_rect().size
	var base := ColorRect.new()
	base.color = Color(0.02, 0.02, 0.06)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	for pair in [["stars_far", 8.0], ["nebula", 22.0]]:
		var sp := Sprite2D.new()
		sp.texture = load(BG % pair[0])
		sp.centered = false
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, 320, 1024)
		sp.position = Vector2(0, -512)
		sp.z_index = -1
		add_child(sp)


func _text(t: String, colour: String, scale: float) -> PixelText:
	var p := PixelText.new()
	p.text = t
	p.glyph_scale = scale
	p.set_font_colour(colour)
	add_child(p)
	return p


func _btn(name: String, pos: Vector2) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, name + "_normal")
	b.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, name + "_pressed")
	b.position = pos
	add_child(b)
	return b


func _preview(s: Vector2) -> void:
	var sp := Sprite2D.new()
	sp.scale = Vector2(2, 2)
	sp.position = Vector2(s.x / 2.0, 150)
	if Save.selected == ShipCatalog.FOOZLE:
		sp.texture = load(FOZ_BASE)
	else:
		var key := ShipCatalog.preview_key(Save.selected)
		sp.texture = Atlas.tex("res://assets/sprites/ships.json", "res://assets/sprites/ships.png", key)
	add_child(sp)

	var name_t := _text(Save.selected.replace("_", " "), "white", 1.0)
	name_t.centered = true
	name_t.position = Vector2(s.x / 2.0, 210)