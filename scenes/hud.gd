class_name Hud
extends CanvasLayer
## Heads-up display. Layout lives in scenes/hud.tscn (edit in the editor);
## this script only wires nodes and reacts to Game signals.

@onready var score: PixelText = $Score
@onready var hi: PixelText = $Hi
@onready var lives: PixelText = $Lives
@onready var hp_bar: TextureProgressBar = $HpBar
@onready var shield_bar: TextureProgressBar = $ShieldBar
@onready var boss_bar: TextureProgressBar = $BossBar
@onready var overlay: ColorRect = $Overlay
@onready var banner: TextureRect = $Banner
@onready var banner_text: PixelText = $BannerText
@onready var pause_btn: TextureButton = $PauseBtn
@onready var coin_icon: TextureRect = $CoinIcon
@onready var coin_text: PixelText = $CoinText
@onready var level_text: PixelText = $LevelText
@onready var retry_btn: TextureButton = $RetryBtn
@onready var shop_btn: TextureButton = $ShopBtn
@onready var menu_btn: TextureButton = $MenuBtn

var _banner_timer := 0.0


func _ready() -> void:
	layer = 10
	pause_btn.pressed.connect(Game.toggle_pause)
	coin_icon.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_icon_coin")
	retry_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_retry_normal")
	retry_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_retry_pressed")
	shop_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_shop_normal")
	shop_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_shop_pressed")
	menu_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_menu_normal")
	menu_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_menu_pressed")
	retry_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	shop_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/shop.tscn"))
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	retry_btn.hide()
	shop_btn.hide()
	menu_btn.hide()

	Game.score_changed.connect(update_score)
	Game.hi_changed.connect(update_hi)
	Game.lives_changed.connect(update_lives)
	Game.health_changed.connect(update_health)
	Game.shield_changed.connect(update_shield)
	Game.wave_changed.connect(_on_wave)
	Game.boss_damaged.connect(_on_boss)
	Game.boss_cleared.connect(func() -> void: show_boss(false))
	Game.state_changed.connect(_on_state)
	Game.level_changed.connect(_on_level)
	Save.coins_changed.connect(_on_coins)
	overlay.hide()
	banner.hide()
	banner_text.hide()
	boss_bar.hide()
	coin_text.text = str(Save.coins)
	_on_level(Game.level)


func update_score(v: int) -> void:
	score.text = "SCORE %d" % v
	score.queue_redraw()


func update_hi(v: int) -> void:
	hi.text = "HI %d" % v
	hi.queue_redraw()


func update_lives(v: int) -> void:
	lives.text = "LIVES %d" % v
	lives.queue_redraw()


func update_health(h: int) -> void:
	hp_bar.max_value = Game.max_health
	hp_bar.value = h


func update_shield(s: int) -> void:
	shield_bar.max_value = Game.max_shield
	shield_bar.value = s


func _on_wave(n: int) -> void:
	show_banner("", "WAVE %d" % n, "gold")


func _on_boss(ratio: float) -> void:
	boss_bar.show()
	boss_bar.value = ratio


func show_boss(show: bool) -> void:
	boss_bar.visible = show


func _on_coins(v: int) -> void:
	coin_text.text = str(v)
	coin_text.queue_redraw()


func _on_level(n: int) -> void:
	if Save.selected == ShipCatalog.FOOZLE:
		level_text.text = "LV %d" % n
		level_text.show()
	else:
		level_text.hide()
	level_text.queue_redraw()


func show_pause(show: bool) -> void:
	overlay.visible = show
	banner.visible = show
	banner_text.visible = show
	retry_btn.visible = false
	shop_btn.visible = false
	menu_btn.visible = false
	if show:
		banner.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "banner_paused")
		banner_text.text = "PAUSED"
		banner_text.set_font_colour("white")
		banner_text.queue_redraw()


func show_end(banner_frame: String, text: String) -> void:
	overlay.show()
	banner.show()
	banner_text.show()
	retry_btn.show()
	shop_btn.show()
	menu_btn.show()
	banner.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, banner_frame)
	banner_text.text = text
	banner_text.set_font_colour("white")
	banner_text.queue_redraw()


func show_banner(banner_frame: String, text: String, col: String) -> void:
	if banner_frame != "":
		banner.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, banner_frame)
		banner.show()
	banner_text.text = text
	banner_text.set_font_colour(col)
	banner_text.show()
	banner_text.queue_redraw()
	_banner_timer = 1.6


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner.hide()
			banner_text.hide()


func _on_state(s: int) -> void:
	if s == Game.State.PAUSED:
		show_pause(true)
	elif s == Game.State.PLAY:
		show_pause(false)
	elif s == Game.State.OVER:
		show_end("banner_game_over", "TAP TO RESTART")
	elif s == Game.State.WIN:
		show_end("banner_stage_clear", "YOU WIN! TAP TO RESTART")