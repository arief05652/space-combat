extends Area2D
## Power-up that drifts down; collected by the player.

var kind := "power_up"
var speed := 70.0


func setup(k: String, pos: Vector2) -> void:
	kind = k
	position = pos
	z_index = 2
	collision_layer = Game.L_PICKUP
	collision_mask = Game.L_PLAYER
	var s := AnimatedSprite2D.new()
	s.sprite_frames = Atlas.frames("res://assets/sprites/objects.json", "res://assets/sprites/objects.png")
	s.animation = "powerup_" + k
	s.play()
	add_child(s)
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 10.0
	cs.shape = sh
	add_child(cs)
	area_entered.connect(_on_area_entered)


func _process(delta: float) -> void:
	position.y += speed * delta
	var ss := get_viewport_rect().size
	if position.y > ss.y + 30:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player"):
		Game.apply_pickup(kind)
		Game.spawn_explosion("impact_spark_burst_cyan", position, 0.5)
		queue_free()