extends Node2D

const MAX_COINS_PER_ENEMY = 3
const COIN_SPAWN_INTERVAL = 0.05

const COIN_SCENE = preload("res://scn/collectbles/coin.tscn")

func _ready() -> void:
	Signals.connect("enemy_died", Callable(self, "_on_enemy_died"))

func _on_enemy_died(enemy_position: Vector2) -> void:
	for _coin_index in randi_range(1, MAX_COINS_PER_ENEMY):
		coin_spawn(enemy_position)
		await get_tree().create_timer(COIN_SPAWN_INTERVAL).timeout

func coin_spawn(pos: Vector2) -> void:
	var coin := COIN_SCENE.instantiate() as Node2D
	coin.position = pos
	call_deferred("add_child", coin)
