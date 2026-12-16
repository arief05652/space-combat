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


func ui() -> SpriteFrames:
	return frames(UI_JSON, UI_PNG)