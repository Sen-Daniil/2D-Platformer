extends CanvasLayer
## Хранит здоровье и выносливость игрока и обновляет полосы интерфейса.

## Срабатывает при присваивании выносливости значения ниже единицы.
signal no_stamina ()

const DEFAULT_MAX_HEALTH = 120
const DEFAULT_ATTACK_COST = 10
const DEFAULT_BLOCK_COST = 0.5
const DEFAULT_SLIDE_COST = 20
const DEFAULT_RUN_COST = 0.4
const INITIAL_STAMINA = 50.0
const MAX_STAMINA = 100.0
const STAMINA_REGEN_PER_SECOND = 10.0


var max_health := DEFAULT_MAX_HEALTH
var stamina_cost := 1
var attack_cost := DEFAULT_ATTACK_COST
var block_cost := DEFAULT_BLOCK_COST
var slide_cost := DEFAULT_SLIDE_COST
var run_cost := DEFAULT_RUN_COST
var old_health: Variant = max_health


## Текущая выносливость. Сеттер ограничивает её диапазоном от нуля до максимума.
var stamina: float = INITIAL_STAMINA:
	set(value):
		stamina = clampf(value, 0.0, MAX_STAMINA)
		if stamina < 1:
			emit_signal("no_stamina")
## Текущее HP. Сеттер ограничивает значение, обновляет шкалу и показывает разницу HP.
var health: Variant:
	set(value):
		health = clamp(value, 0, max_health)
		health_bar.value = health
		var difference: Variant = health - old_health
		helth_text.text = str(difference)
		old_health = health
		if difference < 0:
			health_anim.play("damage_received")
		elif difference > 0:
			health_anim.play("Health_riceived")

@onready var health_bar: TextureProgressBar = $HelthBar
@onready var stamina_bar: TextureProgressBar = $Stamina
@onready var helth_text: Label = $"../HelthText"
@onready var health_anim: AnimationPlayer = $"../HealthAnim"


## Устанавливает полное здоровье и начальные значения шкалы здоровья.
func _ready() -> void:
	helth_text.modulate.a = 0
	health = max_health
	health_bar.max_value = health
	health_bar.value = health

## Обновляет шкалу выносливости и восстанавливает запас пропорционально [param delta].
func _process(delta: float) -> void:
	stamina_bar.value = stamina
	if stamina < MAX_STAMINA:
		stamina += STAMINA_REGEN_PER_SECOND * delta

## Списывает стоимость активного действия из [member stamina_cost].
func stamiba_consumtion() -> void:
	stamina -= stamina_cost


## Восстанавливает одну единицу здоровья при срабатывании таймера.
func _on_health_regen_timeout() -> void:
	health += 1
