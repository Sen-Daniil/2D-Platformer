extends Node

# Враги отправляют эти сигналы через глобальный узел Signals.
@warning_ignore("unused_signal")
signal enemy_attack (enemy_damage)

@warning_ignore("unused_signal")
signal enemy_died (enemy_position)
