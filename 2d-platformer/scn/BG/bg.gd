extends ParallaxBackground
## Прокручивает параллакс-фон уровня по горизонтали.

const DEFAULT_SCROLL_SPEED = 100


var speed := DEFAULT_SCROLL_SPEED

# Called every frame. 'delta' is the elapsed time since the previous frame.
## Смещает фон влево пропорционально времени кадра [param delta].
func _process(delta: float) -> void:
	scroll_offset.x -= speed * delta
