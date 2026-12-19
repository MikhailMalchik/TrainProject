extends CanvasLayer

@export var train_systems_path: NodePath
@export var player_path: NodePath

@onready var prompt_label: Label = $PromptLabel
@onready var log_label: Label = $LogLabel
@onready var status_panel: PanelContainer = $StatusPanel
@onready var status_label: Label = $StatusPanel/StatusLabel

var train_systems: TrainSystems
var player_node: Node3D
var _log_timer: float = 0.0


func _ready() -> void:
	prompt_label.text = ""
	log_label.text = "Бронесостав готов к походу! 3 вагона, 6 отсеков — используйте Shift для быстрого шага."
	_log_timer = 7.0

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


func _process(delta: float) -> void:
	if _log_timer > 0.0:
		_log_timer -= delta
		if _log_timer <= 0.0:
			log_label.text = ""

	if train_systems == null or not status_panel.visible:
		return

	var compartment := ""
	if player_node != null:
		compartment = train_systems.get_compartment_name(player_node.global_position.z)

	var alerts: PackedStringArray = []
	if train_systems.fuse_blown:
		alerts.append("[!] ВЫБИТ ПРЕДОХРАНИТЕЛЬ (Отсек 3)")
	if train_systems.pipe_leak:
		alerts.append("[!] ПРОРЫВ ПАРА (Отсек 3)")
	if train_systems.hull_breach:
		alerts.append("[!] ПРОБОИНА БРОНИ (Отсек 3)")
	if train_systems.water_level < 20.0:
		alerts.append("[!] МАЛО ВОДЫ В КОТЛЕ")
	if train_systems.slag_level > 65.0:
		alerts.append("[!] ШЛАК В ТОПКЕ (Прочистите кочергой)")
	if train_systems.player_holding_coal:
		alerts.append("В РУКАХ: ЛОПАТА С УГЛЁМ")

	var alert_str := "\n".join(alerts)
	if alert_str != "":
		alert_str = "\n" + alert_str

	status_label.text = (
		"%s  [H скрыть]\n"
		+ "Скорость: %.1f км/ч | Пройдено: %.2f км | Броня: %d%%\n"
		+ "Пар: %.1f бар | Вода: %d%% (бак %d%%) | Топка: %d°C (шлак %d%%)\n"
		+ "Энергия: %d%% | Лом/Запчасти: %d/%d | Силы: %d%% | Тепло: %d%% | Дух: %d%%\n"
		+ "WASD+Shift — ходьба | E/ЛКМ, Q/ПКМ — приборы | Esc — курсор%s"
	) % [
		compartment,
		train_systems.speed_kmh, train_systems.distance_km, int(train_systems.armor_integrity),
		train_systems.steam_pressure, int(train_systems.water_level), int(train_systems.water_tank_reserve),
		int(train_systems.fire_temp), int(train_systems.slag_level),
		int(train_systems.battery_charge), train_systems.scrap_metal, train_systems.spare_parts,
		int(train_systems.stamina), int(train_systems.warmth), int(train_systems.morale),
		alert_str
	]
