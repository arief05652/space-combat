extends Node
## Cached SpriteFrames + single-frame AtlasTexture access for the kit atlases.
## Reuses the kit's AtlasLoader for SpriteFrames (assets/godot/atlas_loader.gd).

const SPRITES := "res://assets/sprites/"
const UI := "res://assets/ui/"
const FX_JSON := "res://assets/sprites/fx.json"
const FX_PNG := "res://assets/sprites/fx.png"
const UI_JSON := "res://assets/ui/ui.json"
const UI_PNG := "res://assets/ui/ui.png"

var _frames := {}
var _tex := {}


func frames(json_path: String, png_path: String) -> SpriteFrames:
	var key := json_path + "|" + png_path
	if not _frames.has(key):
		_frames[key] = AtlasLoader.load_frames(json_path, png_path)
	return _frames[key]


func tex(json_path: String, png_path: String, frame_name: String) -> AtlasTexture:
	var key := json_path + "|" + png_path + "|" + frame_name
	if not _tex.has(key):
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		var r: Dictionary = data["frames"][frame_name]["frame"]
		var at := AtlasTexture.new()
		at.atlas = load(png_path)
		at.region = Rect2(r["x"], r["y"], r["w"], r["h"])
		_tex[key] = at
	return _tex[key]


func fx() -> SpriteFrames:
	return frames(FX_JSON, FX_PNG)


var _strip := {}

# Builds looping SpriteFrames from a horizontal spritesheet strip of frame_w x frame_h.
func strip(png_path: String, frame_w: int, frame_h: int, count: int, fps := 10.0) -> SpriteFrames:
	var key := "%s|%d|%d|%d" % [png_path, frame_w, frame_h, count]
	if _strip.has(key):
		return _strip[key]
	var tex: Texture2D = load(png_path)
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", true)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * frame_w, 0, frame_w, frame_h)
		sf.add_frame("default", at)
	_strip[key] = sf
	return _strip[key]


func ui() -> SpriteFrames:
	return frames(UI_JSON, UI_PNG)