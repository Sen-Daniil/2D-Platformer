extends Node
## Связывает меню паузы с состоянием игры и сохраняет прогресс игрока.


var game_paused: bool = false
## Путь к файлу сохранения. Тесты подставляют сюда отдельный временный путь.
var save_path := "user://savegame.save"

@onready var pause_menu: Control = $"../CanvasLayer/PauseMenu"
@onready var player: CharacterBody2D = $"../Player/Player"


## Переключает паузу по [kbd]Esc[/kbd] и синхронизирует состояние игры с меню.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		game_paused = !game_paused

	if game_paused == true:
		get_tree().paused = true
		pause_menu.show()
	else:
		get_tree().paused = false
		pause_menu.hide()

## Переключает флаг паузы при нажатии кнопки «Продолжить».
func _on_resume_pressed() -> void:
	game_paused = !game_paused

## Снимает паузу и возвращает игру из уровня в главное меню.
func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scn/Menu/menu.tscn")


## Переключает флаг паузы по кнопке меню на уровне.
func _on_menu_button_pressed() -> void:
	game_paused = !game_paused

## Сохраняет золото, затем локальные координаты X и Y игрока.
func save_game() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_var(Global.gold)
	file.store_var(player.position.x)
	file.store_var(player.position.y)

## Восстанавливает золото и координаты игрока из [member save_path].
## При ошибке открытия файла или неверном типе данных сохраняет текущие значения.
func load_game() -> void:
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return
	var saved_gold: Variant = file.get_var()
	var x: Variant = file.get_var()
	var y: Variant = file.get_var()
	if saved_gold is int and (x is float or x is int) and (y is float or y is int):
		Global.gold = saved_gold
		player.position = Vector2(x, y)

## Сохраняет прогресс и переключает флаг паузы.
func _on_save_pressed() -> void:
	save_game()
	game_paused = !game_paused

## Пытается загрузить прогресс и переключает флаг паузы.
func _on_load_pressed() -> void:
	load_game()
	game_paused = !game_paused
