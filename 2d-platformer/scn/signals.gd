extends Node
## Глобальные сигналы, которыми обмениваются враги, игрок и система выпадения монет.

## Передаёт игроку величину урона при попадании вражеского хитбокса.
@warning_ignore("unused_signal")
signal enemy_attack (enemy_damage)

## Передаёт позицию погибшего врага для создания монет.
@warning_ignore("unused_signal")
signal enemy_died (enemy_position)
