extends Control
## Shop: FOOZLE hero ship (free, owned) + 99 kit hull variants. Buy with coins, select to use.

const FOZ_BASE := "res://assets/Foozle_2DS0011_Void_MainShip/Main Ship/Main Ship - Bases/PNGs/Main Ship - Base - Full health.png"
const SHIPS_JSON := "res://assets/sprites/ships.json"
const SHIPS_PNG := "res://assets/sprites/ships.png"

var _coin: PixelText
var _cards := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var s := get_viewport_rect().size

	_background()

	var back := TextureButton.new()
	back.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_menu_normal")
	back.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_menu_pressed")
	back.position = Vector2(8, 8)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	add_child(back)

	var title := PixelText.new()
	title.text = "SHOP"
	title.glyph_scale = 2.0
	title.set_font_colour("gold")
	title.centered = true
	title.position = Vector2(s.x / 2.0, 12)
	add_child(title)

	var icon := TextureRect.new()
	icon.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_icon_coin")
	icon.position = Vector2(s.x - 52, 12)
	icon.size = Vector2(9, 9)
	add_child(icon)
	_coin = PixelText.new()
	_coin.set_font_colour("gold")
	_coin.position = Vector2(s.x - 38, 10)
	add_child(_coin)
	Save.coins_changed.connect(_on_coins)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(4, 34)
	scroll.size = Vector2(s.x - 8, s.y - 38)
	add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	var ids: Array[String] = [ShipCatalog.FOOZLE]
	ids.append_array(ShipCatalog.all_kit_ids())
	for id in ids:
		grid.add_child(_card(id))

	_refresh()


func _background() -> void:
	var base := ColorRect.new()
	base.color = Color(0.05, 0.05, 0.1)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)


func _card(id: String) -> Control:
	var b := TextureButton.new()
	b.custom_minimum_size = Vector2(100, 116)
	b.focus_mode = Control.FOCUS_NONE
	b.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_panel_dark")

	var preview := TextureRect.new()
	preview.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	preview.position = Vector2(26, 6)
	preview.size = Vector2(48, 48)
	preview.texture = _preview_tex(id)
	b.add_child(preview)

	var lab := PixelText.new()
	lab.glyph_scale = 1.0
	lab.centered = true
	lab.position = Vector2(0, 74)
	lab.size = Vector2(100, 20)
	b.add_child(lab)

	b.pressed.connect(_on_card.bind(id))
	_cards[id] = lab
	return b


func _preview_tex(id: String) -> Texture2D:
	if id == ShipCatalog.FOOZLE:
		return load(FOZ_BASE)
	var key := ShipCatalog.preview_key(id)
	return Atlas.tex(SHIPS_JSON, SHIPS_PNG, key)


func _on_card(id: String) -> void:
	if Save.is_owned(id):
		Save.select(id)
		Sfx.play("pickup")
	elif Save.buy(id):
		Sfx.play("powerup")
	else:
		Sfx.play("hit")
	_refresh()


func _refresh() -> void:
	for id in _cards:
		var lab: PixelText = _cards[id]
		if Save.selected == id:
			lab.text = "SELECTED"
			lab.set_font_colour("cyan")
		elif Save.is_owned(id):
			lab.text = "OWNED"
			lab.set_font_colour("white")
		else:
			lab.text = str(ShipCatalog.price(id))
			lab.set_font_colour("gold")
		lab.queue_redraw()


func _on_coins(v: int) -> void:
	_coin.text = str(v)
	_coin.queue_redraw()