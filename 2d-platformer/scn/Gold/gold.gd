extends CanvasLayer
## Показывает в интерфейсе текущее количество монет из [code]Global.gold[/code].

@onready var gold_text: Label = $GoldText

## Обновляет текст счётчика монет на каждом кадре.
func _process(_delta: float) -> void:
	gold_text.text = str(Global.gold)
