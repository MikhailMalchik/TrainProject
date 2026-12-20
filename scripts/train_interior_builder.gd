extends Node3D

@export var train_systems_path: NodePath

var train_systems: TrainSystems
var mats: ProceduralMaterials

# Анимируемые и динамические узлы
var throttle_handle: Node3D
var reverser_handle: Node3D
var brake_handle: Node3D
var lower_aim_wheel: Node3D
var upper_aim_wheel: Node3D
var upper_elev_wheel: Node3D
var shutter_left: Node3D
var shutter_right: Node3D
var firebox_light: OmniLight3D
var headlight_spot: SpotLight3D
var water_sight_bar_cab: MeshInstance3D
var water_sight_bar_boiler: MeshInstance3D
var coal_chute_bin: Dictionary = {}
var coal_tender_bin: Dictionary = {}
var turret_ring: Node3D
var turret_status_label: Label3D
var upper_turret_pivot: Node3D
var upper_dome_pitch: Node3D
var upper_turret_barrels: Node3D
var upper_turret_label: Label3D
var upper_shutter_front: Node3D
var upper_searchlight_spot: SpotLight3D
var upper_muzzle_light: OmniLight3D
var console_screen: Label3D

# Живые стрелки аналоговых манометров в рубке
var needle_pressure: Node3D
var needle_speed: Node3D
var needle_battery: Node3D
var needle_boiler_psi: Node3D

# Тумблеры и лампы состояния
var cabin_lights: Array[OmniLight3D] = []
var cabin_lamp_meshes: Array[MeshInstance3D] = []
var sw_dynamo: Dictionary = {}
var sw_headlight: Dictionary = {}
var sw_shutters: Dictionary = {}
var sw_cabin_lights: Dictionary = {}
var sw_sanders: Dictionary = {}
var sw_upper_shutters: Dictionary = {}
var sw_upper_searchlight: Dictionary = {}
var sw_upper_lights: Dictionary = {}

var pressure_lamp: MeshInstance3D
var water_lamp: MeshInstance3D
var power_lamp: MeshInstance3D
var fuse_lamp: MeshInstance3D
var leak_lamp: MeshInstance3D
var armor_lamp: MeshInstance3D
var gramophone_lamp: MeshInstance3D

# Внешние движущиеся объекты
var passing_poles: Array[Node3D] = []
var _flicker_time: float = 0.0


func _ready() -> void:
	if train_systems_path != NodePath():
		train_systems = get_node(train_systems_path) as TrainSystems
	mats = ProceduralMaterials.new()
	_build_monstrous_hull()
	_build_zone1_control_cab()
	_build_zone2_boiler_firebox()
	_build_zone3_engine_workshop()
	_build_zone4_turret_post()
	_build_zone5_living_quarters()
	_build_zone6_tender_airlock()
	_build_kitbash_plaques_and_rivets()
	_build_exterior_scroller()


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool = true) -> MeshInstance3D:
	return PropFactory.add_box(parent, pos, size, mat, with_collision)


func _add_label3d(pos: Vector3, rot_y_deg: float, text: String, size: int = 24, col: Color = Color(0.9, 0.84, 0.7)) -> Label3D:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	lbl.text = text
	lbl.font_size = size
	lbl.pixel_size = 0.0042
	lbl.modulate = col
	add_child(lbl)
	return lbl


# --- Вспомогательный строитель секции отсека со СВОИМИ уникальными материалами стен, пола и потолка! ---
func _build_zone_shell(z_start: float, z_end: float, width: float, height: float, wall_mat: Material, floor_mat: Material, has_ladder_hatch: bool = false) -> void:
	var length := z_end - z_start
	var cz := (z_start + z_end) * 0.5

	# Пол со своей текстурой отсека
	_add_box(self, Vector3(0, -0.1, cz), Vector3(width, 0.2, length), floor_mat, true)

	# Матовый тёмный потолок (не бликует от ламп!) + вырез под вертикальную лестницу в Отсеке 4
	if not has_ladder_hatch:
		_add_box(self, Vector3(0, height + 0.1, cz), Vector3(width, 0.2, length), mats.mat_ceiling_dark, true)
	else:
		# Передняя плита (Z = 20.0..24.85)
		_add_box(self, Vector3(0.0, height + 0.1, 22.425), Vector3(width, 0.2, 4.85), mats.mat_ceiling_dark, true)
		# Задняя плита (Z = 26.05..29.0)
		_add_box(self, Vector3(0.0, height + 0.1, 27.525), Vector3(width, 0.2, 2.95), mats.mat_ceiling_dark, true)
		# Левая плита рядом с люком (X = -2.7..+1.05, Z = 24.85..26.05)
		_add_box(self, Vector3(-0.825, height + 0.1, 25.45), Vector3(3.75, 0.2, 1.2), mats.mat_ceiling_dark, true)
		# Правая плита рядом с люком (X = +2.25..+2.7, Z = 24.85..26.05)
		_add_box(self, Vector3(2.475, height + 0.1, 25.45), Vector3(0.45, 0.2, 1.2), mats.mat_ceiling_dark, true)

	# Глухие боковые стены со своей текстурой отсека
	_add_box(self, Vector3(-width * 0.5 - 0.12, height * 0.5, cz), Vector3(0.24, height, length), wall_mat, true)
	_add_box(self, Vector3(width * 0.5 + 0.12, height * 0.5, cz), Vector3(0.24, height, length), wall_mat, true)

	# Стальные шпангоуты каждые 4 м
	var rz := z_start + 2.0
	while rz < z_end - 0.5:
		var in_hatch := has_ladder_hatch and rz >= 24.5 and rz <= 26.4
		if not in_hatch:
			_add_box(self, Vector3(0, height - 0.1, rz), Vector3(width, 0.18, 0.18), mats.mat_steel_rib, false)
		else:
			_add_box(self, Vector3(-0.825, height - 0.1, rz), Vector3(3.75, 0.18, 0.18), mats.mat_steel_rib, false)
		_add_box(self, Vector3(-width * 0.5 + 0.08, height * 0.5, rz), Vector3(0.16, height, 0.18), mats.mat_steel_rib, false)
		_add_box(self, Vector3(width * 0.5 - 0.08, height * 0.5, rz), Vector3(0.16, height, 0.18), mats.mat_steel_rib, false)
		rz += 4.0

	# Медные паровые магистрали вдоль потолка
	PropFactory.add_cyl(self, Vector3(-width * 0.5 + 0.32, height - 0.32, cz), 0.06, 0.06, length - 0.1, mats.mat_copper, Vector3(90, 0, 0))
	PropFactory.add_cyl(self, Vector3(-width * 0.5 + 0.5, height - 0.32, cz), 0.045, 0.045, length - 0.1, mats.mat_copper, Vector3(90, 0, 0))
	PropFactory.add_cyl(self, Vector3(width * 0.5 - 0.32, height - 0.32, cz), 0.06, 0.06, length - 0.1, mats.mat_copper, Vector3(90, 0, 0))


func _build_bulkhead(z_pos: float, width: float, height: float, door_width: float = 1.5, label_front: String = "", label_back: String = "") -> void:
	var side_w := (width - door_width) * 0.5
	var side_x := (door_width + side_w) * 0.5
	_add_box(self, Vector3(-side_x, height * 0.5, z_pos), Vector3(side_w, height, 0.24), mats.mat_armor_mid, true)
	_add_box(self, Vector3(side_x, height * 0.5, z_pos), Vector3(side_w, height, 0.24), mats.mat_armor_mid, true)
	var top_h := height - 2.35
	_add_box(self, Vector3(0.0, 2.35 + top_h * 0.5, z_pos), Vector3(door_width, top_h, 0.24), mats.mat_armor_mid, true)
	# Стальная окантовка дверного проёма
	_add_box(self, Vector3(-door_width * 0.5, 1.18, z_pos), Vector3(0.1, 2.36, 0.3), mats.mat_steel_rib, false)
	_add_box(self, Vector3(door_width * 0.5, 1.18, z_pos), Vector3(0.1, 2.36, 0.3), mats.mat_steel_rib, false)
	_add_box(self, Vector3(0.0, 2.36, z_pos), Vector3(door_width + 0.14, 0.1, 0.3), mats.mat_steel_rib, false)
	if label_front != "":
		_add_label3d(Vector3(0.0, 2.68, z_pos - 0.16), 180.0, label_front, 26)
	if label_back != "":
		_add_label3d(Vector3(0.0, 2.68, z_pos + 0.16), 0.0, label_back, 26)


func _build_vestibule(z_start: float, z_end: float, title: String) -> void:
	var length := z_end - z_start
	var cz := (z_start + z_end) * 0.5
	var vw := 2.0
	var vh := 2.45
	_add_box(self, Vector3(0, -0.1, cz), Vector3(vw, 0.2, length), mats.mat_floor_grate, true)
	_add_box(self, Vector3(0, vh + 0.1, cz), Vector3(vw, 0.2, length), mats.mat_steel_rib, true)
	_add_box(self, Vector3(-vw * 0.5 - 0.1, vh * 0.5, cz), Vector3(0.2, vh, length), mats.mat_steel_rib, true)
	_add_box(self, Vector3(vw * 0.5 + 0.1, vh * 0.5, cz), Vector3(0.2, vh, length), mats.mat_steel_rib, true)
	PropFactory.build_caged_lamp(self, Vector3(0, vh - 0.16, cz), 1.6, mats, cabin_lights, cabin_lamp_meshes)
	_add_label3d(Vector3(-vw * 0.5 + 0.06, 1.75, cz), 90.0, title, 20)


# --- Построение 3-вагонного монструозного бронесостава с РАЗНЫМИ текстурами в каждом отсеке ---
func _build_monstrous_hull() -> void:
	var w := 5.4
	var h := 3.4

	# Вагон 1: три отдельных визуальных зоны!
	_build_zone_shell(-6.0, 2.0, w, h, mats.mat_armor_riveted, mats.mat_floor_grate, false)    # Отсек 1: Бронерубка
	_build_zone_shell(2.0, 10.0, w, h, mats.mat_boiler_soot, mats.mat_floor_soot, false)       # Отсек 2: Котельная в саже
	_build_zone_shell(10.0, 18.0, w, h, mats.mat_workshop_wall, mats.mat_floor_soot, false)    # Отсек 3: Машинный цех

	# Вагон 2: Боевой (защитная оливковая броня) + Жилой (дерево и уют!)
	_build_zone_shell(20.0, 29.0, w, h, mats.mat_turret_armor, mats.mat_floor_grate, true)     # Отсек 4: Боевой пост
	_build_zone_shell(29.0, 38.0, w, h, mats.mat_living_wall, mats.mat_floor_wood, false)      # Отсек 5: Жилой отсек

	# Вагон 3: Тендер-склад (гофрированный грузовой металл)
	_build_zone_shell(40.0, 52.0, w, h, mats.mat_cargo_wall, mats.mat_floor_cargo, false)      # Отсек 6: Склад-тендер

	_build_bulkhead(18.0, w, h, 1.6, "ПЕРЕХОД В ВАГОН 2 (БОЕВОЙ / ЖИЛОЙ)", "")
	_build_vestibule(18.0, 20.0, "МЕЖВАГОННЫЙ ПЕРЕХОД 1-2")
	_build_bulkhead(20.0, w, h, 1.6, "", "ОТСЕК 4: БОЕВОЙ ПОСТ")

	_build_bulkhead(38.0, w, h, 1.6, "ПЕРЕХОД В ВАГОН 3 (СКЛАД / ШЛЮЗ)", "")
	_build_vestibule(38.0, 40.0, "МЕЖВАГОННЫЙ ПЕРЕХОД 2-3")
	_build_bulkhead(40.0, w, h, 1.6, "", "ОТСЕК 6: ТЕНДЕР-СКЛАД")

	_build_bulkhead(2.0, w, h, 1.8, "ОТСЕК 2: КОТЕЛЬНАЯ И ТОПКА", "ОТСЕК 1: БРОНЕРУБКА")
	_build_bulkhead(10.0, w, h, 1.8, "ОТСЕК 3: МАШИННЫЙ И РЕМОНТ", "ОТСЕК 2: КОТЕЛЬНАЯ")
	_build_bulkhead(29.0, w, h, 1.8, "ОТСЕК 5: ЖИЛОЙ ОТСЕК", "ОТСЕК 4: БОЕВОЙ ПОСТ")

	# Передняя бронестенка (Z = -6.0) с двумя клёпаными смотровыми бронещелями на уровне глаз (Y = 1.48..1.96)
	_add_box(self, Vector3(0, 0.74, -6.0), Vector3(w, 1.48, 0.28), mats.mat_armor_riveted, true)
	_add_box(self, Vector3(0, 2.68, -6.0), Vector3(w, 1.44, 0.28), mats.mat_armor_riveted, true)
	_add_box(self, Vector3(0.0, 1.72, -6.0), Vector3(0.7, 0.48, 0.28), mats.mat_armor_riveted, true)
	_add_box(self, Vector3(-2.275, 1.72, -6.0), Vector3(0.85, 0.48, 0.28), mats.mat_armor_riveted, true)
	_add_box(self, Vector3(2.275, 1.72, -6.0), Vector3(0.85, 0.48, 0.28), mats.mat_armor_riveted, true)
	# Болтовые рамки вокруг обеих щелей (как на концепте рубки!)
	for sx in [-1.1, 1.1]:
		_add_box(self, Vector3(sx, 1.47, -5.85), Vector3(1.62, 0.08, 0.08), mats.mat_steel_rib, false)
		_add_box(self, Vector3(sx, 1.97, -5.85), Vector3(1.62, 0.08, 0.08), mats.mat_steel_rib, false)
		_add_box(self, Vector3(sx - 0.78, 1.72, -5.85), Vector3(0.08, 0.56, 0.08), mats.mat_steel_rib, false)
		_add_box(self, Vector3(sx + 0.78, 1.72, -5.85), Vector3(0.08, 0.56, 0.08), mats.mat_steel_rib, false)

	# Бронешторки (при открытии полностью уходят наверх на Y = 2.26!)
	shutter_left = _add_box(self, Vector3(-1.1, 2.26, -5.82), Vector3(1.56, 0.50, 0.06), mats.mat_armor_mid, false)
	shutter_right = _add_box(self, Vector3(1.1, 2.26, -5.82), Vector3(1.56, 0.50, 0.06), mats.mat_armor_mid, false)

	# Задняя бронестенка поезда (Z = 52.0)
	_add_box(self, Vector3(0, h * 0.5, 52.12), Vector3(w, h, 0.24), mats.mat_armor_riveted, true)

	# Промышленные потолочные фонари в сетке по всему составу
	PropFactory.build_caged_lamp(self, Vector3(-1.2, h - 0.18, -3.2), 2.5, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(1.2, h - 0.18, -3.2), 2.5, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(0.0, h - 0.18, 0.2), 2.2, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(0.0, h - 0.18, 6.0), 2.3, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(0.0, h - 0.18, 14.0), 2.5, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(0.0, h - 0.18, 23.0), 2.5, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(0.0, h - 0.18, 33.5), 2.5, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(0.0, h - 0.18, 44.5), 2.4, mats, cabin_lights, cabin_lamp_meshes)
	PropFactory.build_caged_lamp(self, Vector3(0.0, h - 0.18, 49.5), 2.2, mats, cabin_lights, cabin_lamp_meshes)


# ==============================================================================
# ОТСЕК 1: БРОНЕРУБКА УПРАВЛЕНИЯ (как на концепте кабины!)
# ==============================================================================
func _build_zone1_control_cab() -> void:
	# Верхние наклонные блоки выключателей над щелями + медные трубы (как на концепте!)
	_add_box(self, Vector3(0.0, 2.75, -5.68), Vector3(1.35, 0.42, 0.28), mats.mat_armor_mid, false)
	for ox in [-1.85, 1.85]:
		var side_box := _add_box(self, Vector3(ox, 2.85, -4.8), Vector3(0.85, 0.34, 0.9), mats.mat_armor_mid, false)
		side_box.rotation_degrees.z = -24.0 if ox < 0 else 24.0
	for px in [-0.3, -0.15, 0.0, 0.15, 0.3]:
		PropFactory.add_cyl(self, Vector3(px, 3.18, -4.2), 0.032, 0.032, 3.6, mats.mat_copper, Vector3(90, 0, 0))

	# Огромный П-образный клёпаный пульт управления (правое крыло продлено до Z=-2.35 под журнал приказов!)
	_add_box(self, Vector3(0.0, 0.48, -5.2), Vector3(4.65, 0.96, 1.18), mats.mat_console_panel, true)
	_add_box(self, Vector3(0.0, 1.14, -5.52), Vector3(4.45, 0.42, 0.44), mats.mat_armor_riveted, false)
	_add_box(self, Vector3(-2.15, 0.48, -3.7), Vector3(0.92, 0.96, 2.1), mats.mat_console_panel, true)
	_add_box(self, Vector3(2.15, 0.48, -3.55), Vector3(0.92, 0.96, 2.4), mats.mat_console_panel, true)

	# Реальный зелёно-янтарный ЭЛТ-экран со схемой путей + чистый дисплей телеметрии в рамке (выше крана тормоза!)
	_add_box(self, Vector3(0.32, 1.19, -5.3), Vector3(0.76, 0.30, 0.06), mats.mat_steel_rib, false)
	_add_box(self, Vector3(0.32, 1.19, -5.265), Vector3(0.68, 0.23, 0.015), mats.mat_crt_screen, false)
	_add_box(self, Vector3(-0.56, 1.24, -5.3), Vector3(0.84, 0.28, 0.05), mats.mat_steel_rib, false)
	console_screen = _add_label3d(Vector3(-0.56, 1.24, -5.27), 0.0, "ИНИЦИАЛИЗАЦИЯ...", 14, Color(0.45, 0.98, 0.56))

	# Реалистичные аналоговые манометры с чёткими русскими шкалами и живыми стрелками!
	needle_pressure = PropFactory.build_analog_gauge(self, Vector3(-1.70, 1.20, -5.27), Vector3.ZERO, 0.155, mats, mats.mat_gauge_pressure)
	needle_speed = PropFactory.build_analog_gauge(self, Vector3(-1.31, 1.20, -5.27), Vector3.ZERO, 0.155, mats, mats.mat_gauge_speed)
	needle_battery = PropFactory.build_analog_gauge(self, Vector3(1.06, 1.20, -5.27), Vector3.ZERO, 0.155, mats, mats.mat_gauge_voltage)
	PropFactory.build_analog_gauge(self, Vector3(-1.55, 2.38, -5.84), Vector3.ZERO, 0.16, mats, mats.mat_gauge_pressure)
	PropFactory.build_analog_gauge(self, Vector3(1.55, 2.38, -5.84), Vector3.ZERO, 0.16, mats, mats.mat_gauge_speed)

	# Индикаторные сигнальные лампы на приборной панели
	pressure_lamp = PropFactory.add_sphere(self, Vector3(-1.70, 0.99, -5.27), 0.032, mats.mat_green_glow)
	water_lamp = PropFactory.add_sphere(self, Vector3(-1.31, 0.99, -5.27), 0.032, mats.mat_green_glow)
	power_lamp = PropFactory.add_sphere(self, Vector3(1.06, 0.99, -5.27), 0.032, mats.mat_green_glow)

	# Дополнительный рельеф старой рубки: горизонтальный бронепояс, распредкоробки с кабелями на правой и левой стенах!
	_add_box(self, Vector3(-2.65, 2.32, -2.0), Vector3(0.08, 0.14, 7.6), mats.mat_steel_rib, false)
	_add_box(self, Vector3(2.65, 2.32, -2.0), Vector3(0.08, 0.14, 7.6), mats.mat_steel_rib, false)
	_add_box(self, Vector3(2.62, 1.95, -0.6), Vector3(0.14, 0.42, 0.36), mats.mat_armor_mid, false)
	PropFactory.add_cyl(self, Vector3(2.64, 2.6, -0.6), 0.025, 0.025, 1.2, mats.mat_steel_rib)
	_add_box(self, Vector3(-2.62, 1.85, -0.8), Vector3(0.12, 0.52, 0.48), mats.mat_armor_mid, false)
	PropFactory.add_cyl(self, Vector3(-2.64, 2.6, -0.8), 0.03, 0.03, 1.3, mats.mat_copper)

	# Настоящие многодетальные органы управления на пульте:
	throttle_handle = PropFactory.build_notched_lever(
		self, Vector3(1.25, 0.98, -4.85), 1.15, mats,
		"throttle", "Регулятор тяги пара", "[E/ЛКМ] +20%", "[Q/ПКМ] -20%", mats.mat_brass
	)
	reverser_handle = PropFactory.build_notched_lever(
		self, Vector3(0.75, 0.98, -4.85), 0.85, mats,
		"reverser", "Рычаг реверса хода", "[E/ЛКМ] Вперёд", "[Q/ПКМ] Назад", mats.mat_red_valve
	)
	brake_handle = PropFactory.build_brake_stand(
		self, Vector3(-0.62, 1.02, -4.85), mats,
		"brake", "Кран воздушного тормоза", "[E/ЛКМ] +20%", "[Q/ПКМ] -20%"
	)
	sw_sanders = PropFactory.build_toggle_switch(
		self, Vector3(-1.28, 0.98, -4.85), Vector3.ZERO, mats,
		"sanders", "Тумблер песочницы под колёса", "[E/ЛКМ] Вкл / Выкл (+сцепление)", false, mats.mat_off_lamp
	)

	# Блок промышленных тумблеров и защищённых красных кнопок (правое крыло пульта)
	sw_dynamo = PropFactory.build_toggle_switch(self, Vector3(1.92, 0.98, -4.35), Vector3(0, -90, 0), mats, "dynamo", "Тумблер динамо-машины", "[E/ЛКМ] Вкл / Выкл", true, mats.mat_amber_glow)
	sw_headlight = PropFactory.build_toggle_switch(self, Vector3(1.92, 0.98, -4.02), Vector3(0, -90, 0), mats, "headlight", "Тумблер главного прожектора", "[E/ЛКМ] Вкл / Выкл", false, mats.mat_lamp_warm)
	sw_shutters = PropFactory.build_toggle_switch(self, Vector3(1.92, 0.98, -3.68), Vector3(0, -90, 0), mats, "shutters", "Привод бронешторок рубки", "[E/ЛКМ] Закрыть / Открыть", true, mats.mat_off_lamp)
	sw_cabin_lights = PropFactory.build_toggle_switch(self, Vector3(1.92, 0.98, -3.35), Vector3(0, -90, 0), mats, "cabin_lights", "Выключатель освещения отсеков", "[E/ЛКМ] Вкл / Выкл", false, mats.mat_blue_glow)

	# Клапан парового гудка (латунная кнопка-грибок)
	var horn_i := PropFactory.make_interactable(self, Vector3(1.92, 1.02, -3.02), Vector3(0.22, 0.22, 0.22), "horn", "Паровой гудок", "[E/ЛКМ] Подать гудок")
	PropFactory.add_cyl(horn_i, Vector3(0, -0.02, 0), 0.08, 0.09, 0.05, mats.mat_steel_rib)
	PropFactory.add_cyl(horn_i, Vector3(0, 0.04, 0), 0.065, 0.055, 0.06, mats.mat_brass)

	# Планшет с приказами плотно стоит на продлённом правом крыле пульта (Y=0.96), а интерком — на стене!
	PropFactory.build_clipboard_orders(self, Vector3(2.12, 0.99, -2.62), Vector3(0, -90, 8), mats, "route_orders")
	PropFactory.build_intercom(self, Vector3(2.63, 1.55, -2.05), Vector3(0, 180, 0), mats, "intercom")

	# Левая стена рубки: вертикальные медные трубы, 2 красных 3D-вентиля ВЫШЕ стола (Y=1.26 и Y=1.76!), смотровое стекло и поддувало!
	PropFactory.add_cyl(self, Vector3(-2.6, 1.85, -3.8), 0.065, 0.065, 2.8, mats.mat_copper)
	PropFactory.add_cyl(self, Vector3(-2.6, 1.85, -4.3), 0.045, 0.045, 2.8, mats.mat_copper)
	PropFactory.build_handwheel(self, Vector3(-2.52, 1.76, -3.8), 0.20, Vector3(0, 0, -90), mats.mat_red_valve, mats, "water_valve", "Вентиль подачи воды в котёл", "[E/ЛКМ] Открыть / Закрыть")
	PropFactory.build_handwheel(self, Vector3(-2.52, 1.26, -3.8), 0.20, Vector3(0, 0, -90), mats.mat_red_valve, mats, "steam_vent", "Клапан стравливания пара", "[E/ЛКМ] Открыть / Закрыть")

	# Смотровое стекло уровня воды в рубке (выше крыла стола!) + тёплый отблеск поддувала под столом
	PropFactory.add_cyl(self, Vector3(-2.58, 1.65, -4.3), 0.06, 0.06, 0.62, mats.mat_steel_rib)
	water_sight_bar_cab = PropFactory.add_cyl(self, Vector3(-2.55, 1.65, -4.3), 0.036, 0.036, 0.52, mats.mat_amber_glow)
	_add_box(self, Vector3(-2.62, 0.42, -4.3), Vector3(0.08, 0.45, 0.72), mats.mat_fire_embers, false)
	for gz in [-4.52, -4.38, -4.24, -4.1]:
		_add_box(self, Vector3(-2.56, 0.42, gz), Vector3(0.04, 0.48, 0.035), mats.mat_steel_rib, false)

	# Главный прожектор наружу
	headlight_spot = SpotLight3D.new()
	headlight_spot.position = Vector3(0.0, 2.2, -6.4)
	headlight_spot.light_color = Color(1.0, 0.9, 0.65)
	headlight_spot.light_energy = 12.0
	headlight_spot.spot_range = 75.0
	headlight_spot.spot_angle = 35.0
	headlight_spot.shadow_enabled = true
	add_child(headlight_spot)


# ==============================================================================
# ОТСЕК 2: ГИГАНТСКАЯ КОТЕЛЬНАЯ И ГЛУБОКАЯ ТОПКА (с вырезом внутри котла!)
# ==============================================================================
func _build_zone2_boiler_firebox() -> void:
	# Корпус парового котла из 4 блоков вокруг ГЛУБОКОЙ камеры топки (Z=5.28..6.72, Y=0.58..1.58, глубина 1 м!)
	_add_box(self, Vector3(-1.75, 0.29, 6.0), Vector3(1.85, 0.58, 5.4), mats.mat_boiler_soot, true)      # Под котла
	_add_box(self, Vector3(-1.75, 2.22, 6.0), Vector3(1.85, 1.28, 5.4), mats.mat_boiler_soot, true)      # Верх котла
	_add_box(self, Vector3(-1.75, 1.08, 4.29), Vector3(1.85, 1.0, 1.98), mats.mat_boiler_soot, true)     # Передняя колонна
	_add_box(self, Vector3(-1.75, 1.08, 7.71), Vector3(1.85, 1.0, 1.98), mats.mat_boiler_soot, true)     # Задняя колонна
	_add_box(self, Vector3(-2.28, 1.08, 6.0), Vector3(0.78, 1.0, 1.44), mats.mat_boiler_soot, true)      # Задняя стенка за топкой

	# Медная арматура и крупный реалистичный манометр давления пара котла над топкой
	PropFactory.add_cyl(self, Vector3(-0.78, 2.25, 6.0), 0.055, 0.055, 4.6, mats.mat_copper, Vector3(90, 0, 0))
	needle_boiler_psi = PropFactory.build_analog_gauge(self, Vector3(-0.76, 2.38, 6.0), Vector3(0, 90, 0), 0.21, mats, mats.mat_gauge_pressure)

	# Глубокая двухстворчатая чугунная топка с 3D-камерой, колосниками и 2 рядами углей!
	firebox_light = PropFactory.build_firebox(self, Vector3(-0.78, 1.05, 6.0), mats, "firebox")

	# Смотровое стекло уровня воды котла
	PropFactory.add_cyl(self, Vector3(-0.78, 1.98, 4.35), 0.075, 0.075, 0.85, mats.mat_brass)
	water_sight_bar_boiler = PropFactory.add_cyl(self, Vector3(-0.73, 1.98, 4.35), 0.048, 0.048, 0.72, mats.mat_amber_glow)
	_add_label3d(Vector3(-0.72, 2.55, 4.35), 90.0, "УРОВЕНЬ ВОДЫ", 18)

	# Красный 3D-вентиль продувки котла
	PropFactory.build_handwheel(self, Vector3(-0.76, 1.25, 7.65), 0.24, Vector3(0, 0, -90), mats.mat_red_valve, mats, "blowdown_valve", "Вентиль продувки котла", "[E/ЛКМ] Сбросить избыточное давление")

	# Полноценный полый ящик-бункер угля справа (видно, как уровень угля реально убывает!)
	coal_chute_bin = PropFactory.build_coal_bunker_and_shovel(self, Vector3(1.94, 0.0, 6.2), 3.1, mats, "coal_bunker", "Ящик с углём и лопата", "[E/ЛКМ] Набрать уголь на лопату", true)
	_add_label3d(Vector3(2.45, 2.15, 6.2), -90.0, "ЯЩИК С УГЛЁМ (КОТЕЛЬНАЯ)", 22)

	# Кочерга и грабли для прочистки шлака
	PropFactory.build_slag_poker(self, Vector3(2.55, 1.25, 3.8), mats, "slag_poker")


# ==============================================================================
# ОТСЕК 3: МАШИННО-РЕМОНТНЫЙ ОТСЕК (все узлы жёстко стоят на полу, раме и стенах!)
# ==============================================================================
func _build_zone3_engine_workshop() -> void:
	# Паровой двигатель, динамо-генератор, маховик и маслёнка (плотно на раме!)
	PropFactory.build_steam_engine_oiler(self, Vector3(-1.35, 0.0, 14.0), mats, "lubricate_engine")
	# Фланцевый узел паровой магистрали вынесен на Z=15.55 (далеко от маховика, никакого пересечения!)
	leak_lamp = PropFactory.build_pipe_repair_joint(self, Vector3(-0.82, 1.38, 15.55), mats, "pipe_repair")
	# Сварочный пост брони — плотно на левой бронестене (X=-2.64), баллон стоит ровно на полу!
	armor_lamp = PropFactory.build_armor_weld_station(self, Vector3(-2.64, 1.35, 16.9), mats, "armor_weld")
	# Ремонтный верстак с 3D-тисками, шестернёй и ключом справа
	PropFactory.build_workbench_vise(self, Vector3(1.95, 0.0, 14.8), mats, "workbench")
	_add_label3d(Vector3(2.52, 2.08, 14.8), -90.0, "РЕМОНТНЫЙ ВЕРСТАК", 22)
	# Электрощит плотно на правой стене (X=2.61) с кабелепроводами!
	fuse_lamp = PropFactory.build_fuse_cabinet(self, Vector3(2.61, 1.55, 12.1), Vector3.ZERO, mats, "fuse_box")


# ==============================================================================
# ОТСЕК 4: БОЕВОЙ ПОСТ + ВЕРТИКАЛЬНАЯ ЛЕСТНИЦА + 2-Й ЯРУС (БРОНЕКУПОЛ)
# ==============================================================================
func _build_zone4_turret_post() -> void:
	# Кольцевой погон башни (синхронизирован с бронекуполом!)
	turret_ring = Node3D.new()
	turret_ring.position = Vector3(-0.65, 2.65, 23.1)
	add_child(turret_ring)
	PropFactory.add_cyl(turret_ring, Vector3(0, 0.35, 0), 0.95, 0.95, 0.42, mats.mat_armor_mid)
	PropFactory.add_cyl(turret_ring, Vector3(0, -0.35, -0.35), 0.11, 0.11, 0.95, mats.mat_brass) # Перископ

	# Пульт нижней башни с 3D-вентилем поворота и красной гашеткой
	_add_box(self, Vector3(-1.8, 0.55, 23.6), Vector3(1.2, 1.1, 2.2), mats.mat_armor_mid, true)
	lower_aim_wheel = PropFactory.build_handwheel(
		self, Vector3(-1.38, 1.24, 23.0), 0.24, Vector3(0, 0, -45), mats.mat_brass, mats,
		"turret_aim", "Вентиль поворота башни и купола", "[Удерж. E/ЛКМ] Вправо", "[Удерж. Q/ПКМ] Влево"
	)
	var low_fire := PropFactory.make_interactable(self, Vector3(-1.42, 1.17, 24.0), Vector3(0.32, 0.28, 0.32), "turret_fire", "Гашетка нижнего калибра", "[E/ЛКМ] ДАТЬ ЗАЛП!")
	PropFactory.add_box(low_fire, Vector3(0, -0.05, 0), Vector3(0.24, 0.08, 0.24), mats.mat_steel_rib)
	PropFactory.add_cyl(low_fire, Vector3(0, 0.04, 0), 0.085, 0.095, 0.1, mats.mat_red_valve)
	turret_status_label = _add_label3d(Vector3(-1.75, 1.98, 23.6), 90.0, "БАШНЯ ГОТОВА", 22, Color(1.0, 0.78, 0.35))

	# Стеллаж боекомплекта со снарядами (слева)
	_add_box(self, Vector3(-1.9, 1.0, 26.8), Vector3(1.2, 2.0, 2.4), mats.mat_armor_mid, true)
	var ammo_i := PropFactory.make_interactable(self, Vector3(-1.3, 1.15, 26.8), Vector3(0.55, 0.85, 1.7), "ammo_rack", "Стеллаж боекомплекта (1-й ярус)", "[E/ЛКМ] Зарядить снаряд", "[Q/ПКМ] Сменить тип БК")
	for sz in [-0.55, -0.28, 0.0, 0.28, 0.55]:
		PropFactory.add_cyl(ammo_i, Vector3(-0.08, 0.0, sz), 0.055, 0.065, 0.55, mats.mat_brass)
		PropFactory.add_cyl(ammo_i, Vector3(-0.08, 0.34, sz), 0.012, 0.055, 0.14, mats.mat_steel_rib)
	_add_label3d(Vector3(-2.45, 2.25, 26.8), 90.0, "БОЕКОМПЛЕКТ", 22)

	# 3D-вентиль охлаждения стволов (матовый синий крашеный металл, НЕ светится!)
	PropFactory.build_handwheel(self, Vector3(-2.5, 1.35, 21.4), 0.22, Vector3(0, 0, -90), mats.mat_blue_valve, mats, "barrel_coolant", "Вентиль охлаждения стволов", "[E/ЛКМ] Охладить орудие")

	# Вертикальная лестница и 2-й ярус (бронекупол)
	_build_upper_turret_deck()


# ==============================================================================
# 2-Й ЯРУС: ВЕРТИКАЛЬНАЯ ЛЕСТНИЦА И ДВУХОСЕВОЙ БРОНЕКУПОЛ С ОСАДНОЙ ПУШКОЙ
# ==============================================================================
func _build_upper_turret_deck() -> void:
	var deck_y := 3.6
	var dome_center := Vector3(0.0, deck_y, 24.5)
	var dome_r := 3.30

	# Боковые уширители пола 2-го яруса
	_add_box(self, Vector3(-3.05, deck_y - 0.1, 24.5), Vector3(0.75, 0.2, 6.8), mats.mat_armor_riveted, true)
	_add_box(self, Vector3(3.05, deck_y - 0.1, 24.5), Vector3(0.75, 0.2, 6.8), mats.mat_armor_riveted, true)

	# --- 1. НАСТОЯЩАЯ ВЕРТИКАЛЬНАЯ ЛЕСТНИЦА В КОМПАКТНОМ ЛЮКЕ (X = 1.65, Z = 25.95) ---
	PropFactory.build_vertical_ladder(self, Vector3(1.65, 0.0, 25.92), deck_y, mats)
	# Задняя опорная колонна лестницы (чтобы перекладины не висели в воздухе!)
	_add_box(self, Vector3(1.65, deck_y * 0.5, 26.18), Vector3(0.9, deck_y, 0.18), mats.mat_steel_rib, true)
	_add_label3d(Vector3(1.65, 2.38, 25.72), 180.0, "ВЕРТИКАЛЬНАЯ ЛЕСТНИЦА\nВ БРОНЕКУПОЛ (W/Space ↑)", 20, Color(1.0, 0.82, 0.4))

	# Зона подъёма по вертикальной лестнице (Area3D)
	var ladder_area := Area3D.new()
	ladder_area.name = "LadderZone"
	ladder_area.position = Vector3(1.65, 2.2, 25.45)
	var lcol := CollisionShape3D.new()
	var lshape := BoxShape3D.new()
	lshape.size = Vector3(1.05, 4.5, 1.15)
	lcol.shape = lshape
	ladder_area.add_child(lcol)
	add_child(ladder_area)
	ladder_area.body_entered.connect(func(body: Node) -> void:
		if body.has_method("set_on_ladder"):
			body.set_on_ladder(true)
	)
	ladder_area.body_exited.connect(func(body: Node) -> void:
		if body.has_method("set_on_ladder"):
			body.set_on_ladder(false)
	)

	# Компактное ограждение люка на полу 2-го яруса (выход открыт вперёд по Z = 24.85!)
	_add_box(self, Vector3(1.02, deck_y + 0.44, 25.45), Vector3(0.08, 0.88, 1.24), mats.mat_steel_rib, true)
	_add_box(self, Vector3(2.28, deck_y + 0.44, 25.45), Vector3(0.08, 0.88, 1.24), mats.mat_steel_rib, true)
	_add_box(self, Vector3(1.65, deck_y + 0.44, 26.08), Vector3(1.32, 0.88, 0.08), mats.mat_steel_rib, true)

	# Неподвижный бронированный барбет (основание купола + невидимая граница)
	for i in range(12):
		var seg := Node3D.new()
		seg.position = dome_center
		seg.rotation.y = float(i) * (TAU / 12.0)
		add_child(seg)
		_add_box(seg, Vector3(0.0, 0.55, -dome_r - 0.06), Vector3(1.92, 1.15, 0.2), mats.mat_steel_rib, true)
		_add_box(seg, Vector3(0.0, 0.08, -dome_r + 0.14), Vector3(1.82, 0.16, 0.24), mats.mat_brass, false)
		var bound := StaticBody3D.new()
		var bcol := CollisionShape3D.new()
		var bshape := BoxShape3D.new()
		bshape.size = Vector3(1.85, 3.2, 0.18)
		bcol.shape = bshape
		bound.position = Vector3(0.0, 1.6, -dome_r + 0.12)
		bound.add_child(bcol)
		seg.add_child(bound)

	# --- 2. ДВУХОСЕВОЙ ГЕРМЕТИЧНЫЙ БРОНЕКУПОЛ: ПОВОРОТ 360° + ВЕРТИКАЛЬНЫЙ НАКЛОН (-6°..+24°) БЕЗ ЩЕЛЕЙ СНИЗУ! ---
	upper_turret_pivot = Node3D.new()
	upper_turret_pivot.position = dome_center
	add_child(upper_turret_pivot)

	var facet_w := 1.88
	var wall_thick := 0.24

	# Внешняя броневая юбка-воротник (вращается на 360° по горизонтали, НЕ качается по вертикали — наглухо закрывает любую щель при подъёме пушки!)
	for i in range(12):
		var cseg := Node3D.new()
		cseg.rotation.y = float(i) * (TAU / 12.0)
		upper_turret_pivot.add_child(cseg)
		if i == 0:
			# Передний бронефартук до Y = 5.26 (ровно под смотровую щель, наглухо перекрывает низ при +24°!)
			_add_box(cseg, Vector3(0.0, 0.83, -dome_r - 0.14), Vector3(facet_w + 0.14, 1.66, 0.16), mats.mat_turret_armor, false)
		else:
			# Боковые и задние стенки юбки до Y = 5.55 (перекрывают зазоры со всех сторон при любом наклоне!)
			_add_box(cseg, Vector3(0.0, 0.98, -dome_r - 0.14), Vector3(facet_w + 0.14, 1.96, 0.16), mats.mat_turret_armor, false)

	# Качающийся узел ВСЕГО бронекупола (ось на Y = 3.6 + 1.15 = 4.75 м)
	upper_dome_pitch = Node3D.new()
	upper_dome_pitch.position = Vector3(0.0, 1.15, 0.0)
	upper_turret_pivot.add_child(upper_dome_pitch)

	for i in range(12):
		var seg := Node3D.new()
		seg.rotation.y = float(i) * (TAU / 12.0)
		upper_dome_pitch.add_child(seg)

		if i == 0:
			# ЛИЦЕВАЯ ГРАНЬ: бронефартук вниз до -0.95 (при +24° = Y 5.22 < 5.26, БЕЗ ДЫР!), щель на +0.55..+0.99
			_add_box(seg, Vector3(0.0, -0.20, -dome_r), Vector3(facet_w, 1.50, wall_thick), mats.mat_turret_armor, false)
			_add_box(seg, Vector3(0.0, 1.30, -dome_r), Vector3(facet_w, 0.62, wall_thick), mats.mat_turret_armor, false)
			_add_box(seg, Vector3(-0.76, 0.77, -dome_r), Vector3(0.36, 0.46, wall_thick), mats.mat_turret_armor, false)
			_add_box(seg, Vector3(0.76, 0.77, -dome_r), Vector3(0.36, 0.46, wall_thick), mats.mat_turret_armor, false)
			upper_shutter_front = _add_box(seg, Vector3(0.0, 1.24, -dome_r + 0.16), Vector3(1.24, 0.48, 0.06), mats.mat_armor_mid, false)
		else:
			# Боковые и задние грани начинаются от +0.10 (зад) / -0.45 (передние бока) — не проваливаются вниз и всегда перекрыты юбкой!
			var cos_a := cos(float(i) * (TAU / 12.0))
			var bot_y := lerpf(0.10, -0.65, clampf((cos_a + 1.0) * 0.5, 0.0, 1.0))
			var top_y := 1.62
			var h_seg := top_y - bot_y
			_add_box(seg, Vector3(0.0, bot_y + h_seg * 0.5, -dome_r), Vector3(facet_w, h_seg, wall_thick), mats.mat_turret_armor, false)

		_add_box(seg, Vector3(facet_w * 0.48, 0.85, -dome_r + 0.15), Vector3(0.14, 1.55, 0.16), mats.mat_steel_rib, false)
		var roof_slope := _add_box(seg, Vector3(0.0, 1.98, -dome_r * 0.68), Vector3(facet_w * 1.06, 0.2, 2.15), mats.mat_ceiling_dark, false)
		roof_slope.rotation.x = deg_to_rad(-32.0)

	_add_box(upper_dome_pitch, Vector3(0.0, 2.52, 0.0), Vector3(3.5, 0.24, 3.5), mats.mat_ceiling_dark, false)

	# --- 3. ГИГАНТСКАЯ ОСАДНАЯ ПУШКА ПОЧТИ НА ВЕСЬ КУПОЛ ---
	_add_box(upper_dome_pitch, Vector3(0.0, -0.18, -1.05), Vector3(1.48, 0.72, 4.1), mats.mat_armor_mid, false)
	PropFactory.add_cyl(upper_dome_pitch, Vector3(-0.82, 0.08, -1.1), 0.18, 0.18, 3.6, mats.mat_brass, Vector3(90, 0, 0))
	PropFactory.add_cyl(upper_dome_pitch, Vector3(0.82, 0.08, -1.1), 0.18, 0.18, 3.6, mats.mat_brass, Vector3(90, 0, 0))
	_add_box(upper_dome_pitch, Vector3(0.0, -0.25, 1.35), Vector3(0.95, 0.22, 1.25), mats.mat_steel_rib, false)

	upper_turret_barrels = Node3D.new()
	upper_turret_barrels.position = Vector3(0.0, 0.25, 0.0)
	upper_dome_pitch.add_child(upper_turret_barrels)
	_add_box(upper_turret_barrels, Vector3(0.0, 0.0, 0.25), Vector3(1.18, 0.92, 1.65), mats.mat_armor_riveted, false)
	_add_box(upper_turret_barrels, Vector3(0.0, 0.0, 1.12), Vector3(0.92, 0.68, 0.28), mats.mat_brass, false)
	_add_box(upper_turret_barrels, Vector3(0.0, 0.04, -1.95), Vector3(0.84, 0.74, 2.85), mats.mat_steel_rib, false)
	PropFactory.add_cyl(upper_turret_barrels, Vector3(-0.24, 0.06, -4.6), 0.17, 0.19, 4.6, mats.mat_armor_riveted, Vector3(90, 0, 0))
	PropFactory.add_cyl(upper_turret_barrels, Vector3(0.24, 0.06, -4.6), 0.17, 0.19, 4.6, mats.mat_armor_riveted, Vector3(90, 0, 0))
	_add_box(upper_turret_barrels, Vector3(0.0, 0.06, -6.9), Vector3(0.96, 0.52, 0.65), mats.mat_armor_mid, false)

	upper_muzzle_light = OmniLight3D.new()
	upper_muzzle_light.position = Vector3(0.0, 0.35, -dome_r - 2.4)
	upper_muzzle_light.light_color = Color(1.0, 0.58, 0.15)
	upper_muzzle_light.light_energy = 0.0
	upper_muzzle_light.omni_range = 16.0
	upper_dome_pitch.add_child(upper_muzzle_light)

	upper_searchlight_spot = SpotLight3D.new()
	upper_searchlight_spot.position = Vector3(0.0, 1.65, -dome_r - 0.15)
	upper_searchlight_spot.light_color = Color(0.95, 0.96, 1.0)
	upper_searchlight_spot.light_energy = 16.0
	upper_searchlight_spot.spot_range = 95.0
	upper_searchlight_spot.spot_angle = 28.0
	upper_searchlight_spot.shadow_enabled = true
	upper_searchlight_spot.visible = false
	upper_dome_pitch.add_child(upper_searchlight_spot)

	upper_turret_label = Label3D.new()
	upper_turret_label.position = Vector3(0.0, 1.24, -dome_r + 0.22)
	upper_turret_label.text = "БРОНЕКУПОЛ ГОТОВ"
	upper_turret_label.font_size = 20
	upper_turret_label.pixel_size = 0.0045
	upper_turret_label.modulate = Color(0.45, 1.0, 0.6)
	upper_dome_pitch.add_child(upper_turret_label)

	# Табличка ОРУДИЙНЫЙ ПОСТ и ровные вертикальные заклёпки на лицевой грани купола!
	PropFactory.place_kitbash(upper_dome_pitch, "Plaque_Turret_Sector.glb", Vector3(0.0, 1.48, -dome_r + 0.14), Vector3(90, 0, 0), 1.3)
	PropFactory.place_rivet_vertical(upper_dome_pitch, "Rivet_Strip_Long_8.glb", Vector3(-0.76, -0.15, -dome_r + 0.13), 0.0, 1.35)
	PropFactory.place_rivet_vertical(upper_dome_pitch, "Rivet_Strip_Long_8.glb", Vector3(0.76, -0.15, -dome_r + 0.13), 0.0, 1.35)

	PropFactory.build_caged_lamp(upper_dome_pitch, Vector3(0.0, 2.28, 0.0), 2.8, mats, cabin_lights, cabin_lamp_meshes)

	# --- 4. КОМАНДИРСКАЯ ТУМБА КУПОЛА С 3D-ВЕНТИЛЯМИ И ЗАЩИЩЁННЫМИ ТУМБЛЕРАМИ ---
	var ped_pos := Vector3(-1.42, deck_y, 25.4)
	_add_box(self, ped_pos + Vector3(0.0, 0.52, 0.0), Vector3(1.16, 1.04, 1.28), mats.mat_armor_mid, true)

	upper_aim_wheel = PropFactory.build_handwheel(
		self, ped_pos + Vector3(-0.30, 1.18, -0.35), 0.24, Vector3(28, 0, 0), mats.mat_brass, mats,
		"upper_turret_aim", "Вентиль поворота бронекупола (360°)", "[Удерж. E/ЛКМ] Вправо", "[Удерж. Q/ПКМ] Влево"
	)
	upper_elev_wheel = PropFactory.build_handwheel(
		self, ped_pos + Vector3(0.30, 1.18, -0.35), 0.24, Vector3(28, 0, 0), mats.mat_copper, mats,
		"upper_turret_elev", "Вентиль вертикального наклона купола", "[Удерж. E/ЛКМ] Вверх", "[Удерж. Q/ПКМ] Вниз"
	)
	var up_fire := PropFactory.make_interactable(self, ped_pos + Vector3(0.0, 1.13, 0.02), Vector3(0.32, 0.28, 0.32), "upper_turret_fire", "Гашетка осадной пушки купола", "[E/ЛКМ] ОГОНЬ!")
	PropFactory.add_box(up_fire, Vector3(0, -0.05, 0), Vector3(0.24, 0.08, 0.24), mats.mat_steel_rib)
	PropFactory.add_cyl(up_fire, Vector3(0, 0.04, 0), 0.09, 0.1, 0.1, mats.mat_red_valve)

	var up_ammo := PropFactory.make_interactable(self, ped_pos + Vector3(0.0, 1.14, 0.44), Vector3(0.75, 0.28, 0.34), "upper_ammo_rack", "Кассеты снарядов купола", "[E/ЛКМ] Перезарядить (6 выстр.)")
	PropFactory.add_box(up_ammo, Vector3(0, -0.04, 0), Vector3(0.68, 0.14, 0.28), mats.mat_crate)
	for ax in [-0.22, -0.07, 0.08, 0.23]:
		PropFactory.add_cyl(up_ammo, Vector3(ax, 0.05, 0), 0.04, 0.04, 0.22, mats.mat_brass, Vector3(90, 0, 0))

	sw_upper_shutters = PropFactory.build_toggle_switch(self, ped_pos + Vector3(-0.42, 1.06, 0.06), Vector3.ZERO, mats, "upper_shutters", "Бронешторка щели купола", "[E/ЛКМ] Закрыть / Открыть", true, mats.mat_off_lamp)
	sw_upper_searchlight = PropFactory.build_toggle_switch(self, ped_pos + Vector3(0.42, 1.06, 0.06), Vector3.ZERO, mats, "upper_searchlight", "Прожектор купола", "[E/ЛКМ] Вкл / Выкл", false, mats.mat_off_lamp)
	sw_upper_lights = PropFactory.build_toggle_switch(self, ped_pos + Vector3(0.42, 1.06, 0.36), Vector3.ZERO, mats, "cabin_lights", "Выключатель освещения состава", "[E/ЛКМ] Вкл / Выкл", false, mats.mat_blue_glow)

	# Крышные детали Вагона 1 (видны из щели купола!)
	PropFactory.add_cyl(self, Vector3(0.0, 4.35, 5.2), 0.56, 0.62, 1.6, mats.mat_armor_mid)
	PropFactory.add_cyl(self, Vector3(0.0, 4.35, 8.2), 0.56, 0.62, 1.6, mats.mat_armor_mid)
	_add_box(self, Vector3(0.0, 3.85, 13.5), Vector3(2.2, 0.55, 4.2), mats.mat_steel_rib, false)


# ==============================================================================
# ОТСЕК 5: ЖИЛОЙ ОТСЕК И ШТУРМАНСКАЯ (все предметы плотно стоят на столешнице Y=0.965 и стенах!)
# ==============================================================================
func _build_zone5_living_quarters() -> void:
	PropFactory.build_bunk_bed(self, Vector3(-1.75, 0.52, 34.5), mats, "bunk_bed")
	_add_label3d(Vector3(-2.5, 1.75, 34.5), 90.0, "ЗОНА ОТДЫХА", 22)

	PropFactory.build_stove_kettle(self, Vector3(-1.95, 0.0, 31.4), mats, "stove_tea")
	PropFactory.build_medkit(self, Vector3(-2.62, 1.58, 32.8), Vector3.ZERO, mats, "medkit")

	PropFactory.build_route_map_table(self, Vector3(1.85, 0.0, 33.1), mats, "route_map")
	PropFactory.build_radio_transceiver(self, Vector3(1.88, 1.205, 34.45), Vector3.ZERO, mats, "radio_station")
	gramophone_lamp = PropFactory.build_gramophone(self, Vector3(1.85, 1.205, 31.45), mats, "gramophone")
	_add_label3d(Vector3(2.5, 2.08, 33.5), -90.0, "ШТУРМАНСКИЙ СТОЛ И РАДИО", 22)


# ==============================================================================
# ОТСЕК 6: ТЕНДЕР-СКЛАД И ШЛЮЗ ВЫХОДА
# ==============================================================================
func _build_zone6_tender_airlock() -> void:
	coal_tender_bin = PropFactory.build_coal_bunker_and_shovel(self, Vector3(-1.82, 0.0, 44.5), 4.2, mats, "main_coal_transfer", "Главный угольный ящик тендера", "[E/ЛКМ] Перегрузить +20 лопат в котельную", false)
	_add_label3d(Vector3(-2.5, 2.45, 44.5), 90.0, "ГЛАВНЫЙ УГОЛЬНЫЙ БУНКЕР", 22)

	PropFactory.build_water_tank(self, Vector3(-1.75, 0.0, 49.0), mats, "water_tank_valve")
	PropFactory.build_supply_shelves(self, Vector3(1.9, 0.0, 45.0), mats, "parts_shelf")
	_add_label3d(Vector3(2.5, 2.45, 45.0), -90.0, "СКЛАД ЗАПЧАСТЕЙ", 22)

	PropFactory.build_gear_rack(self, Vector3(2.61, 1.48, 50.0), Vector3.ZERO, mats, "gear_rack")
	PropFactory.build_airlock_door(self, Vector3(0.0, 1.22, 51.88), mats, "airlock_door")
	_add_label3d(Vector3(0.0, 2.7, 51.82), 180.0, "ШЛЮЗ ВЫХОДА НА ПУТИ", 26)


# ==============================================================================
# РАССТАНОВКА .GLB ТАБЛИЧЕК, ЗАКЛЁПОК, БОЛТОВ И БРОНЕЗАПЛАТОК ПО ВСЕМУ ПОЕЗДУ
# ==============================================================================
func _build_kitbash_plaques_and_rivets() -> void:
	# --- ОТСЕК 1: БРОНЕРУБКА УПРАВЛЕНИЯ ---
	# Главная заводская табличка «БП-04 «ЖЕЛЕЗНЫЙ»» в центре над двумя смотровыми щелями!
	PropFactory.place_kitbash(self, "Plaque_Serial_Loco.glb", Vector3(0.0, 2.26, -5.85), Vector3(90, 0, 0), 1.75)

	# Таблички прямо на основном пульте и крыльях управления
	PropFactory.place_kitbash(self, "Plaque_Control_Throttle.glb", Vector3(1.02, 0.98, -5.22), Vector3(25, 0, 0), 1.55)
	PropFactory.place_kitbash(self, "Plaque_Control_Brakes.glb", Vector3(-0.92, 0.98, -5.22), Vector3(25, 0, 0), 1.55)
	PropFactory.place_kitbash(self, "Plaque_Control_Shutters.glb", Vector3(2.67, 1.45, -3.72), Vector3(90, -90, 0), 1.75)

	# Таблички на левой стене рубки над поднятыми вентилями пара и воды
	PropFactory.place_kitbash(self, "Plaque_Steam_Pressure.glb", Vector3(-2.67, 2.18, -3.8), Vector3(90, 90, 0), 1.45)
	PropFactory.place_kitbash(self, "Plaque_Emergency_Release.glb", Vector3(-2.67, 1.28, -3.22), Vector3(90, 90, 0), 1.35)

	# Полосы заклёпок, уголки и тяжёлые болты на рамах смотровых щелей и пульте рубки
	for sx in [-1.1, 1.1]:
		PropFactory.place_kitbash(self, "Rivet_Strip_Long_8.glb", Vector3(sx, 2.03, -5.85), Vector3(90, 0, 0), 1.85)
		PropFactory.place_kitbash(self, "Rivet_Strip_Long_8.glb", Vector3(sx, 1.41, -5.85), Vector3(90, 0, 0), 1.85)
		PropFactory.place_kitbash(self, "Bolt_Hex_Heavy.glb", Vector3(sx - 0.80, 1.98, -5.84), Vector3(90, 0, 0), 1.3)
		PropFactory.place_kitbash(self, "Bolt_Hex_Heavy.glb", Vector3(sx + 0.80, 1.98, -5.84), Vector3(90, 0, 0), 1.3)
		PropFactory.place_kitbash(self, "Bolt_Hex_Heavy.glb", Vector3(sx - 0.80, 1.46, -5.84), Vector3(90, 0, 0), 1.3)
		PropFactory.place_kitbash(self, "Bolt_Hex_Heavy.glb", Vector3(sx + 0.80, 1.46, -5.84), Vector3(90, 0, 0), 1.3)

	PropFactory.place_kitbash(self, "Rivet_Strip_Long_8.glb", Vector3(-1.4, 0.90, -4.60), Vector3(90, 0, 0), 1.6)
	PropFactory.place_kitbash(self, "Rivet_Strip_Long_8.glb", Vector3(0.0, 0.90, -4.60), Vector3(90, 0, 0), 1.6)
	PropFactory.place_kitbash(self, "Rivet_Strip_Long_8.glb", Vector3(1.4, 0.90, -4.60), Vector3(90, 0, 0), 1.6)

	# --- ОТСЕК 2: КОТЕЛЬНАЯ И ТОПКА ---
	PropFactory.place_kitbash(self, "Plaque_Firebox_Caution.glb", Vector3(-0.81, 1.86, 6.0), Vector3(90, 90, 0), 1.75)
	PropFactory.place_kitbash(self, "Plaque_Steam_Pressure.glb", Vector3(-0.81, 2.38, 6.72), Vector3(90, 90, 0), 1.45)
	PropFactory.place_kitbash(self, "Plaque_Emergency_Release.glb", Vector3(-0.81, 1.72, 7.65), Vector3(90, 90, 0), 1.35)
	for bz in [4.1, 7.9]:
		PropFactory.place_rivet_vertical(self, "Rivet_Strip_Long_8.glb", Vector3(-0.81, 1.5, bz), 90.0, 2.2)

	# --- ОТСЕК 3: МАШИННО-РЕМОНТНЫЙ ОТСЕК ---
	PropFactory.place_kitbash(self, "Plaque_Danger_HighVoltage.glb", Vector3(2.67, 2.28, 12.1), Vector3(90, -90, 0), 1.65)
	PropFactory.place_kitbash(self, "Plaque_Blank_Stenciled.glb", Vector3(2.67, 1.72, 14.8), Vector3(90, -90, 0), 1.55)
	# Настоящие стальные бронезаплатки — плотно на левой стене у сварочного поста (X=-2.67, Z=16.9) и вдоль бортов!
	PropFactory.place_kitbash(self, "Armor_Patch_Plate.glb", Vector3(-2.66, 1.35, 16.9), Vector3(90, 90, 0), 1.85)
	PropFactory.place_kitbash(self, "Armor_Patch_Plate.glb", Vector3(-2.67, 1.75, 11.4), Vector3(90, 90, 0), 2.0)
	PropFactory.place_kitbash(self, "Armor_Patch_Plate.glb", Vector3(2.67, 1.45, 16.8), Vector3(90, -90, 0), 1.8)

	# --- ОТСЕК 4 И 2-Й ЯРУС: БОЕВОЙ ПОСТ И БРОНЕКУПОЛ ---
	PropFactory.place_kitbash(self, "Plaque_Turret_Sector.glb", Vector3(-2.67, 1.78, 23.6), Vector3(90, 90, 0), 1.65)
	PropFactory.place_kitbash(self, "Plaque_Turret_Sector.glb", Vector3(1.65, 1.88, 26.07), Vector3(90, 180, 0), 1.4)
	# Табличка на командирской тумбе 2-го яруса
	PropFactory.place_kitbash(self, "Plaque_Turret_Sector.glb", Vector3(-1.42, 4.32, 24.74), Vector3(90, 180, 0), 1.45)

	# --- ОТСЕК 5 И 6: ПЕРЕБОРКИ, СКЛАД И ШЛЮЗ ---
	PropFactory.place_kitbash(self, "Plaque_Serial_Loco.glb", Vector3(0.0, 2.95, 51.98), Vector3(90, 180, 0), 1.5)
	PropFactory.place_kitbash(self, "Armor_Patch_Plate.glb", Vector3(-2.67, 1.65, 36.2), Vector3(90, 90, 0), 1.9)
	PropFactory.place_kitbash(self, "Armor_Patch_Plate.glb", Vector3(2.67, 1.65, 42.2), Vector3(90, -90, 0), 1.9)

	# Строго вертикальные заклёпочные полосы, плотно прижатые к переборкам между отсеками!
	for bz in [2.0, 10.0, 18.0, 20.0, 29.0, 38.0, 40.0]:
		PropFactory.place_rivet_vertical(self, "Rivet_Strip_Long_8.glb", Vector3(-1.55, 1.4, bz - 0.13), 180.0, 2.1)
		PropFactory.place_rivet_vertical(self, "Rivet_Strip_Long_8.glb", Vector3(1.55, 1.4, bz - 0.13), 180.0, 2.1)
		PropFactory.place_rivet_vertical(self, "Rivet_Strip_Long_8.glb", Vector3(-1.55, 1.4, bz + 0.13), 0.0, 2.1)
		PropFactory.place_rivet_vertical(self, "Rivet_Strip_Long_8.glb", Vector3(1.55, 1.4, bz + 0.13), 0.0, 2.1)

	# Освобождаем временный кеш шаблонов, чтобы не было утечек памяти при выходе
	PropFactory.clear_kitbash_cache()


# ==============================================================================
# ВНЕШНИЙ МИР ЗА ЩЕЛЯМИ
# ==============================================================================
func _build_exterior_scroller() -> void:
	_add_box(self, Vector3(0, -1.25, -55.0), Vector3(110.0, 0.4, 160.0), mats._make_mat(Color(0.15, 0.15, 0.14), 0.0, 1.0), false)
	var mat_rail := mats._make_mat(Color(0.42, 0.44, 0.47), 0.85, 0.35)
	_add_box(self, Vector3(-1.35, -0.96, -55.0), Vector3(0.14, 0.16, 140.0), mat_rail, false)
	_add_box(self, Vector3(1.35, -0.96, -55.0), Vector3(0.14, 0.16, 140.0), mat_rail, false)

	_add_box(self, Vector3(0, 0.52, -9.8), Vector3(2.8, 1.25, 7.2), mats.mat_armor_riveted, false)
	PropFactory.add_cyl(self, Vector3(0, 1.65, -9.2), 0.28, 0.32, 0.95, mats.mat_armor_mid)
	PropFactory.add_cyl(self, Vector3(0, 1.65, -11.6), 0.28, 0.32, 0.95, mats.mat_armor_mid)

	var mat_pole := mats._make_mat(Color(0.18, 0.16, 0.14), 0.1, 0.95)
	var mat_sleeper := mats._make_mat(Color(0.2, 0.16, 0.12), 0.05, 0.95)
	for i in range(12):
		var z_pos := -12.0 - float(i) * 11.0
		var pole_l := _add_box(self, Vector3(-5.8, 2.4, z_pos), Vector3(0.28, 7.5, 0.28), mat_pole, false)
		var pole_r := _add_box(self, Vector3(5.8, 2.4, z_pos), Vector3(0.28, 7.5, 0.28), mat_pole, false)
		var sleeper := _add_box(self, Vector3(0.0, -1.03, z_pos), Vector3(3.4, 0.08, 0.45), mat_sleeper, false)
		passing_poles.append(pole_l)
		passing_poles.append(pole_r)
		passing_poles.append(sleeper)


func _update_coal_bin(bin_data: Dictionary, fill_ratio: float, show_shovel: bool, delta: float) -> void:
	if bin_data.is_empty():
		return
	var pile: Node3D = bin_data["pile"]
	var shovel: Node3D = bin_data["shovel"]
	if shovel:
		shovel.visible = show_shovel
	if pile:
		if fill_ratio <= 0.001:
			pile.visible = false
		else:
			pile.visible = true
			var target_y := lerpf(-0.40, 0.34, fill_ratio)
			var target_sy := lerpf(0.14, 1.0, fill_ratio)
			pile.position.y = lerpf(pile.position.y, target_y, 6.0 * delta)
			pile.scale.y = lerpf(pile.scale.y, target_sy, 6.0 * delta)


func _update_switch(sw: Dictionary, is_on: bool, on_mat: Material, delta: float) -> void:
	if sw.is_empty():
		return
	var lever: Node3D = sw["lever"]
	var lamp: MeshInstance3D = sw["lamp"]
	var target_x := -28.0 if is_on else 28.0
	lever.rotation_degrees.x = lerpf(lever.rotation_degrees.x, target_x, 12.0 * delta)
	lamp.material_override = on_mat if is_on else mats.mat_off_lamp


func _process(delta: float) -> void:
	if train_systems == null:
		return

	# Рычаги рубки
	if throttle_handle:
		throttle_handle.rotation_degrees.x = lerpf(throttle_handle.rotation_degrees.x, lerpf(28.0, -35.0, train_systems.throttle), 8.0 * delta)
	if reverser_handle:
		reverser_handle.rotation_degrees.x = lerpf(reverser_handle.rotation_degrees.x, float(-train_systems.reverser) * 25.0, 8.0 * delta)
	if brake_handle:
		brake_handle.rotation_degrees.y = lerpf(brake_handle.rotation_degrees.y, lerpf(-35.0, 45.0, train_systems.brake), 8.0 * delta)

	# Живые стрелки аналоговых манометров (точное соответствие шкалам 0..16 бар, 0..80 км/ч, 0..100%)!
	var psi_ang := lerpf(130.0, -130.0, clampf(train_systems.steam_pressure / 16.0, 0.0, 1.0))
	if needle_pressure:
		needle_pressure.rotation_degrees.z = lerpf(needle_pressure.rotation_degrees.z, psi_ang, 6.0 * delta)
	if needle_boiler_psi:
		needle_boiler_psi.rotation_degrees.z = lerpf(needle_boiler_psi.rotation_degrees.z, psi_ang, 6.0 * delta)
	if needle_speed:
		var spd_ang := lerpf(130.0, -130.0, clampf(absf(train_systems.speed_kmh) / 80.0, 0.0, 1.0))
		needle_speed.rotation_degrees.z = lerpf(needle_speed.rotation_degrees.z, spd_ang, 6.0 * delta)
	if needle_battery:
		var bat_ang := lerpf(130.0, -130.0, clampf(train_systems.battery_charge / 100.0, 0.0, 1.0))
		needle_battery.rotation_degrees.z = lerpf(needle_battery.rotation_degrees.z, bat_ang, 6.0 * delta)

	# Визуальный расход угля в обоих ящиках (насыпь реально опускается до пустого дна и снова наполняется при перегрузке!)
	_update_coal_bin(coal_chute_bin, clampf(float(train_systems.coal_chute) / 35.0, 0.0, 1.0), not train_systems.player_holding_coal, delta)
	_update_coal_bin(coal_tender_bin, clampf(float(train_systems.coal_tender_reserve) / 120.0, 0.0, 1.0), true, delta)

	# Бронешторки рубки
	var target_shutter_y := 1.72 if train_systems.shutters_closed else 2.26
	if shutter_left:
		shutter_left.position.y = lerpf(shutter_left.position.y, target_shutter_y, 5.0 * delta)
	if shutter_right:
		shutter_right.position.y = lerpf(shutter_right.position.y, target_shutter_y, 5.0 * delta)

	# Мерцание топки и столбы воды
	_flicker_time += delta * 9.0
	if firebox_light:
		var heat_ratio := clampf((train_systems.fire_temp - 80.0) / 720.0, 0.05, 1.3)
		firebox_light.light_energy = (3.0 + sin(_flicker_time) * 0.45 + cos(_flicker_time * 2.3) * 0.25) * heat_ratio

	var wl := clampf(train_systems.water_level / 100.0, 0.05, 1.0)
	if water_sight_bar_cab:
		water_sight_bar_cab.scale.y = wl
	if water_sight_bar_boiler:
		water_sight_bar_boiler.scale.y = wl

	# Синхронизированное вращение башни, купола и 3D-вентилей
	var target_yaw_rad := deg_to_rad(-train_systems.upper_turret_angle)
	if turret_ring:
		turret_ring.rotation.y = lerp_angle(turret_ring.rotation.y, target_yaw_rad, 6.5 * delta)
	if turret_status_label:
		var state_txt := "ЗАРЯЖЕНО" if train_systems.turret_loaded else "РАЗРЯЖЕНО"
		turret_status_label.text = "БАШНЯ + КУПОЛ: %d° | %s\nБК: %s (%d)\nНАГРЕВ: %d%%" % [
			int(train_systems.turret_angle), state_txt,
			TrainSystems.AMMO_NAMES[train_systems.ammo_type_index],
			train_systems.ammo_counts[train_systems.ammo_type_index],
			int(train_systems.turret_heat)
		]

	if lower_aim_wheel:
		lower_aim_wheel.rotation_degrees.y = -train_systems.upper_turret_angle * 6.0
	if upper_aim_wheel:
		upper_aim_wheel.rotation_degrees.y = -train_systems.upper_turret_angle * 6.0
	if upper_elev_wheel:
		upper_elev_wheel.rotation_degrees.y = train_systems.upper_turret_elev * 8.0

	if upper_turret_pivot:
		upper_turret_pivot.rotation.y = lerp_angle(upper_turret_pivot.rotation.y, target_yaw_rad, 6.5 * delta)
	if upper_dome_pitch:
		upper_dome_pitch.rotation_degrees.x = lerpf(upper_dome_pitch.rotation_degrees.x, train_systems.upper_turret_elev, 6.5 * delta)
	if upper_turret_barrels:
		upper_turret_barrels.position.z = train_systems.upper_recoil_offset
	if upper_turret_label:
		upper_turret_label.text = "БРОНЕКУПОЛ: %d° | НАКЛОН %+d°\nКАССЕТА: %d/6 (ЗАПАС: %d) | НАГРЕВ: %d%%" % [
			int(train_systems.upper_turret_angle), int(train_systems.upper_turret_elev),
			train_systems.upper_turret_ammo, train_systems.upper_turret_reserve,
			int(train_systems.upper_turret_heat)
		]
	var upper_shutter_y := 0.77 if train_systems.upper_shutters_closed else 1.24
	if upper_shutter_front:
		upper_shutter_front.position.y = lerpf(upper_shutter_front.position.y, upper_shutter_y, 5.0 * delta)
	if upper_muzzle_light:
		upper_muzzle_light.light_energy = 12.0 if train_systems.upper_muzzle_flash_timer > 0.0 else 0.0

	# Свет отсеков, плафоны, прожекторы и переключение всех тумблеров!
	var power_ok := train_systems.battery_charge > 1.0
	var lights_active := train_systems.cabin_lights_on and power_ok
	if headlight_spot:
		headlight_spot.visible = train_systems.headlight_on and power_ok
	if upper_searchlight_spot:
		upper_searchlight_spot.visible = train_systems.upper_searchlight_on and power_ok
	for l in cabin_lights:
		l.visible = lights_active
	for bulb in cabin_lamp_meshes:
		bulb.material_override = mats.mat_lamp_warm if lights_active else mats.mat_off_lamp

	_update_switch(sw_dynamo, train_systems.dynamo_on and not train_systems.fuse_blown, mats.mat_amber_glow, delta)
	_update_switch(sw_headlight, train_systems.headlight_on and power_ok, mats.mat_lamp_warm, delta)
	_update_switch(sw_shutters, train_systems.shutters_closed, mats.mat_red_glow, delta)
	_update_switch(sw_cabin_lights, lights_active, mats.mat_blue_glow, delta)
	_update_switch(sw_sanders, train_systems.sanders_on, mats.mat_amber_glow, delta)
	_update_switch(sw_upper_shutters, train_systems.upper_shutters_closed, mats.mat_red_glow, delta)
	_update_switch(sw_upper_searchlight, train_systems.upper_searchlight_on and power_ok, mats.mat_lamp_warm, delta)
	_update_switch(sw_upper_lights, lights_active, mats.mat_blue_glow, delta)

	# Телеметрия в рубке
	if console_screen:
		var rev_txt := "ВПЕРЁД" if train_systems.reverser == 1 else ("НАЗАД" if train_systems.reverser == -1 else "НЕЙТР.")
		console_screen.text = "СКР:%4.1f | %s\nПАР:%4.1f | ВОД:%2d%%\nТЯГ:%3d%% | ТРМ:%3d%%\nТОК:%3d%% | ТОП:%2d%%" % [
			train_systems.speed_kmh, rev_txt,
			train_systems.steam_pressure, int(train_systems.water_level),
			int(train_systems.throttle * 100.0), int(train_systems.brake * 100.0),
			int(train_systems.battery_charge), int(train_systems.coal_in_firebox)
		]

	# Сигнальные лампы
	if pressure_lamp:
		if train_systems.steam_pressure > 13.5 or train_systems.steam_pressure < 2.0:
			pressure_lamp.material_override = mats.mat_red_glow
		elif train_systems.steam_pressure > 11.5:
			pressure_lamp.material_override = mats.mat_amber_glow
		else:
			pressure_lamp.material_override = mats.mat_green_glow
	if water_lamp:
		water_lamp.material_override = mats.mat_red_glow if train_systems.water_level < 22.0 else mats.mat_green_glow
	if power_lamp:
		power_lamp.material_override = mats.mat_red_glow if (train_systems.fuse_blown or train_systems.battery_charge < 15.0) else mats.mat_green_glow
	if fuse_lamp:
		fuse_lamp.material_override = mats.mat_red_glow if train_systems.fuse_blown else mats.mat_green_glow
	if leak_lamp:
		leak_lamp.material_override = mats.mat_red_glow if train_systems.pipe_leak else mats.mat_green_glow
	if armor_lamp:
		armor_lamp.material_override = mats.mat_red_glow if train_systems.hull_breach else mats.mat_green_glow
	if gramophone_lamp:
		gramophone_lamp.material_override = mats.mat_amber_glow if train_systems.gramophone_on else mats.mat_off_lamp

	# Движение столбов и шпал за окнами
	var speed_mps := train_systems.speed_kmh / 3.6
	for pole in passing_poles:
		pole.position.z += speed_mps * delta
		if pole.position.z > 8.0:
			pole.position.z -= 132.0
		elif pole.position.z < -124.0:
			pole.position.z += 132.0
