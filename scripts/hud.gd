extends CanvasLayer

@export var train_systems_path: NodePath
@export var player_path: NodePath

@onready var prompt_label: Label = $PromptLabel
@onready var log_label: Label = $LogLabel
@onready var status_panel: PanelContainer = $StatusPanel
@onready var status_label: Label = $StatusPanel/StatusLabel
@onready var alert_panel: PanelContainer = $AlertPanel
@onready var alert_label: Label = $AlertPanel/AlertLabel

var train_systems: TrainSystems
var player_node: Node3D
var _log_timer: float = 0.0


func _ready() -> void:
	prompt_label.text = ""
	log_label.text = "Бронесостав готов к походу! 3 вагона, 6 отсеков + 2-й ярус. Нажмите H для скрытия телеметрии."
	_log_timer = 7.0
	alert_panel.visible = false

	if train_systems_path != NodePath():
		train_systems = get_node(train_systems_path) as TrainSystems
		train_systems.log_message.connect(_on_log_message)

	if player_path != NodePath():
		player_node = get_node(player_path) as Node3D
		if player_node.has_signal("target_changed"):
			player_node.target_changed.connect(_on_target_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_hud"):
		status_panel.visible = not status_panel.visible


func _on_target_changed(prompt: String) -> void:
	prompt_label.text = prompt


func _on_log_message(text: String) -> void:
	log_label.text = text
	_log_timer = 6.0


func _build_guidance_hints() -> PackedStringArray:
	var hints: PackedStringArray = []
	var ts := train_systems

	# 1. Критические аварии (Отсек 3)
	if ts.fuse_blown:
		if ts.spare_parts > 0:
			hints.append("[!] ВЫБИТ ПРЕДОХРАНИТЕЛЬ -> Вагон 1, Отсек 3 (Машинный, справа): почините Щиток предохранителей.")
		elif ts.scrap_metal >= 2:
			hints.append("[!] ВЫБИТ ПРЕДОХРАНИТЕЛЬ (нет запчастей) -> Отсек 3: сделайте запчасть на Верстаке, затем почините Щиток.")
		else:
			hints.append("[!] ВЫБИТ ПРЕДОХРАНИТЕЛЬ (нет лома) -> Вагон 3, Отсек 6 (Склад): возьмите лом -> Отсек 3: Верстак -> Щиток.")

	if ts.pipe_leak:
		if ts.spare_parts > 0:
			hints.append("[!] ПРОРЫВ ПАРОВОЙ ТРУБЫ -> Вагон 1, Отсек 3 (Машинный, слева): затяните Узел паровой магистрали.")
		elif ts.scrap_metal >= 2:
			hints.append("[!] ПРОРЫВ ПАРА (нет запчастей) -> Отсек 3: скрафтите запчасть на Верстаке -> почините трубу слева.")
		else:
			hints.append("[!] ПРОРЫВ ПАРА (нет лома) -> Вагон 3, Отсек 6 (Склад): возьмите лом -> Отсек 3: Верстак -> труба слева.")

	if ts.hull_breach:
		if ts.spare_parts > 0:
			hints.append("[!] ПРОБОИНА БРОНИ -> Вагон 1, Отсек 3 (Машинный, слева): используйте Сварочный пост.")
		else:
			hints.append("[!] ПРОБОИНА БРОНИ (нужна запчасть) -> Соберите лом в Отсеке 6 -> Верстак в Отсеке 3 -> Сварочный пост.")

	# 2. Котёл, давление, вода и топка
	if ts.steam_pressure > 13.0:
		hints.append("[!] ОПАСНОЕ ДАВЛЕНИЕ ПАРА (%.1f бар)! -> Отсек 1 (левая стена): откройте Клапан стравливания пара или Клапан продувки (Отсек 2)." % ts.steam_pressure)

	if ts.water_level < 25.0:
		if ts.water_tank_reserve > 1.0:
			hints.append("[!] МАЛО ВОДЫ В КОТЛЕ (%d%%) -> Отсек 1 (Бронерубка, левая стена): откройте красный Вентиль подачи воды." % int(ts.water_level))
		else:
			hints.append("[!] ВОДА В БАКЕ ЗАКОНЧИЛАСЬ -> Остановите поезд, наденьте снаряжение и выйдите через Шлюз (Вагон 3, Отсек 6).")

	if ts.player_holding_coal:
		hints.append("[*] В РУКАХ ЛОПАТА С УГЛЁМ -> Подойдите к Топке (Вагон 1, Отсек 2, левая стена) и нажмите E.")
	elif ts.coal_in_firebox < 22.0 or ts.steam_pressure < 2.2:
		if ts.coal_chute > 0:
			hints.append("[!] ТОПКА ГАСНЕТ / МАЛО ПАРА -> Вагон 1, Отсек 2 (Котельная): наберите уголь в лотке справа и закиньте в топку слева.")
		elif ts.coal_tender_reserve > 0:
			hints.append("[!] ЛОТОК УГЛЯ ПУСТ -> Вагон 3, Отсек 6 (Тендер, слева): перегрузите уголь из главного бункера в котельную.")
		else:
			hints.append("[!] УГОЛЬ ЗАКОНЧИЛСЯ -> Остановите поезд и выполните вылазку на дозаправку через Шлюз (Вагон 3, Отсек 6).")

	if ts.slag_level > 60.0:
		hints.append("[!] ШЛАК ДУШИТ ТОПКУ (%d%%) -> Вагон 1, Отсек 2 (Котельная, правая стена): нажмите E на Кочерге." % int(ts.slag_level))

	# 3. Электричество, смазка и ход
	if ts.battery_charge < 25.0 and not ts.dynamo_on and not ts.fuse_blown:
		hints.append("[!] САДИТСЯ БАТАРЕЯ (%d%%) -> Отсек 1 (Бронерубка, правое крыло пульта): включите Тумблер динамо-машины." % int(ts.battery_charge))

	if ts.engine_lubrication < 25.0:
		hints.append("[!] ДВИГАТЕЛЬ БЕЗ СМАЗКИ (%d%%) -> Вагон 1, Отсек 3 (Машинный, слева): нажмите E на Маслёнке." % int(ts.engine_lubrication))

	if ts.throttle > 0.1 and ts.brake > 0.4 and absf(ts.speed_kmh) < 1.0:
		hints.append("[i] ПОЕЗД СТОИТ НА ТОРМОЗЕ (%d%%) -> Отсек 1 (Бронерубка): уменьшите Воздушный тормоз через Q / ПКМ." % int(ts.brake * 100.0))

	# 4. Состояние машиниста
	if ts.warmth < 30.0:
		hints.append("[!] ВЫ ЗАМЕРЗАЕТЕ (%d%%) -> Вагон 2, Отсек 5 (Жилой, слева): выпейте горячий чай на Печке." % int(ts.warmth))
	if ts.stamina < 25.0:
		hints.append("[!] СИЛЬНАЯ УСТАЛОСТЬ (%d%%) -> Вагон 2, Отсек 5 (Жилой, слева): отдохните на Койке." % int(ts.stamina))
	if ts.health < 55.0:
		hints.append("[!] РАНЕНИЕ (%d%%) -> Вагон 2, Отсек 5 (Жилой, левая стена): используйте Аптечку." % int(ts.health))

	return hints


func _process(delta: float) -> void:
	if _log_timer > 0.0:
		_log_timer -= delta
		if _log_timer <= 0.0:
			log_label.text = ""

	if train_systems == null:
		return

	# Умная панель подсказок при неполадках (видна всегда, когда в поезде что-то не так!)
	var hints := _build_guidance_hints()
	if hints.size() > 0:
		alert_panel.visible = true
		var header := "ТРЕБУЕТСЯ ДЕЙСТВИЕ (%d):" % hints.size()
		# Показываем до 4 самых приоритетных подсказок одновременно, чтобы не перегружать экран
		var shown: PackedStringArray = [header]
		for i in range(mini(4, hints.size())):
			shown.append(hints[i])
		alert_label.text = "\n".join(shown)
	else:
		alert_panel.visible = false

	if not status_panel.visible:
		return

	var compartment := ""
	if player_node != null:
		compartment = train_systems.get_compartment_name(player_node.global_position)

	status_label.text = (
		"%s  [H скрыть]\n"
		+ "Скорость: %.1f км/ч | Пройдено: %.2f км | Броня: %d%%\n"
		+ "Пар: %.1f бар | Вода: %d%% (бак %d%%) | Топка: %d°C (шлак %d%%)\n"
		+ "Энергия: %d%% | Лом/Запчасти: %d/%d | Силы: %d%% | Тепло: %d%% | Дух: %d%%\n"
		+ "WASD+Shift — ходьба | E/ЛКМ, Q/ПКМ — приборы | Esc — курсор"
	) % [
		compartment,
		train_systems.speed_kmh, train_systems.distance_km, int(train_systems.armor_integrity),
		train_systems.steam_pressure, int(train_systems.water_level), int(train_systems.water_tank_reserve),
		int(train_systems.fire_temp), int(train_systems.slag_level),
		int(train_systems.battery_charge), train_systems.scrap_metal, train_systems.spare_parts,
		int(train_systems.stamina), int(train_systems.warmth), int(train_systems.morale)
	]
