# gdlint: disable = max-public-methods
# gdlint:ignore-file:file-length=520
# Один файл хранит все сценарии. Числа задают входы и ожидаемые результаты,
# а вывод сообщает результаты проверки при запуске без редактора.
# gdlint:ignore-file:magic-number,print-statement,god-class-functions
extends SceneTree
## Из каталога с project.godot:
## godot --headless --fixed-fps 60 --script res://test/test_game.gd
## Код выхода 0 — все проверки прошли, 1 — есть ошибки.

const PLAYER = "res://scn/Player/player.tscn"
const LEVEL = "res://scn/Level/level.tscn"
const MENU = "res://scn/Menu/menu.tscn"
const COIN = "res://scn/collectbles/coin.tscn"
const SKELETON = "res://scn/Mobs/skeleton.tscn"
const GOBLIN = "res://scn/Mobs/goblin.tscn"

# Ошибки движка тоже должны проваливать тест, даже если assert не выполнялся.
class ErrorCounter extends Logger:
	var count := 0

	## Считает ошибки движка отдельно от обычных предупреждений.
	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_reason: String, _notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind != Logger.ERROR_TYPE_WARNING:
			count += 1

var errors := ErrorCounter.new()
var checks := 0
var failures := 0
var world: Node2D
var data: Variant
var events: Variant
var save_path: String


## Откладывает запуск набора до готовности дерева сцен.
func _initialize() -> void:
	_run.call_deferred()


## Находит функции [code]test_*[/code], запускает их изолированно и выводит сводку.
func _run() -> void:
	OS.add_logger(errors)
	data = root.get_node("Global")
	events = root.get_node("Signals")
	save_path = "user://test_%s_%s.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	var tests := 0
	var failed_tests := 0
	for method in get_script().get_script_method_list():
		var title := String(method.name)
		if not title.begins_with("test_"):
			continue
		tests += 1
		var previous := failures + errors.count
		var before := checks
		_prepare_world()
		await call(title)
		await _clean_up_world()
		var failed := checks == before or failures + errors.count > previous
		failed_tests += int(failed)
		print("FAIL " if failed else "PASS ", title)
	# Даём аудиопотоку освободить проигрыватели после ускоренного прогона.
	for _audio_frame in 10:
		OS.delay_msec(15)
		await process_frame
	print("Сценариев: %d, провалено: %d, проверок: %d, ошибок движка: %d" %
			[tests, failed_tests, checks, errors.count])
	OS.remove_logger(errors)
	quit(1 if tests == 0 or failed_tests + failures + errors.count > 0 else 0)


## Сбрасывает общие данные и создаёт временную сцену для одного теста.
func _prepare_world() -> void:
	data.gold = 0
	data.player_pos = Vector2.ZERO
	data.player_damage = 10
	world = Node2D.new()
	root.add_child(world)


## Освобождает сцены и клавиши, снимает паузу и удаляет временное сохранение.
func _clean_up_world() -> void:
	paused = false
	var actions := ["left", "right", "run", "block", "slide1", "slide2", "attack", "jump", "ui_cancel"]
	for action in actions:
		if Input.is_action_pressed(action):
			Input.action_release(action)
	if is_instance_valid(current_scene):
		unload_current_scene()
	world.free()
	if FileAccess.file_exists(save_path):
		check(DirAccess.remove_absolute(save_path) == OK, "Удаление тестового сохранения")
	await process_frame
	await process_frame


## Учитывает проверку и печатает [param message], если [param condition] ложно.
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("  ОШИБКА: ", message)


## Загружает сцену из [param path], добавляет её в тестовый мир и возвращает узел.
func scene(path: String) -> Node:
	var packed := load(path) as PackedScene
	var node := packed.instantiate()
	world.add_child(node)
	return node


## Добавляет физическую платформу для тестов прыжка и подбора монеты.
func add_floor() -> void:
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(2000, 20)
	floor_body.position.y = 120
	floor_body.add_child(shape)
	world.add_child(floor_body)


## Проверяет стартовое здоровье, лечение по таймеру, шкалу и границы HP.
func test_health_and_regeneration() -> void:
	var stats: Variant = scene(PLAYER).stats
	check(stats.health == 120 and stats.health_bar.value == 120, "Стартовые 120 HP")
	stats.health = 80
	check(stats.helth_text.text == "-40", "Показ потери здоровья")
	stats.get_node("HealthRegen").timeout.emit()
	check(stats.health == 81 and stats.health_bar.value == 81, "Регенерация и шкала HP")
	check(stats.helth_text.text == "1", "Показ лечения")
	stats.health = 120
	stats.get_node("HealthRegen").timeout.emit()
	check(stats.health == 120, "Лечение ограничено максимумом")
	stats.health = -5
	check(stats.health == 0, "HP ограничено нулём")


## Проверяет расход, регенерацию и завершение режима восстановления после истощения.
func test_stamina() -> void:
	var player: Variant = scene(PLAYER)
	var stats: Variant = player.stats
	stats.stamina_cost = stats.attack_cost
	stats.stamiba_consumtion()
	check(stats.stamina == 40, "Атака расходует 10")
	stats._process(0.5)
	check(stats.stamina == 45, "За полсекунды восстанавливается 5")
	stats.stamina = 1
	check(not player.recovery, "При единице ещё можно действовать")
	stats.stamina = 0
	check(player.recovery, "Истощение включает восстановление")
	await create_timer(2.1).timeout
	check(not player.recovery, "Восстановление завершается через две секунды")


## Проверяет верхнюю и нижнюю границы выносливости при восстановлении и расходе.
func test_stamina_limit() -> void:
	var stats: Variant = scene(PLAYER).stats
	stats.stamina = 99.95
	stats._process(1.0 / 60)
	check(stats.stamina <= 100, "Выносливость выше 100: %s" % stats.stamina)
	stats.stamina = 2
	stats.stamina_cost = stats.slide_cost
	stats.stamiba_consumtion()
	check(stats.stamina == 0, "Расход ограничен остатком выносливости")


## Проверяет обычный и смертельный удар, снижение урона блоком и защиту подката.
func test_player_damage() -> void:
	var player: Variant = scene(PLAYER)
	events.enemy_attack.emit(20)
	check(player.stats.health == 100 and player.state == player.DAMAGE, "Обычный удар")
	check(player.modulate == Color.RED, "Вспышка при попадании")
	player.damage_state()
	check(player.state == player.MOVE, "Выход из состояния урона")
	player.state = player.BLOCK
	events.enemy_attack.emit(20)
	check(player.stats.health == 90, "Блок уменьшает урон вдвое")
	player.state = player.SLIDE
	events.enemy_attack.emit(20)
	check(player.stats.health == 90, "Подкат защищает от удара")
	player.state = player.MOVE
	events.enemy_attack.emit(200)
	check(player.stats.health == 0 and player.state == player.DEATH, "Смертельный удар")
	player.death_state()
	check(player.animation_player.current_animation == "Death", "Анимация смерти")


## Проверяет удаление игрока и переход в меню после анимации смерти.
func test_death_returns_to_menu() -> void:
	var player: Variant = scene(PLAYER)
	player.set_physics_process(false)
	events.enemy_attack.emit(120)
	player._physics_process(0.0)
	player.animation_player.animation_finished.emit("Death")
	await process_frame
	await process_frame
	check(not is_instance_valid(player), "После смерти игрок удаляется")
	check(
		current_scene != null and current_scene.scene_file_path == MENU,
		"После смерти открывается меню"
	)


## Проверяет скорость, разворот, расход на бег и частицы шагов.
func test_movement() -> void:
	var player: Variant = scene(PLAYER)
	player.move_state()
	check(player.velocity.x == 0 and player.animation_player.current_animation == "Idle", "Покой")
	Input.action_press("left")
	player.move_state()
	check(player.velocity.x == -200 and player.anim.flip_h, "Шаг влево")
	Input.action_release("left")
	Input.action_press("right")
	Input.action_press("run")
	player.move_state()
	player.move_state()
	check(player.velocity.x == 300 and not player.anim.flip_h, "Бег вправо")
	check(is_equal_approx(player.stats.stamina, 49.2), "Расход при беге")
	player.recovery = true
	player.move_state()
	check(player.run_speed == 1, "При истощении бег отключается")
	player.steps()
	check(player.leafs.one_shot and player.leafs.emitting, "Частицы при шаге")


## Проверяет вход и выход из блока и подката, а также их стоимость.
func test_block_and_slide() -> void:
	var player: Variant = scene(PLAYER)
	Input.action_press("block")
	player.move_state()
	check(player.state == player.BLOCK, "Вход в блок")
	player.block_state()
	check(player.velocity.x == 0 and player.stats.stamina == 49.5, "Стоимость блока")
	Input.action_release("block")
	player.block_state()
	check(player.state == player.MOVE, "Выход из блока")
	Input.action_press("right")
	Input.action_press("slide1")
	Input.action_press("slide2")
	player.move_state()
	check(player.state == player.SLIDE and player.stats.stamina_cost == 20, "Вход в подкат")
	player.slide_state()
	check(player.animation_player.current_animation == "Slide", "Анимация подката")
	player.animation_player.animation_finished.emit("Slide")
	check(player.state == player.MOVE, "Выход из подката")


## Проверяет два прыжка, запрет третьего и приземление на платформу.
func test_jump_and_landing() -> void:
	add_floor()
	var player: Variant = scene(PLAYER)
	await create_timer(1.0).timeout
	check(player.is_on_floor(), "Игрок приземляется на платформу")
	player.jump_state()
	check(player.velocity.y == -400 and player.jump_count, "Прыжок с земли")
	await create_timer(0.1).timeout
	check(not player.is_on_floor() and player.velocity.y < 0, "Игрок в воздухе")
	player.jump_state()
	check(player.velocity.y == -360 and not player.jump_count, "Второй прыжок")
	player.velocity.y = -100
	player.jump_state()
	check(player.velocity.y == -100, "Третий прыжок заблокирован")
	await create_timer(1.0).timeout
	check(player.is_on_floor() and data.player_pos == player.position, "Приземление и позиция")


## Проверяет, что при истощении ввод не запускает удар, блок или подкат.
func test_exhausted_player() -> void:
	var player: Variant = scene(PLAYER)
	player.stats.stamina = 0
	for action in ["attack", "block", "right", "slide1", "slide2"]:
		Input.action_press(action)
	player.move_state()
	check(player.state == player.MOVE, "При истощении блок, удар и подкат недоступны")


## Проверяет шесть ударов комбо, их множители и задержку после первого удара.
func test_attack_chain() -> void:
	var player: Variant = scene(PLAYER)
	player.set_physics_process(false)
	Input.action_press("attack")
	player.attack_cooldown = true
	player.move_state()
	check(player.state == player.MOVE, "Повторная атака заблокирована")
	player.attack_cooldown = false
	player.move_state()
	check(player.state == player.ATTACK, "Начало серии")
	var names := ["Attack", "Attack2", "Attack3", "Attack4", "Attack5", "Attack6"]
	for i in names.size():
		player.state = player.ATTACK + i
		player.combo1()
		player._physics_process(0.0)
		check(player.animation_player.current_animation == names[i], names[i])
		check(is_equal_approx(player.damage_multiplir, 1.0 + i * 0.2), "Множитель " + names[i])
		if i < 5:
			check(player.state == player.ATTACK + i + 1, "Продолжение серии " + names[i])
		player.animation_player.animation_finished.emit(names[i])
		check(player.state == player.MOVE and not player.combo, "Завершение " + names[i])
	check(player.attack_cooldown, "Задержка после удара")
	await create_timer(0.6).timeout
	check(not player.attack_cooldown, "Задержка снята")


## Проверяет погоню, прыжок, урон и восстановление скелета и гоблина.
func test_enemy_behavior() -> void:
	var player: Variant = scene(PLAYER)
	for path in [SKELETON, GOBLIN]:
		var mob: Variant = scene(path)
		check(mob.state == mob.CHASE, "Начало преследования " + path)
		mob.player = Vector2(-100, 0)
		mob._physics_process(0.0)
		check(mob.velocity.x < 0 and mob.sprite.flip_h, "Погоня влево")
		mob.player = mob.position + Vector2.RIGHT
		mob.chase_state()
		check(mob.velocity.x > 0 and not mob.sprite.flip_h, "Погоня вправо")
		mob.get_node("Run").timeout.emit()
		check(mob.move_speed >= 120 and mob.move_speed <= 170, "Скорость врага")
		mob.get_node("Area2D").body_entered.emit(player)
		check(mob.velocity.y == -400, "Прыжок врага")
		mob.get_node("AttackDirection/AttackRange").body_entered.emit(player)
		check(mob.state == mob.ATTACK and mob.velocity.x == 0, "Остановка для атаки")
		var hp: Variant = player.stats.health
		mob.get_node("AttackDirection/DamageBox/HitBox").area_entered.emit(
				player.get_node("AttackDirection/DamageBox/HurtBox"))
		check(player.stats.health == hp - mob.damage, "Урон от хитбокса")
		mob.animation_player.animation_finished.emit("Attack")
		check(mob.state == mob.RECOVER, "Отдых после атаки")
		mob.animation_player.animation_finished.emit("Recover")
		check(mob.state == mob.CHASE, "Возврат к погоне")


## Проверяет реакцию обоих врагов на попадание, смерть и выпадение монет.
func test_enemy_hits_and_loot() -> void:
	var loot: Node = load("res://scn/Level/collectbles.gd").new()
	world.add_child(loot)
	for path in [SKELETON, GOBLIN]:
		var mob: Variant = scene(path)
		mob.set_physics_process(false)
		mob.position = Vector2(500, 100)
		var hp: Variant = mob.get_node("MobsHealth")
		var start_hp: int = 50 if path == SKELETON else 10
		check(hp.health == start_hp and not hp.health_bar.visible, "Начальное HP " + path)
		var hurt_box: Area2D = mob.get_node("AttackDirection/DamageBox/HurtBox")
		data.player_damage = 5
		hurt_box.area_entered.emit(null)
		await create_timer(0.1).timeout
		check(hp.health == start_hp - 5 and hp.damage_text.text == "5", "Урон " + path)
		check(mob.state == mob.DAMAGE and hp.health_bar.visible, "Реакция на удар")
		mob.animation_player.animation_finished.emit("Damage")
		check(mob.state == mob.CHASE, "Возврат после урона")
		var before: int = loot.get_child_count()
		data.player_damage = start_hp
		hurt_box.area_entered.emit(null)
		await create_timer(0.1).timeout
		check(mob.state == mob.DEATH, "Смерть " + path)
		mob.animation_player.animation_finished.emit("Death")
		await create_timer(0.2).timeout
		check(not is_instance_valid(mob), "Удаление врага")
		_check_enemy_loot(loot, before)


## Проверяет, что рядом с врагом выпало от одной до трёх монет.
func _check_enemy_loot(loot: Node, before: int) -> void:
	var amount: int = loot.get_child_count() - before
	check(amount >= 1 and amount <= 3, "Выпало от одной до трёх монет")
	var valid_loot := true
	for index in range(before, loot.get_child_count()):
		var coin: Variant = loot.get_child(index)
		if coin.scene_file_path != COIN or abs(coin.position.x - 500) >= 30:
			valid_loot = false
	check(valid_loot, "Все монеты выпали рядом с врагом")


## Проверяет, что шкала здоровья скрывается при нулевом HP.
func test_dead_enemy_health_bar() -> void:
	var hp: Variant = scene("res://scn/Mobs/mobs_health.tscn")
	hp.health = 0
	check(not hp.health_bar.visible, "При нуле HP шкала должна скрыться")


## Проверяет подбор после приземления, удаление монеты и обновление счётчика.
func test_coin_pickup() -> void:
	add_floor()
	var coin: Variant = scene(COIN)
	var player: Variant = scene(PLAYER)
	player.position.x = 400
	data.gold = 7
	coin.get_node("Detector").body_entered.emit(player)
	await create_timer(1.3).timeout
	check(data.gold == 7 and is_instance_valid(coin), "В воздухе монета не собирается")
	check(coin.is_on_floor(), "Монета упала на платформу")
	player.position = coin.position
	await create_timer(0.8).timeout
	check(data.gold == 8 and not is_instance_valid(coin), "Подбор на земле даёт одну монету")
	check(player.get_node("Gold/GoldText").text == "8", "Обновление счётчика золота")


## Проверяет смещение фонового слоя за полсекунды.
func test_background() -> void:
	var bg: ParallaxBackground = scene("res://scn/BG/bg.tscn")
	var start: float = bg.scroll_offset.x
	bg._process(0.5)
	check(is_equal_approx(bg.scroll_offset.x, start - 50), "Смещение фона за полсекунды")


## Создаёт уровень и возвращает менеджер с путём к временному сохранению.
func manager_fixture() -> Node:
	var level: Variant = scene(LEVEL)
	var manager: Variant = level.get_node("Maneger")
	manager.save_path = save_path
	return manager


## Проверяет постановку и снятие паузы кнопками и клавишей [kbd]Esc[/kbd].
func test_pause_buttons() -> void:
	var manager: Variant = manager_fixture()
	manager.get_node("../CanvasLayer/MenuButton").pressed.emit()
	manager._process(0.0)
	check(paused and manager.pause_menu.visible, "Кнопка меню ставит игру на паузу")
	manager.pause_menu.get_node("Panel/VBoxContainer/Resume").pressed.emit()
	manager._process(0.0)
	check(not paused and not manager.pause_menu.visible, "Продолжить снимает паузу")
	Input.action_press("ui_cancel")
	manager._process(0.0)
	check(paused and manager.game_paused, "Пауза по Esc")


## Проверяет сохранение и загрузку двух координат и золота через меню паузы.
func test_save_and_load() -> void:
	var manager: Variant = manager_fixture()
	var buttons: Node = manager.pause_menu.get_node("Panel/VBoxContainer")
	data.gold = 12
	manager.player.position = Vector2(-100.5, 200.25)
	manager.game_paused = true
	buttons.get_node("Save").pressed.emit()
	check(FileAccess.file_exists(save_path) and not manager.game_paused, "Создание сохранения")
	data.gold = 0
	manager.player.position = Vector2.ZERO
	manager.game_paused = true
	buttons.get_node("Load").pressed.emit()
	check(data.gold == 12 and not manager.game_paused, "Загрузка золота и выход из меню")
	check(manager.player.position == Vector2(-100.5, 200.25), "Восстановление координат")


## Проверяет, что при отсутствии файла текущее золото и позиция сохраняются.
func test_missing_save() -> void:
	var manager: Variant = manager_fixture()
	data.gold = 15
	var start: Vector2 = manager.player.position
	manager.load_game()
	check(data.gold == 15 and manager.player.position == start, "Нет файла — прогресс сохранён")


## Проверяет, что неверная координата отменяет обновление всего прогресса.
func test_invalid_save() -> void:
	var manager: Variant = manager_fixture()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_var(99)
	file.store_var("invalid")
	file.store_var(50)
	file.close()
	var start: Vector2 = manager.player.position
	data.gold = 12
	manager.load_game()
	check(
		data.gold == 12 and manager.player.position == start,
		"Ошибочная координата отменяет всю загрузку"
	)


## Проверяет координаты появления врагов и сигналы обоих таймеров.
func test_level_and_spawners() -> void:
	var level: Variant = scene(LEVEL)
	var mobs: Node = level.get_node("Mobs")
	check(level.player == level.get_node("Player/Player"), "Игрок найден на уровне")
	level.skeloton_spawn()
	level.skeloton_spawn2()
	level.goblin_spawn()
	for i in [3, 2]:
		var skeleton: Node2D = mobs.get_child(-i)
		check(skeleton.scene_file_path == SKELETON and skeleton.position.y == 250
				and skeleton.position.x >= -250 and skeleton.position.x <= -200, "Точка скелета")
	var goblin: Node2D = mobs.get_child(-1)
	check(goblin.scene_file_path == GOBLIN and goblin.position.y == 140
			and goblin.position.x >= 2900 and goblin.position.x <= 2910, "Точка гоблина")
	for timer in ["Spawner", "Spawner2"]:
		var before: int = mobs.get_child_count()
		mobs.get_node(timer).timeout.emit()
		check(mobs.get_child_count() == before + 1 and mobs.get_child(-1).scene_file_path
				in [SKELETON, GOBLIN], "Таймер появления врага " + timer)


## Проверяет переход из меню на уровень и возврат из меню паузы.
func test_menu_navigation() -> void:
	var menu: Variant = scene(MENU)
	menu.get_node("Play").pressed.emit()
	check(menu.buttons.playing, "Play запускает звук")
	menu.buttons.finished.emit()
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == LEVEL, "Play открывает уровень")
	if current_scene == null:
		return
	paused = true
	current_scene.get_node("CanvasLayer/PauseMenu/Panel/VBoxContainer/Quit").pressed.emit()
	await process_frame
	await process_frame
	check(not paused and current_scene != null and current_scene.scene_file_path == MENU,
			"Выход с уровня возвращает в меню и снимает паузу")


## Проверяет, что кнопка «Выход» запускает звук перед закрытием игры.
func test_quit_button() -> void:
	var menu: Variant = scene(MENU)
	menu.get_node("Quit").pressed.emit()
	check(menu.buttons.playing, "Quit запускает звук перед выходом")
