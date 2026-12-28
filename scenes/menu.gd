extends Control
## Main menu: shows the same stage maps as in-game (via Maps), cycling through them
## while the ship flies forward. All nodes live in scenes/menu.tscn; this script
## only places them for the current screen and drives the animation.

const FOZ_ENGINE := "res://assets/Foozle_2DS0011_Void_MainShip/Main Ship/Main Ship - Engine Effects/PNGs/Main Ship - Engines - Base Engine - Idle.png"

const ZONE_INTERVAL := 7.0
const SHIP_FORWARD := 28.0  # px/s the ship flies up = forward

@onready var _bg: Background = $Background
@onready var _title: PixelText = $Title
@onready var _best: PixelText = $Best
@onready var _preview: Node2D = $Preview
@onready var _engine: AnimatedSprite2D = $Preview/Engine

var _zone_idx := 0
var _zone_timer := 0.0


func _ready() -> void:
	Sfx.play_music("menu")
	var s := get_viewport_rect().size
	var top := ScreenFit.insets(s).y
	_title.set_font_colour("gold")
	_title.position = Vector2(s.x / 2.0, top + s.y * 0.12)
	_best.text = "BEST %d" % Game.high_score
	_best.set_font_colour("white")
	_best.position = Vector2(s.x / 2.0, top + s.y * 0.20)
	_preview.position = Vector2(s.x / 2.0, top + s.y * 0.46)
	_engine.sprite_frames = Atlas.strip(FOZ_ENGINE, 48, 48, 3, 12)
	_engine.play("default")
	$StartBtn.position = Vector2(s.x / 2.0 - 64.0, top + s.y * 0.64)
	$StartBtn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://main.tscn"))
	_build_zone()


func _build_zone() -> void:
	_bg.show_map(Maps.map_at(_zone_idx + 1))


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


func _process(delta: float) -> void:
	var ss := get_viewport_rect().size
	_zone_timer += delta
	if _zone_timer >= ZONE_INTERVAL:
		_zone_timer = 0.0
		_change_zone()

	if is_instance_valid(_preview):
		_preview.position.y -= SHIP_FORWARD * delta
		if _preview.position.y < -40:
			_preview.position.y = ss.y + 40
