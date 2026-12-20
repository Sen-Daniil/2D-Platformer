extends Node2D

signal no_health ()
signal damage_received ()

const DEFAULT_MAX_HEALTH = 100
const HIT_DELAY = 0.05


@export var max_health := DEFAULT_MAX_HEALTH

var health: Variant = DEFAULT_MAX_HEALTH:
	set (value):
		health = value
		health_bar.value = health
		health_bar.visible = health > 0

@onready var health_bar: TextureProgressBar = $HealthBar
@onready var damage_text: Label = $DamageText
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	damage_text.modulate.a = 0
	health_bar.max_value = max_health
	health = max_health
	health_bar.visible = false


func _on_hurt_box_area_entered(_area: Area2D) -> void:
	await get_tree().create_timer(HIT_DELAY).timeout
	health -= Global.player_damage
	damage_text.text = str(Global.player_damage)
	animation_player.stop()
	animation_player.play("damage_text")
	if health <= 0:
		emit_signal("no_health")
	else:
		emit_signal("damage_received")
