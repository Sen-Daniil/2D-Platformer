extends Enemy
## Скелет использует состояния [Enemy] и прыгает при входе тела в его область.

const JUMP_VELOCITY = -400.0


## Переводит скелета в состояние смерти после исчерпания здоровья.
func _on_mobs_health_no_health() -> void:
	state = DEATH

## Запускает реакцию скелета на урон через переход из покоя в состояние удара.
func _on_mobs_health_damage_received() -> void:
	state = IDLE
	state = DAMAGE


## Задаёт скелету скорость прыжка, когда тело входит в его область.
func _on_area_2d_body_entered(_body: Node2D) -> void:
	velocity.y = JUMP_VELOCITY
