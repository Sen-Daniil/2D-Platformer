extends Node2D
## Управляет главным меню. Переход на уровень и выход ждут окончания звука кнопки.

@onready var buttons: AudioStreamPlayer = $Buttons


## Воспроизводит звук кнопки «Выход» и закрывает игру после его завершения.
func _on_button_2_pressed() -> void:
	buttons.play()
	await  buttons.finished
	get_tree().quit()


## Воспроизводит звук кнопки «Играть» и после него открывает уровень.
func _on_play_pressed() -> void:
	buttons.play()
	await  buttons.finished
	get_tree().change_scene_to_file("res://scn/Level/level.tscn")
