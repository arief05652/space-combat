class_name PixelText
extends Control
## Draws the kit's 5x7 bitmap font as TextureRect + AtlasTexture per glyph.
## (Immediate-mode draw_texture_rect_region breaks inside CanvasLayer + scaling.)

const FONT_JSON := "res://assets/ui/font_5x7.json"
const FONT_PNG_WHITE := "res://assets/ui/font_5x7_white.png"
const FONT_PNG_GOLD := "res://assets/ui/font_5x7_gold.png"
const FONT_PNG_RED := "res://assets/ui/font_5x7_red.png"
const FONT_PNG_CYAN := "res://assets/ui/font_5x7_cyan.png"

@export var glyph_scale := 1.0: set = set_glyph_scale
@export var char_space := 1
@export var centered := false: set = set_centered
@export var colour := "white"

# Exported so the text written in a .tscn survives the export step (only exported
# properties are serialised into the packed scene).
@export var text := "": set = set_text

var font_png := FONT_PNG_WHITE

var _font := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = JSON.parse_string(FileAccess.get_file_as_string(FONT_JSON))
	_rebuild()


func set_text(v: String) -> void:
	if text == v:
		return
	text = v
	_rebuild()


func set_glyph_scale(v: float) -> void:
	glyph_scale = v
	_rebuild()


func set_centered(v: bool) -> void:
	centered = v
	_rebuild()


func set_font_colour(col: String) -> void:
	match col:
		"gold":
			font_png = FONT_PNG_GOLD
		"red":
			font_png = FONT_PNG_RED
		"cyan":
			font_png = FONT_PNG_CYAN
		_:
			font_png = FONT_PNG_WHITE
	colour = col
	_rebuild()


func text_width() -> float:
	var w := 0
	for c in text:
		if c == " ":
			w += 6 + char_space
			continue
		var g = _font.get("glyphs", {}).get(c)
		if g != null and g.has("advance"):
			w += g["advance"] + char_space
	return maxf(0.0, w - char_space) * glyph_scale


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	if text.is_empty() or _font.is_empty():
		return
	var tex: Texture2D = load(font_png)
	var cursor := 0.0
	if centered:
		cursor = -text_width() / 2.0
	for c in text:
		if c == " ":
			cursor += (6 + char_space) * glyph_scale
			continue
		var g = _font.get("glyphs", {}).get(c)
		if g == null:
			continue
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(g["x"], g["y"], g["w"], g["h"])
		var tr := TextureRect.new()
		tr.texture = at
		tr.position = Vector2(cursor, 0)
		tr.scale = Vector2(glyph_scale, glyph_scale)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		cursor += (g["advance"] + char_space) * glyph_scale