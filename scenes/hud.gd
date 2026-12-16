class_name Hud
extends CanvasLayer
## Heads-up display. Layout lives in scenes/hud.tscn (edit in the editor);
## this script only wires nodes and reacts to Game signals.

@onready var score: PixelText = $Safe/Score
@onready var hi: PixelText = $Safe/Hi
@onready var lives: PixelText = $Safe/Lives
@onready var hp_bar: TextureRect = $Safe/HpBar
@onready var shield_bar: TextureRect = $Safe/ShieldBar
@onready var boss_bar: TextureRect = $Safe/BossBar

# Fill geometry (matches hud.tscn inner rects).
const HP_LEFT := 11.0
const HP_WIDTH := 114.0
const BOSS_LEFT := -118.0
const BOSS_WIDTH := 236.0
@onready var boss_bg: NinePatchRect = $Safe/BossBarBg
@onready var overlay: ColorRect = $Overlay
@onready var dialog: NinePatchRect = $Dialog
@onready var banner: TextureRect = $Banner
@onready var banner_text: PixelText = $BannerText
@onready var pause_btn: TextureButton = $Safe/PauseBtn
@onready var level_text: PixelText = $Safe/LevelText
@onready var retry_btn: TextureButton = $RetryBtn
@onready var menu_btn: TextureButton = $MenuBtn
@onready var resume_btn: TextureButton = $ResumeBtn
@onready var transition: ColorRect = $Transition
@onready var transition_text: PixelText = $TransitionText
@onready var safe: Control = $Safe

# Padding kept clear of the screen edges (notch, gesture bar, thumbs).
const PAD_X := 12.0
const PAD_BOTTOM := 12.0
const MIN_TOP := 24.0
const MIN_BOTTOM := 20.0

var _banner_timer := 0.0


func _fit_safe() -> void:
	var i := ScreenFit.insets(get_viewport().get_visible_rect().size)
	safe.offset_left = i.x + PAD_X
	safe.offset_top = maxf(i.y, MIN_TOP)
	safe.offset_right = -(i.z + PAD_X)
	safe.offset_bottom = -(maxf(i.w, MIN_BOTTOM) + PAD_BOTTOM)


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fit_safe()
	get_viewport().size_changed.connect(_fit_safe)
	pause_btn.pressed.connect(Game.toggle_pause)
	retry_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_retry_normal")
	retry_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_retry_pressed")
	menu_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_menu_normal")
	menu_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_menu_pressed")
	resume_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_resume_normal")
	resume_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_btn_resume_pressed")
	retry_btn.pressed.connect(func() -> void:
		Game.set_state(Game.State.READY)
		get_tree().reload_current_scene())
	menu_btn.pressed.connect(func() -> void:
		Game.set_state(Game.State.READY)
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	resume_btn.pressed.connect(Game.toggle_pause)
	for b in [retry_btn, menu_btn, resume_btn]:
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.ignore_texture_size = true
		b.hide()
	dialog.hide()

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
	overlay.hide()
	banner.hide()
	banner_text.hide()
	boss_bar.hide()
	boss_bg.hide()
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
	hp_bar.offset_right = HP_LEFT + clampf(float(h) / float(Game.max_health), 0.0, 1.0) * HP_WIDTH


func update_shield(s: int) -> void:
	shield_bar.offset_right = HP_LEFT + clampf(float(s) / float(Game.max_shield), 0.0, 1.0) * HP_WIDTH


func _on_wave(n: int) -> void:
	show_banner("", "WAVE %d" % n, "gold")


func _on_boss(ratio: float) -> void:
	boss_bar.show()
	boss_bg.show()
	boss_bar.offset_right = BOSS_LEFT + clampf(ratio, 0.0, 1.0) * BOSS_WIDTH


func show_boss(show: bool) -> void:
	boss_bar.visible = show
	boss_bg.visible = show


func _on_level(n: int) -> void:
	level_text.text = "LV %d" % n
	level_text.show()
	level_text.queue_redraw()


func show_pause(show: bool) -> void:
	overlay.visible = show
	dialog.visible = show
	banner.visible = show
	banner_text.visible = false
	retry_btn.visible = false
	resume_btn.visible = show
	menu_btn.visible = show
	if show:
		banner.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "banner_paused")
		pause_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_iconbtn_play_normal")
		pause_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_iconbtn_play_pressed")
	else:
		pause_btn.texture_normal = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_iconbtn_pause_normal")
		pause_btn.texture_pressed = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, "ion_iconbtn_pause_pressed")


func show_end(banner_frame: String, _text: String) -> void:
	overlay.show()
	dialog.show()
	banner.show()
	banner_text.visible = false
	resume_btn.hide()
	retry_btn.show()
	menu_btn.show()
	banner.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, banner_frame)


func show_stage_transition(text: String) -> void:
	transition.color.a = 0.0
	transition.show()
	transition_text.text = text
	transition_text.set_font_colour("gold")
	transition_text.show()
	transition_text.queue_redraw()
	var t := create_tween()
	t.tween_property(transition, "color:a", 0.85, 0.5)


func hide_stage_transition() -> void:
	var t := create_tween()
	t.tween_property(transition, "color:a", 0.0, 0.4)
	t.tween_callback(func() -> void:
		transition.hide()
		transition_text.hide())


func show_banner(banner_frame: String, text: String, col: String) -> void:
	if banner_frame != "":
		banner.texture = Atlas.tex(Atlas.UI_JSON, Atlas.UI_PNG, banner_frame)
		banner.show()
	banner_text.text = text
	banner_text.set_font_colour(col)
	banner_text.show()
	banner_text.queue_redraw()
	_banner_timer = 2.5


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