extends Node
## Global game state + spawn helpers. Main sets Game.world to its root node.

signal score_changed(value: int)
signal lives_changed(value: int)
signal hi_changed(value: int)
signal state_changed(state: int)
signal wave_changed(wave: int)
signal health_changed(hp: int)
signal shield_changed(s: int)
signal boss_damaged(ratio: float)
signal boss_cleared
signal level_changed(level: int)

enum State { READY, PLAY, PAUSED, TRANSITION, OVER, WIN }

const L_PLAYER := 1
const L_ENEMY := 2
const L_PBULLET := 3
const L_EBULLET := 4
const L_PICKUP := 5

const BulletScene := preload("res://scenes/bullet.tscn")
const ExplosionScene := preload("res://scenes/explosion.tscn")
const PickupScene := preload("res://scenes/pickup.tscn")
const EnemyScene := preload("res://scenes/enemy.tscn")
const BossScene := preload("res://scenes/boss.tscn")

var state: int = State.READY
var score := 0
const MAX_LIVES := 3
var lives := MAX_LIVES
var kills := 0
var level := 1
var high_score := 0
var health := 3
var max_health := 3
var shield := 0
var max_shield := 2
var world: Node2D
var player: Node2D


const HI_FILE := "user://space_combat_hi.txt"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_high_score()


func _load_high_score() -> void:
	if FileAccess.file_exists(HI_FILE):
		high_score = int(FileAccess.get_file_as_string(HI_FILE).strip_edges())


func _save_high_score() -> void:
	if high_score > 0:
		FileAccess.open(HI_FILE, FileAccess.WRITE).store_string(str(high_score))


# --- state ---
func reset() -> void:
	score = 0
	lives = MAX_LIVES
	kills = 0
	level = 1
	health = max_health
	shield = 0
	score_changed.emit(score)
	lives_changed.emit(lives)
	health_changed.emit(health)
	shield_changed.emit(shield)
	hi_changed.emit(high_score)
	level_changed.emit(level)
	set_state(State.PLAY)


func set_state(s: int) -> void:
	state = s
	# The tree is only paused while the game itself is paused, so leaving the
	# pause screen never leaves a frozen scene behind.
	get_tree().paused = s == State.PAUSED
	state_changed.emit(s)


func toggle_pause() -> void:
	if state == State.PLAY:
		set_state(State.PAUSED)
	elif state == State.PAUSED:
		set_state(State.PLAY)


# --- score / lives / health ---
func add_score(n: int) -> void:
	score += n
	if score > high_score:
		high_score = score
		_save_high_score()
		hi_changed.emit(high_score)
	score_changed.emit(score)


func add_kill() -> void:
	kills += 1


func set_level(n: int) -> void:
	level = maxi(1, n)
	level_changed.emit(level)


func add_life() -> void:
	lives = mini(lives + 1, MAX_LIVES)
	lives_changed.emit(lives)


func lose_life() -> void:
	lives -= 1
	lives_changed.emit(lives)
	if lives <= 0:
		_save_high_score()
		set_state(State.OVER)


func set_health(hp: int) -> void:
	health = clampi(hp, 0, max_health)
	health_changed.emit(health)


func set_shield(s: int) -> void:
	shield = clampi(s, 0, max_shield)
	shield_changed.emit(shield)


func enemies_alive() -> bool:
	return get_tree().get_nodes_in_group("enemies").size() > 0


# --- pickups ---
func apply_pickup(kind: String) -> void:
	if player == null:
		return
	match kind:
		"health":
			# Full health turns the medkit into an extra life.
			if health >= max_health:
				add_life()
			else:
				set_health(health + 1)
			Sfx.play("pickup")
		"shield":
			set_shield(shield + 1)
			Sfx.play("powerup")
		"extra_life":
			add_life()
			Sfx.play("powerup")
		"power_up":
			player.add_weapon_level()
			Sfx.play("powerup")
		"rapid_fire":
			player.rapid_fire(6.0)
			Sfx.play("powerup")


# --- spawn helpers ---
func spawn_bullet(anim: String, pos: Vector2, dir: Vector2, speed: float, layer: int, mask: int, damage: int, scale_mul := 1.0, is_enemy := false) -> void:
	var b := BulletScene.instantiate()
	world.add_child(b)
	b.setup(anim, pos, dir, speed, layer, mask, damage, scale_mul, is_enemy)


func spawn_bullet_frames(frames: SpriteFrames, pos: Vector2, dir: Vector2, speed: float, layer: int, mask: int, damage: int, scale_mul := 1.0, is_enemy := false) -> void:
	var b := BulletScene.instantiate()
	world.add_child(b)
	b.setup_frames(frames, "default", pos, dir, speed, layer, mask, damage, scale_mul, is_enemy)


func spawn_explosion(anim: String, pos: Vector2, scale_mul := 1.0) -> void:
	var e := ExplosionScene.instantiate()
	world.add_child(e)
	e.setup(anim, pos, scale_mul)


func spawn_pickup(kind: String, pos: Vector2) -> void:
	# Deferred: pickup can be requested from inside a physics-area callback.
	call_deferred("_spawn_pickup_deferred", kind, pos)


func _spawn_pickup_deferred(kind: String, pos: Vector2) -> void:
	var p := PickupScene.instantiate()
	world.add_child(p)
	p.setup(kind, pos)


func spawn_enemy(type: Dictionary, pos: Vector2) -> void:
	var e := EnemyScene.instantiate()
	world.add_child(e)
	e.setup(type, pos)


func spawn_boss(level: int) -> void:
	var b := BossScene.instantiate()
	world.add_child(b)
	b.setup(level)