extends Node2D
## Создаёт врагов по сигналам таймеров уровня.

const SKELETON_SPAWN_LEFT = -250
const SKELETON_SPAWN_RIGHT = -200
const SKELETON_SPAWN_Y = 250
const GOBLIN_SPAWN_LEFT = 2900
const GOBLIN_SPAWN_RIGHT = 2910
const GOBLIN_SPAWN_Y = 140



const SKELETON_SCENE = preload("res://scn/Mobs/skeleton.tscn")
const GOBLIN_SCENE = preload("res://scn/Mobs/goblin.tscn")

@onready var player: CharacterBody2D = $Player/Player


## Случайно выбирает скелета или гоблина и создаёт его в зоне этого типа врага.
func enemy_spawn() -> void:
	var rng := randi_range(1, 2)
	if rng == 1:
		skeloton_spawn()
	else:
		goblin_spawn()

## Просит создать одного врага при срабатывании первого таймера.
func _on_spawner_timeout() -> void:
	enemy_spawn()

## Просит создать одного врага при срабатывании второго таймера.
func _on_spawner_2_timeout() -> void:
	enemy_spawn()

## Создаёт скелета на случайной горизонтальной позиции в левой части уровня.
func skeloton_spawn() -> void:
	var skeleton := SKELETON_SCENE.instantiate() as Node2D
	var spawn_x := randi_range(SKELETON_SPAWN_LEFT, SKELETON_SPAWN_RIGHT)
	skeleton.position = Vector2(spawn_x, SKELETON_SPAWN_Y)
	$Mobs.add_child(skeleton)

## Использует ту же зону появления скелета, что и [method skeloton_spawn].
func skeloton_spawn2() -> void:
	skeloton_spawn()


## Создаёт гоблина на случайной горизонтальной позиции в правой части уровня.
func goblin_spawn() -> void:
	var goblin := GOBLIN_SCENE.instantiate() as Node2D
	goblin.position = Vector2(randi_range(GOBLIN_SPAWN_LEFT, GOBLIN_SPAWN_RIGHT), GOBLIN_SPAWN_Y)
	$Mobs.add_child(goblin)
