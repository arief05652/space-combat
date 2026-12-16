extends Area2D
## One-shot explosion; frees itself when its animation finishes.

func setup(anim: String, pos: Vector2, scale_mul := 1.0) -> void:
	position = pos
	z_index = 3
	add_to_group("explosions")
	var s := AnimatedSprite2D.new()
	s.sprite_frames = Atlas.fx()
	s.animation = anim
	s.scale = Vector2(scale_mul, scale_mul)
	s.play()
	add_child(s)
	s.animation_finished.connect(queue_free)