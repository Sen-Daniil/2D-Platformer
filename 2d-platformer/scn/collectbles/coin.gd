extends CharacterBody2D

const HORIZONTAL_SCATTER = 50
const BOUNCE_SPEED = -150
const BOUNCE_TIME = 0.3
const PICKUP_FADE_TIME = 0.5


func _ready() -> void:
	var tween := get_tree().create_tween()
	var scatter := randi_range(-HORIZONTAL_SCATTER, HORIZONTAL_SCATTER)
	tween.parallel().tween_property(self, "velocity", Vector2(scatter, BOUNCE_SPEED), BOUNCE_TIME)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.x = 0
	move_and_slide()

func _on_detector_body_entered(_body: Node2D) -> void:
	if is_on_floor():
		var tween := get_tree().create_tween()
		tween.parallel().tween_property(self, "velocity", Vector2(0, BOUNCE_SPEED), BOUNCE_TIME)
		tween.parallel().tween_property(self, "modulate:a", 0, PICKUP_FADE_TIME)
		await  get_tree().create_timer(PICKUP_FADE_TIME).timeout
		Global.gold += 1
		queue_free()
