# Player input, animation callbacks and state dispatch share the player scene.
# gdlint:ignore-file:file-length=303
extends CharacterBody2D
## Управляет движением, боем и состояниями игрока.
##
## Ввод обрабатывается на шагах физики, а часть переходов ждёт конца анимации.

enum {
	MOVE,
	ATTACK,
	ATTACK2,
	ATTACK3,
	ATTACK4,
	ATTACK5,
	ATTACK6,
	BLOCK,
	SLIDE,
	DAMAGE,
	DEATH,
	JUMP
}

const PLAYER_STATS = preload("res://scn/Player/stats.gd")
const SPEED = 200.0
const JUMP_VELOCITY = -400.0
const SPRINT_MULTIPLIER = 1.5
const DOUBLE_JUMP_MULTIPLIER = 0.9
const TURN_LEFT_DEGREES = 180.0
const BASE_DAMAGE = 10
const COMBO_DAMAGE_MULTIPLIERS = [1, 1.2, 1.4, 1.6, 1.8, 2]
const DAMAGE_FLASH_DURATION = 0.04

var run_speed := 1.0

var state: int = MOVE
var combo := false
var attack_cooldown := false
var damsge_basic := BASE_DAMAGE
var damage_multiplir: Variant = 1
var recovery := false
var jump_count := false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var stats: PLAYER_STATS = $Stats
@onready var leafs: GPUParticles2D = $Leafs
@onready var smack: AudioStreamPlayer = $Sound/Smack
@onready var hurt: AudioStreamPlayer = $Sound/Hurt

## Подключает игрока к глобальному сигналу вражеского удара.
func _ready() -> void:
	Signals.connect("enemy_attack", Callable (self, "_on_damage_received"))


## На шаге физики применяет гравитацию, обновляет состояние и перемещает игрока.
## Публикует текущие урон и позицию для других сцен.
func _physics_process(delta: float) -> void:

	if not is_on_floor():
		velocity += get_gravity() * delta

	if velocity.y > 0:
		animation_player.play("Fall")


	Global.player_damage = damsge_basic * damage_multiplir

	_update_state()

	if Input.is_action_just_pressed("jump") and not Input.is_action_pressed("slide1"):
		state = JUMP

	move_and_slide()

	Global.player_pos = self.position


## Вызывает обработчик текущего состояния игрока.
func _update_state() -> void:
	match state:
		MOVE:
			move_state()
		ATTACK:
			attack_state()
		ATTACK2:
			attack2_state()
		ATTACK3:
			attack3_state()
		ATTACK4:
			attack4_state()
		ATTACK5:
			attack5_state()
		ATTACK6:
			attack6_state()
		BLOCK:
			block_state()
		SLIDE:
			slide_state()
		DAMAGE:
			damage_state()
		DEATH:
			death_state()
		JUMP:
			jump_state()


## Применяет горизонтальное движение, расход на бег и переходы в наземные действия.
func move_state() -> void:
	var direction := Input.get_axis("left", "right")
	_move_horizontally(direction)
	_update_run_speed()
	_update_ground_actions()


## Меняет скорость, анимацию и сторону атаки по направлению [param direction].
func _move_horizontally(direction: float) -> void:
	if direction != 0:
		velocity.x = direction * SPEED * run_speed
		if velocity.y == 0:
			animation_player.play("Walk" if run_speed == 1 else "Run")
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		if velocity.y == 0:
			animation_player.play("Idle")
	if direction == -1:
		anim.flip_h = true
		$AttackDirection.rotation_degrees = TURN_LEFT_DEGREES
	elif direction == 1:
		anim.flip_h = false
		$AttackDirection.rotation_degrees = 0


## Включает ускорение и расход выносливости при беге, если игрок не истощён.
func _update_run_speed() -> void:
	if Input.is_action_pressed("run") and not recovery:
		# При одновременном нажатии обеих клавиш направление равно нулю.
		if Input.is_action_pressed("left") or Input.is_action_pressed("right"):
			run_speed = SPRINT_MULTIPLIER
			stats.stamina -= stats.run_cost
			return
	run_speed = 1.0


## По вводу и запасу выносливости выбирает блок, атаку или подкат.
func _update_ground_actions() -> void:
	if recovery or velocity.y != 0:
		return
	if Input.is_action_pressed("block") and stats.stamina > 1:
		state = BLOCK
	if Input.is_action_just_pressed("attack") and not attack_cooldown:
		if stats.stamina > stats.stamina_cost:
			state = ATTACK
	_try_slide()


## Проверяет ввод, движение и выносливость для перехода в подкат.
func _try_slide() -> void:
	if Input.is_action_pressed("slide1") and Input.is_action_pressed("slide2") and velocity.x != 0:
		stats.stamina_cost = stats.slide_cost
		if stats.stamina > stats.stamina_cost:
			state = SLIDE


## Удерживает блок, расходует выносливость и останавливает движение по горизонтали.
func block_state() -> void:
	stats.stamina -= stats.block_cost
	velocity.x = 0
	animation_player.play("Block")
	if Input.is_action_just_released("block") or recovery == true:
		state = MOVE

## Запускает анимацию подката и возвращает управление после её завершения.
func slide_state() -> void:

	animation_player.play("Slide")
	await animation_player.animation_finished
	state = MOVE

## Начинает первую атаку цепочки и запускает задержку после её анимации.
func attack_state() -> void:
	await _play_combo_attack(0, &"Attack", ATTACK2)


## Проигрывает второй удар и при продолжении комбо переводит к третьему.
func attack2_state() -> void:
	await _play_combo_attack(ATTACK2 - ATTACK, &"Attack2", ATTACK3)


## Проигрывает третий удар и при продолжении комбо переводит к четвёртому.
func attack3_state() -> void:
	await _play_combo_attack(ATTACK3 - ATTACK, &"Attack3", ATTACK4)


## Проигрывает четвёртый удар и при продолжении комбо переводит к пятому.
func attack4_state() -> void:
	await _play_combo_attack(ATTACK4 - ATTACK, &"Attack4", ATTACK5)


## Проигрывает пятый удар и при продолжении комбо переводит к шестому.
func attack5_state() -> void:
	await _play_combo_attack(ATTACK5 - ATTACK, &"Attack5", ATTACK6)


## Проигрывает последний удар серии и возвращает игрока к движению.
func attack6_state() -> void:
	await _play_combo_attack(ATTACK6 - ATTACK, &"Attack6", MOVE)


## Задаёт стоимость и множитель удара для шага [param step] и запускает анимацию.
## При вводе в окно комбо разрешает переход к [param next_state].
func _play_combo_attack(step: int, animation: StringName, next_state: int) -> void:
	stats.stamina_cost = stats.attack_cost
	damage_multiplir = COMBO_DAMAGE_MULTIPLIERS[step]
	if next_state != MOVE and Input.is_action_just_pressed("attack") and combo:
		if stats.stamina > stats.stamina_cost:
			state = next_state
	if step == 0:
		velocity.x = 0
	animation_player.play(animation)
	await animation_player.animation_finished
	if step == 0:
		attack_freeze()
	state = MOVE


## Открывает возможность продолжить комбо до завершения текущей анимации.
func combo1() -> void:
	combo = true
	await animation_player.animation_finished
	combo = false

## Временно блокирует начало новой атаки.
func attack_freeze() -> void:
	attack_cooldown = true
	await get_tree().create_timer(0.5).timeout
	attack_cooldown = false

## Возвращает управление после перехода в состояние получения урона.
func damage_state() -> void:
	state = MOVE

## После анимации смерти удаляет игрока и возвращает игру в главное меню.
func death_state() -> void:
	velocity.x = 0
	animation_player.play("Death")
	await animation_player.animation_finished
	queue_free()
	get_tree().change_scene_to_file.bind("res://scn/Menu/menu.tscn").call_deferred()


## Выполняет прыжок с земли или расходует доступный второй прыжок в воздухе.
func jump_state() -> void:
	if velocity.y != 0 and jump_count == true:
		jump_count = false
		velocity.y = JUMP_VELOCITY * DOUBLE_JUMP_MULTIPLIER
		animation_player.play("DoubleJump")
		await animation_player.animation_finished
		state = MOVE
	elif is_on_floor() and not(Input.is_action_pressed("slide1")):
		jump_count = true
		velocity.y = JUMP_VELOCITY
		animation_player.play("Jump")
		state = MOVE
	else:
		jump_count = false
		state = MOVE


## Применяет входящий урон. Блок делит его пополам, подкат поглощает полностью.
## Если здоровье исчерпано, переводит игрока в состояние смерти.
func _on_damage_received(enemy_damage: Variant) -> void:
	if state == BLOCK:
		smack.play()
		enemy_damage /= 2
	elif state == SLIDE:
		enemy_damage = 0
	else:
		state = DAMAGE
		damage_anim()
	stats.health -= enemy_damage
	if stats.health <= 0:
		stats.health = 0
		state = DEATH

## После истощения включает режим восстановления на две секунды.
func _on_stats_no_stamina() -> void:
	recovery = true
	await get_tree().create_timer(2).timeout
	recovery = false

## Воспроизводит звук и вспышку попадания, плавно сбрасывает скорость.
func damage_anim() -> void:
	hurt.play()
	self.modulate = Color.RED
	var tween := get_tree().create_tween()
	tween.parallel().tween_property(self, "velocity", Vector2.ZERO, DAMAGE_FLASH_DURATION)
	tween.parallel().tween_property(self, "modulate", Color.WHITE, DAMAGE_FLASH_DURATION)

## Запускает одноразовый выброс частиц при шаге.
func steps() -> void:
	leafs.emitting = true
	leafs.one_shot = true
