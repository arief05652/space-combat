class_name PixelText
extends Control
## Draws text using the kit's 5x7 bitmap font atlas (Godot 4 has no BitmapFont).

const FONT_JSON := "res://assets/ui/font_5x7.json"
const FONT_PNG_WHITE := "res://assets/ui/font_5x7_white.png"
const FONT_PNG_GOLD := "res://assets/ui/font_5x7_gold.png"
const FONT_PNG_RED := "res://assets/ui/font_5x7_red.png"
const FONT_PNG_CYAN := "res://assets/ui/font_5x7_cyan.png"

@export var text := ""
@export var glyph_scale := 1.0
@export var char_space := 1
@export var centered := false
@export var colour := "white"

var font_png := FONT_PNG_WHITE

var _font := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = JSON.parse_string(FileAccess.get_file_as_string(FONT_JSON))
	set_font_colour(colour)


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
	queue_redraw()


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


func _draw() -> void:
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
		var src := Rect2(g["x"], g["y"], g["w"], g["h"])
		var dst := Rect2(cursor, 0, g["w"] * glyph_scale, g["h"] * glyph_scale)
		draw_texture_rect_region(tex, dst, src, Color(1, 1, 1, 1))
		cursor += (g["advance"] + char_space) * glyph_scale