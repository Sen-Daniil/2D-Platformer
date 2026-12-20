extends CanvasLayer

@onready var gold_text: Label = $GoldText

func _process(_delta: float) -> void:
	gold_text.text = str(Global.gold)
