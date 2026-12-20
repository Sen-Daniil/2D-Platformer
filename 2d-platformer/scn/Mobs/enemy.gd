class_name Enemy
extends CharacterBody2D

enum {
	IDLE,
	ATTACK,
	CHASE,
	DAMAGE,
	DEATH,
	RECOVER
}

const BASE_DAMAGE = 20
const DEFAULT_MOVE_SPEED = 150.0
const MIN_MOVE_SPEED = 120
const MAX_MOVE_SPEED = 170
const MOVE_SPEED_STEP = 100
const TURN_LEFT_DEGREES = 180.0


var player: Variant = Vector2.ZERO
var direction := Vector2.ZERO
var damage := BASE_DAMAGE
var move_speed := DEFAULT_MOVE_SPEED


var state: int = 0:
	set(value):
		state = value
		match state:
			IDLE:
				idle_state()
			ATTACK:
				attack_state()
			DAMAGE:
				damage_state()
			DEATH:
				death_state()
			RECOVER:
				recover_state()

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	state = CHASE

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	if state == CHASE:
		chase_state()

	move_and_slide()

	player = Global.player_pos


func _on_attack_range_body_entered(_body: Node2D) -> void:
	state = ATTACK


func idle_state() -> void:
	velocity.x = 0
	animation_player.play("Idle")
	state = CHASE

func attack_state() -> void:
	velocity.x = 0
	animation_player.play("Attack")
	await animation_player.animation_finished
	state = RECOVER

func chase_state() -> void:
	velocity.x = 0
	animation_player.play("Run")
	direction = (player - self.position).normalized()
	if direction.x < 0:
		sprite.flip_h = true
		$AttackDirection.rotation_degrees = TURN_LEFT_DEGREES
	else:
		sprite.flip_h = false
		$AttackDirection.rotation_degrees = 0
	velocity.x = direction.x * move_speed

func damage_state() -> void:
	velocity.x = 0
	direction = (player - self.position).normalized()
	animation_player.play("Damage")
	await animation_player.animation_finished
	state = IDLE

func death_state() -> void:
	velocity.x = 0
	Signals.emit_signal('enemy_died', position)
	animation_player.play("Death")
	await animation_player.animation_finished
	queue_free()

func recover_state() -> void:
	velocity.x = 0
	animation_player.play("Recover")
	await animation_player.animation_finished
	state = IDLE

func _on_hit_box_area_entered(_area: Area2D) -> void:
	Signals.emit_signal("enemy_attack", damage)

func _on_run_timeout() -> void:
	move_speed = move_toward(move_speed, randi_range(MIN_MOVE_SPEED, MAX_MOVE_SPEED), MOVE_SPEED_STEP)


func _on_mobs_health_damage_received() -> void:
	pass # Replace with function body.


func _on_mobs_health_no_health() -> void:
	pass # Replace with function body.
