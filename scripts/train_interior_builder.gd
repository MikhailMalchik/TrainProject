extends Node3D

@export var train_systems_path: NodePath

var train_systems: TrainSystems

# Анимируемые и динамические узлы
var throttle_handle: Node3D
var reverser_handle: Node3D
var brake_handle: Node3D
var shutter_left: Node3D
var shutter_right: Node3D
var firebox_light: OmniLight3D
var headlight_spot: SpotLight3D
var water_sight_bar: MeshInstance3D
var turret_ring: Node3D
var turret_status_label: Label3D
var upper_turret_pivot: Node3D
var upper_turret_barrels: Node3D
var upper_turret_label: Label3D
var upper_shutter_front: Node3D
var upper_shutter_left: Node3D
var upper_shutter_right: Node3D
var upper_searchlight_spot: SpotLight3D
var upper_searchlight_switch_mesh: MeshInstance3D
var upper_muzzle_light: OmniLight3D
var console_screen: Label3D
var cabin_lights: Array[OmniLight3D] = []
var cabin_lamp_meshes: Array[MeshInstance3D] = []
var cabin_lights_switch_mesh: MeshInstance3D
var headlight_switch_mesh: MeshInstance3D
var dynamo_switch_mesh: MeshInstance3D

# Индикаторные лампы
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

# Материалы
var mat_steel_dark: StandardMaterial3D
var mat_steel_mid: StandardMaterial3D
var mat_steel_rib: StandardMaterial3D
var mat_floor: StandardMaterial3D
var mat_copper: StandardMaterial3D
var mat_brass: StandardMaterial3D
var mat_red_valve: StandardMaterial3D
var mat_coal: StandardMaterial3D
var mat_wood: StandardMaterial3D
var mat_crate: StandardMaterial3D
var mat_water_tank: StandardMaterial3D
var mat_fire: StandardMaterial3D
var mat_lamp_warm: StandardMaterial3D
var mat_green_glow: StandardMaterial3D
var mat_amber_glow: StandardMaterial3D
var mat_red_glow: StandardMaterial3D
var mat_blue_glow: StandardMaterial3D
var mat_off_lamp: StandardMaterial3D


func _ready() -> void:
	if train_systems_path != NodePath():
		train_systems = get_node(train_systems_path) as TrainSystems
	_init_materials()
	_build_monstrous_hull()
	_build_zone1_control_cab()
	_build_zone2_boiler_firebox()
	_build_zone3_engine_workshop()
	_build_zone4_turret_post()
	_build_zone5_living_quarters()
	_build_zone6_tender_airlock()
	_build_exterior_scroller()


func _init_materials() -> void:
	mat_steel_dark = _make_mat(Color(0.13, 0.14, 0.15), 0.78, 0.65)
	mat_steel_mid = _make_mat(Color(0.22, 0.24, 0.26), 0.72, 0.55)
	mat_steel_rib = _make_mat(Color(0.18, 0.19, 0.21), 0.8, 0.5)
	mat_floor = _make_mat(Color(0.11, 0.11, 0.12), 0.68, 0.78)
	mat_copper = _make_mat(Color(0.56, 0.32, 0.19), 0.86, 0.35)
	mat_brass = _make_mat(Color(0.7, 0.55, 0.24), 0.85, 0.3)
	mat_red_valve = _make_mat(Color(0.6, 0.12, 0.1), 0.35, 0.5)
	mat_coal = _make_mat(Color(0.05, 0.05, 0.06), 0.18, 0.85)
	mat_wood = _make_mat(Color(0.32, 0.21, 0.13), 0.05, 0.85)
	mat_crate = _make_mat(Color(0.27, 0.24, 0.17), 0.08, 0.88)
	mat_water_tank = _make_mat(Color(0.16, 0.22, 0.26), 0.65, 0.52)

	mat_fire = _make_mat(Color(1.0, 0.42, 0.08), 0.0, 0.9)
	mat_fire.emission_enabled = true
	mat_fire.emission = Color(1.0, 0.38, 0.05)
	mat_fire.emission_energy_multiplier = 4.8

	mat_lamp_warm = _make_mat(Color(1.0, 0.85, 0.55), 0.0, 0.3)
	mat_lamp_warm.emission_enabled = true
	mat_lamp_warm.emission = Color(1.0, 0.78, 0.42)
	mat_lamp_warm.emission_energy_multiplier = 3.2

	mat_green_glow = _make_emissive(Color(0.15, 0.95, 0.3))
	mat_amber_glow = _make_emissive(Color(1.0, 0.68, 0.1))
	mat_red_glow = _make_emissive(Color(1.0, 0.14, 0.1))
	mat_blue_glow = _make_emissive(Color(0.2, 0.65, 1.0))
	mat_off_lamp = _make_mat(Color(0.15, 0.15, 0.15), 0.2, 0.4)


func _make_mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _make_emissive(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.8
	return m


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

	if with_collision:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		mi.add_child(body)
	return mi


func _add_interactable(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, action_id: String, display_name: String, hint: String, alt_hint: String = "") -> Interactable:
	var inter := Interactable.new()
	inter.action_id = action_id
	inter.display_name = display_name
	inter.hint_text = hint
	inter.alt_hint_text = alt_hint
	inter.position = pos

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	inter.add_child(col)

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	inter.add_child(mi)

	parent.add_child(inter)
	return inter


func _add_ceiling_lamp(pos: Vector3, energy: float = 2.1) -> void:
	var bulb := _add_box(self, pos + Vector3(0, 0.1, 0), Vector3(0.32, 0.16, 0.32), mat_lamp_warm, false)
	cabin_lamp_meshes.append(bulb)
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(1.0, 0.78, 0.48)
	light.light_energy = energy
	light.omni_range = 9.0
	light.omni_attenuation = 1.35
	light.shadow_enabled = false
	add_child(light)
	cabin_lights.append(light)


func _add_label3d(pos: Vector3, rot_y_deg: float, text: String, size: int = 26, col: Color = Color(0.9, 0.84, 0.7)) -> Label3D:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	lbl.text = text
	lbl.font_size = size
	lbl.pixel_size = 0.0045
	lbl.modulate = col
	add_child(lbl)
	return lbl


# --- Вспомогательный строитель вагона и межвагонных переходов ---
func _build_car_shell(z_start: float, z_end: float, width: float, height: float, has_stair_hatch: bool = false) -> void:
	var length := z_end - z_start
	var cz := (z_start + z_end) * 0.5

	# Пол
	_add_box(self, Vector3(0, -0.1, cz), Vector3(width, 0.2, length), mat_floor, true)

	# Потолок (если есть люк под трап на 2-й ярус — оставляем вырез X = +1.15..+2.7, Z = 22.0..27.2)
	if not has_stair_hatch:
		_add_box(self, Vector3(0, height + 0.1, cz), Vector3(width, 0.2, length), mat_steel_dark, true)
	else:
		# Передняя плита потолка (Z = 20.0..22.0)
		_add_box(self, Vector3(0.0, height + 0.1, 21.0), Vector3(width, 0.2, 2.0), mat_steel_dark, true)
		# Задняя плита потолка (Z = 27.2..38.0)
		_add_box(self, Vector3(0.0, height + 0.1, 32.6), Vector3(width, 0.2, 10.8), mat_steel_dark, true)
		# Левая плита рядом с люком трапа (X = -2.7..+1.15, Z = 22.0..27.2)
		_add_box(self, Vector3(-0.775, height + 0.1, 24.6), Vector3(3.85, 0.2, 5.2), mat_steel_dark, true)

	# Глухие боковые бронестены
	_add_box(self, Vector3(-width * 0.5 - 0.12, height * 0.5, cz), Vector3(0.24, height, length), mat_steel_dark, true)
	_add_box(self, Vector3(width * 0.5 + 0.12, height * 0.5, cz), Vector3(0.24, height, length), mat_steel_dark, true)

	# Массивные стальные шпангоуты (рёбра жёсткости) каждые 4 м
	var rz := z_start + 2.0
	while rz < z_end - 0.5:
		var in_hatch := has_stair_hatch and rz >= 21.5 and rz <= 27.6
		if not in_hatch:
			_add_box(self, Vector3(0, height - 0.1, rz), Vector3(width, 0.18, 0.18), mat_steel_rib, false)
			_add_box(self, Vector3(width * 0.5 - 0.08, height * 0.5, rz), Vector3(0.16, height, 0.18), mat_steel_rib, false)
		else:
			_add_box(self, Vector3(-0.775, height - 0.1, rz), Vector3(3.85, 0.18, 0.18), mat_steel_rib, false)
		_add_box(self, Vector3(-width * 0.5 + 0.08, height * 0.5, rz), Vector3(0.16, height, 0.18), mat_steel_rib, false)
		rz += 4.0

	# Медные паровые магистрали под потолком
	_add_box(self, Vector3(-width * 0.5 + 0.35, height - 0.35, cz), Vector3(0.12, 0.12, length - 0.2), mat_copper, false)
	if not has_stair_hatch:
		_add_box(self, Vector3(width * 0.5 - 0.35, height - 0.35, cz), Vector3(0.12, 0.12, length - 0.2), mat_copper, false)
	else:
		_add_box(self, Vector3(width * 0.5 - 0.35, height - 0.35, 32.7), Vector3(0.12, 0.12, 10.4), mat_copper, false)


func _build_bulkhead(z_pos: float, width: float, height: float, door_width: float = 1.5, label_front: String = "", label_back: String = "") -> void:
	var side_w := (width - door_width) * 0.5
	var side_x := (door_width + side_w) * 0.5
	_add_box(self, Vector3(-side_x, height * 0.5, z_pos), Vector3(side_w, height, 0.24), mat_steel_mid, true)
	_add_box(self, Vector3(side_x, height * 0.5, z_pos), Vector3(side_w, height, 0.24), mat_steel_mid, true)
	var top_h := height - 2.35
	_add_box(self, Vector3(0.0, 2.35 + top_h * 0.5, z_pos), Vector3(door_width, top_h, 0.24), mat_steel_mid, true)
	if label_front != "":
		_add_label3d(Vector3(0.0, 2.65, z_pos - 0.16), 180.0, label_front, 26)
	if label_back != "":
		_add_label3d(Vector3(0.0, 2.65, z_pos + 0.16), 0.0, label_back, 26)


func _build_vestibule(z_start: float, z_end: float, title: String) -> void:
	var length := z_end - z_start
	var cz := (z_start + z_end) * 0.5
	var vw := 2.0
	var vh := 2.45
	_add_box(self, Vector3(0, -0.1, cz), Vector3(vw, 0.2, length), mat_floor, true)
	_add_box(self, Vector3(0, vh + 0.1, cz), Vector3(vw, 0.2, length), mat_steel_rib, true)
	_add_box(self, Vector3(-vw * 0.5 - 0.1, vh * 0.5, cz), Vector3(0.2, vh, length), mat_steel_rib, true)
	_add_box(self, Vector3(vw * 0.5 + 0.1, vh * 0.5, cz), Vector3(0.2, vh, length), mat_steel_rib, true)
	_add_ceiling_lamp(Vector3(0, vh - 0.12, cz), 1.6)
	_add_label3d(Vector3(-vw * 0.5 + 0.06, 1.75, cz), 90.0, title, 20)


# --- Построение 3-вагонного монструозного бронесостава (58 метров в длину, 5.4 м в ширину, 3.4 м в высоту!) ---
func _build_monstrous_hull() -> void:
	var w := 5.4
	var h := 3.4

	# ВАГОН 1: Бронелокомотив (Z = -6..18)
	_build_car_shell(-6.0, 18.0, w, h)
	# ВАГОН 2: Боевой и жилой броневагон (Z = 20..38) с люком на 2-й ярус
	_build_car_shell(20.0, 38.0, w, h, true)
	# ВАГОН 3: Тендер-склад и шлюз (Z = 40..52)
	_build_car_shell(40.0, 52.0, w, h)

	# Бронированные межвагонные переходы
	_build_bulkhead(18.0, w, h, 1.6, "ПЕРЕХОД В ВАГОН 2 (БОЕВОЙ / ЖИЛОЙ)", "")
	_build_vestibule(18.0, 20.0, "МЕЖВАГОННЫЙ ПЕРЕХОД 1-2")
	_build_bulkhead(20.0, w, h, 1.6, "", "ОТСЕК 4: БОЕВОЙ ПОСТ")

	_build_bulkhead(38.0, w, h, 1.6, "ПЕРЕХОД В ВАГОН 3 (СКЛАД / ШЛЮЗ)", "")
	_build_vestibule(38.0, 40.0, "МЕЖВАГОННЫЙ ПЕРЕХОД 2-3")
	_build_bulkhead(40.0, w, h, 1.6, "", "ОТСЕК 6: ТЕНДЕР-СКЛАД")

	# Внутренние переборки между отсеками внутри вагонов
	_build_bulkhead(2.0, w, h, 1.8, "ОТСЕК 2: КОТЕЛЬНАЯ И ТОПКА", "ОТСЕК 1: БРОНЕРУБКА")
	_build_bulkhead(10.0, w, h, 1.8, "ОТСЕК 3: МАШИННЫЙ И РЕМОНТ", "ОТСЕК 2: КОТЕЛЬНАЯ")
	_build_bulkhead(29.0, w, h, 1.8, "ОТСЕК 5: ЖИЛОЙ ОТСЕК", "ОТСЕК 4: БОЕВОЙ ПОСТ")

	# Передняя бронестенка (Z = -6.0) с двумя узкими смотровыми бронещелями
	_add_box(self, Vector3(0, 0.85, -6.0), Vector3(w, 1.7, 0.28), mat_steel_dark, true)
	_add_box(self, Vector3(0, 2.75, -6.0), Vector3(w, 1.3, 0.28), mat_steel_dark, true)
	# Стойки между щелями (щели X = -1.7..-0.35 и +0.35..+1.7, Y = 1.7..2.1)
	_add_box(self, Vector3(0.0, 1.9, -6.0), Vector3(0.7, 0.4, 0.28), mat_steel_dark, true)
	_add_box(self, Vector3(-2.2, 1.9, -6.0), Vector3(1.0, 0.4, 0.28), mat_steel_dark, true)
	_add_box(self, Vector3(2.2, 1.9, -6.0), Vector3(1.0, 0.4, 0.28), mat_steel_dark, true)

	# Бронешторки
	shutter_left = _add_box(self, Vector3(-1.02, 2.32, -5.82), Vector3(1.42, 0.42, 0.06), mat_steel_mid, false)
	shutter_right = _add_box(self, Vector3(1.02, 2.32, -5.82), Vector3(1.42, 0.42, 0.06), mat_steel_mid, false)

	# Задняя бронестенка поезда (Z = 52.0)
	_add_box(self, Vector3(0, h * 0.5, 52.12), Vector3(w, h, 0.24), mat_steel_dark, true)

	# Потолочные фонари по всему составу
	_add_ceiling_lamp(Vector3(-1.2, h - 0.16, -3.2), 2.5)
	_add_ceiling_lamp(Vector3(1.2, h - 0.16, -3.2), 2.5)
	_add_ceiling_lamp(Vector3(0.0, h - 0.16, 0.2), 2.2)
	_add_ceiling_lamp(Vector3(0.0, h - 0.16, 6.0), 2.3)
	_add_ceiling_lamp(Vector3(0.0, h - 0.16, 14.0), 2.5)
	_add_ceiling_lamp(Vector3(0.0, h - 0.16, 24.5), 2.5)
	_add_ceiling_lamp(Vector3(0.0, h - 0.16, 33.5), 2.5)
	_add_ceiling_lamp(Vector3(0.0, h - 0.16, 44.5), 2.4)
	_add_ceiling_lamp(Vector3(0.0, h - 0.16, 49.5), 2.2)


# ==============================================================================
# ОТСЕК 1: БРОНЕРУБКА УПРАВЛЕНИЯ (Z = -6..+2)
# ==============================================================================
func _build_zone1_control_cab() -> void:
	_add_label3d(Vector3(0.0, 2.45, -5.82), 0.0, "ОТСЕК 1 — БРОНЕРУБКА УПРАВЛЕНИЯ", 28)

	# Огромный П-образный пульт управления
	_add_box(self, Vector3(0.0, 0.5, -5.2), Vector3(4.6, 1.0, 1.15), mat_steel_mid, true)
	_add_box(self, Vector3(0.0, 1.18, -5.48), Vector3(4.4, 0.45, 0.5), mat_steel_dark, false)
	# Боковые крылья пульта
	_add_box(self, Vector3(-2.15, 0.5, -3.7), Vector3(0.9, 1.0, 2.1), mat_steel_mid, true)
	_add_box(self, Vector3(2.15, 0.5, -3.7), Vector3(0.9, 1.0, 2.1), mat_steel_mid, true)

	# Диегетический ЭЛТ-экран телеметрии в центре пульта
	console_screen = _add_label3d(Vector3(0.0, 1.24, -5.2), 0.0, "ИНИЦИАЛИЗАЦИЯ...", 22, Color(0.35, 1.0, 0.5))

	# Индикаторные лампы
	pressure_lamp = _add_box(self, Vector3(-1.35, 1.32, -5.2), Vector3(0.11, 0.11, 0.06), mat_green_glow, false)
	water_lamp = _add_box(self, Vector3(-1.1, 1.32, -5.2), Vector3(0.11, 0.11, 0.06), mat_green_glow, false)
	power_lamp = _add_box(self, Vector3(1.15, 1.32, -5.2), Vector3(0.11, 0.11, 0.06), mat_green_glow, false)

	# Тяжёлый рычаг тяги (встроен в правую секцию пульта)
	var throttle_inter := _add_interactable(
		self, Vector3(1.15, 1.12, -4.82), Vector3(0.28, 0.4, 0.42), mat_steel_dark,
		"throttle", "Регулятор тяги пара", "[E/ЛКМ] +20%", "[Q/ПКМ] -20%"
	)
	throttle_handle = _add_box(throttle_inter, Vector3(0, 0.25, 0), Vector3(0.07, 0.38, 0.07), mat_brass, false)

	# Реверс
	var rev_inter := _add_interactable(
		self, Vector3(0.68, 1.1, -4.82), Vector3(0.2, 0.32, 0.32), mat_steel_dark,
		"reverser", "Рычаг реверса", "[E/ЛКМ] Вперёд", "[Q/ПКМ] Назад"
	)
	reverser_handle = _add_box(rev_inter, Vector3(0, 0.2, 0), Vector3(0.05, 0.28, 0.05), mat_red_valve, false)

	# Воздушный тормоз
	var brake_inter := _add_interactable(
		self, Vector3(-0.68, 1.1, -4.82), Vector3(0.24, 0.3, 0.3), mat_brass,
		"brake", "Кран воздушного тормоза", "[E/ЛКМ] +20%", "[Q/ПКМ] -20%"
	)
	brake_handle = _add_box(brake_inter, Vector3(0.14, 0.15, 0), Vector3(0.28, 0.05, 0.05), mat_brass, false)

	# Песочница (подача песка под колёса)
	_add_interactable(
		self, Vector3(-1.25, 1.08, -4.82), Vector3(0.22, 0.22, 0.22), mat_amber_glow,
		"sanders", "Песочница под колёса", "[E/ЛКМ] Вкл / Выкл (+сцепление)"
	)

	# Машинный телеграф и блок тумблеров (правое крыло пульта)
	var sw_dyn := _add_interactable(self, Vector3(1.92, 1.08, -4.4), Vector3(0.18, 0.16, 0.18), mat_amber_glow, "dynamo", "Тумблер динамо-машины", "[E/ЛКМ] Вкл / Выкл")
	dynamo_switch_mesh = sw_dyn.get_child(1) as MeshInstance3D
	var sw_hl := _add_interactable(self, Vector3(1.92, 1.08, -4.1), Vector3(0.18, 0.16, 0.18), mat_lamp_warm, "headlight", "Главный прожектор", "[E/ЛКМ] Вкл / Выкл")
	headlight_switch_mesh = sw_hl.get_child(1) as MeshInstance3D
	_add_interactable(self, Vector3(1.92, 1.08, -3.8), Vector3(0.18, 0.16, 0.18), mat_red_valve, "shutters", "Привод бронешторок", "[E/ЛКМ] Закрыть / Открыть")
	var sw_cl := _add_interactable(self, Vector3(1.92, 1.08, -3.5), Vector3(0.18, 0.16, 0.18), mat_blue_glow, "cabin_lights", "Освещение отсеков", "[E/ЛКМ] Вкл / Выкл")
	cabin_lights_switch_mesh = sw_cl.get_child(1) as MeshInstance3D
	_add_interactable(self, Vector3(1.92, 1.08, -3.2), Vector3(0.18, 0.22, 0.18), mat_brass, "horn", "Паровой гудок", "[E/ЛКМ] Подать гудок")

	# Столик с приказами и интерком (правая стена)
	_add_interactable(self, Vector3(2.1, 1.06, -2.85), Vector3(0.55, 0.08, 0.55), mat_wood, "route_orders", "Маршрутные листы и приказы", "[E/ЛКМ] Прочитать")
	_add_interactable(self, Vector3(2.55, 1.55, -2.1), Vector3(0.18, 0.42, 0.24), mat_steel_dark, "intercom", "Броневой интерком", "[E/ЛКМ] Проверить связь с отсеками")

	# Вентили подачи воды и сброса пара (левая стена рубки)
	_add_interactable(self, Vector3(-2.52, 1.55, -3.8), Vector3(0.16, 0.4, 0.4), mat_red_valve, "water_valve", "Вентиль подачи воды в котёл", "[E/ЛКМ] Открыть / Закрыть")
	_add_interactable(self, Vector3(-2.52, 1.05, -3.8), Vector3(0.16, 0.4, 0.4), mat_red_valve, "steam_vent", "Клапан стравливания пара", "[E/ЛКМ] Открыть / Закрыть")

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
# ОТСЕК 2: ГИГАНТСКАЯ КОТЕЛЬНАЯ И ТОПКА (Z = +2..+10)
# ==============================================================================
func _build_zone2_boiler_firebox() -> void:
	# Массивный корпус парового котла слева
	_add_box(self, Vector3(-1.75, 1.45, 6.0), Vector3(1.85, 2.7, 5.2), mat_steel_dark, true)

	# Двухстворчатая пылающая топка
	_add_interactable(
		self, Vector3(-0.78, 1.05, 6.0), Vector3(0.2, 0.95, 1.35), mat_fire,
		"firebox", "Чугунная топка котла", "[E/ЛКМ] Закинуть лопату угля"
	)
	firebox_light = OmniLight3D.new()
	firebox_light.position = Vector3(-0.35, 1.05, 6.0)
	firebox_light.light_color = Color(1.0, 0.42, 0.08)
	firebox_light.light_energy = 3.2
	firebox_light.omni_range = 7.5
	firebox_light.shadow_enabled = true
	add_child(firebox_light)

	# Смотровое стекло уровня воды (живой столб!)
	_add_box(self, Vector3(-0.78, 1.95, 4.4), Vector3(0.14, 0.9, 0.22), mat_brass, false)
	water_sight_bar = _add_box(self, Vector3(-0.72, 1.95, 4.4), Vector3(0.08, 0.78, 0.1), mat_amber_glow, false)
	_add_label3d(Vector3(-0.72, 2.52, 4.4), 90.0, "УРОВЕНЬ ВОДЫ", 18)

	# Клапан продувки котла
	_add_interactable(
		self, Vector3(-0.78, 1.2, 7.6), Vector3(0.22, 0.42, 0.42), mat_red_valve,
		"blowdown_valve", "Клапан продувки котла", "[E/ЛКМ] Сбросить избыточное давление"
	)

	# Угольный лоток котельной справа
	_add_box(self, Vector3(1.85, 0.55, 6.0), Vector3(1.5, 1.1, 3.2), mat_steel_mid, true)
	_add_interactable(
		self, Vector3(1.75, 1.15, 6.0), Vector3(1.3, 0.35, 2.8), mat_coal,
		"coal_bunker", "Угольный лоток и лопата", "[E/ЛКМ] Набрать уголь на лопату"
	)
	_add_label3d(Vector3(2.45, 2.15, 6.0), -90.0, "ЛОТОК ПОДАЧИ УГЛЯ", 22)

	# Кочерга для прочистки шлака
	_add_interactable(
		self, Vector3(2.45, 1.25, 3.8), Vector3(0.22, 1.5, 0.22), mat_steel_rib,
		"slag_poker", "Кочерга кочегара", "[E/ЛКМ] Прочистить колосники от шлака"
	)


# ==============================================================================
# ОТСЕК 3: МАШИННО-РЕМОНТНЫЙ ОТСЕК (Z = +10..+18)
# ==============================================================================
func _build_zone3_engine_workshop() -> void:
	# Огромный паровой двигатель и динамо-машина слева
	_add_box(self, Vector3(-1.75, 0.95, 14.0), Vector3(1.75, 1.9, 4.8), mat_steel_mid, true)
	_add_box(self, Vector3(-1.65, 2.1, 14.0), Vector3(0.45, 0.45, 5.0), mat_copper, false)

	# Точка смазки двигателя
	_add_interactable(
		self, Vector3(-0.82, 1.15, 12.6), Vector3(0.26, 0.38, 0.38), mat_brass,
		"lubricate_engine", "Маслёнка парового двигателя и динамо", "[E/ЛКМ] Смазать узлы (100%)"
	)

	# Узел ремонта паровой магистрали
	_add_interactable(
		self, Vector3(-0.82, 1.35, 14.5), Vector3(0.24, 0.48, 0.48), mat_red_valve,
		"pipe_repair", "Узел паровой магистрали", "[E/ЛКМ] Затянуть прорыв пара (1 запчасть)"
	)
	leak_lamp = _add_box(self, Vector3(-0.82, 1.82, 14.5), Vector3(0.14, 0.14, 0.14), mat_green_glow, false)

	# Точка сварки пробоины брони
	_add_interactable(
		self, Vector3(-0.82, 1.25, 16.4), Vector3(0.24, 0.65, 0.65), mat_steel_rib,
		"armor_weld", "Сварочный пост брони", "[E/ЛКМ] Заварить пробоину (1 запчасть)"
	)
	armor_lamp = _add_box(self, Vector3(-0.82, 1.82, 16.4), Vector3(0.14, 0.14, 0.14), mat_green_glow, false)

	# Ремонтный верстак с тисками справа
	_add_box(self, Vector3(1.95, 0.5, 14.8), Vector3(1.3, 1.0, 3.2), mat_wood, true)
	_add_interactable(
		self, Vector3(1.78, 1.14, 14.8), Vector3(0.75, 0.28, 1.1), mat_steel_dark,
		"workbench", "Ремонтный верстак и тиски", "[E/ЛКМ] Скрафтить запчасть (2 лома -> 1 запч.)"
	)
	_add_label3d(Vector3(2.52, 2.05, 14.8), -90.0, "РЕМОНТНЫЙ ВЕРСТАК", 22)

	# Щиток предохранителей справа
	_add_interactable(
		self, Vector3(2.52, 1.55, 12.2), Vector3(0.22, 0.72, 0.68), mat_steel_dark,
		"fuse_box", "Щиток предохранителей динамо", "[E/ЛКМ] Заменить предохранитель (1 запчасть)"
	)
	fuse_lamp = _add_box(self, Vector3(2.45, 2.05, 12.2), Vector3(0.14, 0.14, 0.14), mat_green_glow, false)


# ==============================================================================
# ОТСЕК 4: БОЕВОЙ ПОСТ — НИЖНЯЯ БАШНЯ + ТРАП НА 2-Й ЯРУС (Z = +20..+29)
# ==============================================================================
func _build_zone4_turret_post() -> void:
	# Центральный кольцевой погон нижней башни под потолком и пост наводчика
	turret_ring = Node3D.new()
	turret_ring.position = Vector3(-0.4, 2.6, 23.8)
	add_child(turret_ring)
	_add_box(turret_ring, Vector3(0, 0.35, 0), Vector3(2.0, 0.45, 2.0), mat_steel_mid, false)
	_add_box(turret_ring, Vector3(0, -0.35, -0.35), Vector3(0.24, 0.95, 0.24), mat_brass, false) # Перископ

	# Пульт наведения и спуска нижнего орудия (слева)
	_add_box(self, Vector3(-1.8, 0.55, 23.6), Vector3(1.2, 1.1, 2.2), mat_steel_dark, true)
	_add_interactable(
		self, Vector3(-1.45, 1.22, 23.0), Vector3(0.35, 0.35, 0.35), mat_brass,
		"turret_aim", "Маховики нижней башни", "[E/ЛКМ] Вправо +15°", "[Q/ПКМ] Влево -15°"
	)
	_add_interactable(
		self, Vector3(-1.45, 1.22, 24.0), Vector3(0.32, 0.28, 0.32), mat_red_valve,
		"turret_fire", "Гашетка нижнего калибра", "[E/ЛКМ] ДАТЬ ЗАЛП!"
	)
	turret_status_label = _add_label3d(Vector3(-1.75, 1.95, 23.6), 90.0, "БАШНЯ ГОТОВА", 22, Color(1.0, 0.78, 0.35))

	# Стеллаж боекомплекта (слева ближе к переборке Отсека 5, чтобы справа был свободный трап)
	_add_box(self, Vector3(-1.9, 1.0, 26.8), Vector3(1.2, 2.0, 2.4), mat_steel_mid, true)
	_add_interactable(
		self, Vector3(-1.32, 1.15, 26.8), Vector3(0.45, 0.7, 1.5), mat_brass,
		"ammo_rack", "Стеллаж боекомплекта (1-й ярус)", "[E/ЛКМ] Зарядить снаряд", "[Q/ПКМ] Сменить тип БК"
	)
	_add_label3d(Vector3(-2.45, 2.25, 26.8), 90.0, "БОЕКОМПЛЕКТ", 22)

	# Клапан охлаждения стволов (передняя левая часть отсека)
	_add_interactable(
		self, Vector3(-2.45, 1.35, 21.4), Vector3(0.18, 0.42, 0.42), mat_blue_glow,
		"barrel_coolant", "Водяное охлаждение стволов", "[E/ЛКМ] Охладить орудие"
	)

	# Построить трап и 2-й ярус (верхнюю орудийную башню)
	_build_upper_turret_deck()


# ==============================================================================
# 2-Й ЯРУС: ТРАП И ВЕРХНЯЯ БРОНИРОВАННАЯ ОРУДИЙНАЯ БАШНЯ (Y = 3.6..6.6, Z = 20..28.8)
# ==============================================================================
func _build_upper_turret_deck() -> void:
	var deck_y := 3.6
	var upper_h := 3.0
	var roof_y := deck_y + upper_h

	# --- 1. СТАЛЬНОЙ ТРАП С 1-ГО НА 2-Й ЯРУС (справа: X = 1.92, Z = 27.8 -> 22.2) ---
	var run_z := 5.6
	var rise_y := deck_y
	var slope_angle := atan2(rise_y, run_z)
	var slope_len := sqrt(run_z * run_z + rise_y * rise_y)
	var ramp_thick := 0.16

	# Гладкий наклонный пандус-коллайдер (для плавного подъёма и спуска без зацепов)
	var ramp := _add_box(
		self,
		Vector3(1.92, rise_y * 0.5 - (ramp_thick * 0.5) * cos(slope_angle), 25.0 - (ramp_thick * 0.5) * sin(slope_angle)),
		Vector3(1.42, ramp_thick, slope_len),
		mat_floor,
		true
	)
	ramp.rotation.x = slope_angle

	# Декоративные рифлёные ступени трапа (без коллизии)
	for i in range(14):
		var t := (float(i) + 0.5) / 14.0
		var sz := lerpf(27.7, 22.3, t)
		var sy := lerpf(0.12, deck_y - 0.12, t)
		_add_box(self, Vector3(1.92, sy, sz), Vector3(1.36, 0.08, 0.34), mat_steel_rib, false)

	# Наклонное ограждение/поручень вдоль левого края трапа
	var rail := _add_box(
		self,
		Vector3(1.22, rise_y * 0.5 + 0.85, 25.0),
		Vector3(0.08, 0.1, slope_len),
		mat_brass,
		true
	)
	rail.rotation.x = slope_angle
	_add_label3d(Vector3(1.92, 2.35, 28.4), 180.0, "ТРАП НА 2-Й ЯРУС\n(ВЕРХНЯЯ ПУШКА)", 24, Color(1.0, 0.82, 0.4))

	# --- 2. КОРПУС ВЕРХНЕЙ БРОНИРОВАННОЙ БАШНИ (Z = 20.0..28.8, X = -2.7..+2.7) ---
	var uz_start := 20.0
	var uz_end := 28.8
	var ucz := (uz_start + uz_end) * 0.5
	var ulen := uz_end - uz_start
	var w := 5.4

	# Крыша 2-го яруса
	_add_box(self, Vector3(0.0, roof_y + 0.1, ucz), Vector3(w, 0.2, ulen), mat_steel_dark, true)
	# Задняя глухая бронестена 2-го яруса (Z = 28.8)
	_add_box(self, Vector3(0.0, deck_y + upper_h * 0.5, uz_end + 0.12), Vector3(w, upper_h, 0.24), mat_steel_dark, true)

	# Передняя стена 2-го яруса (Z = 20.0) с ШИРОКОЙ УЗКОЙ БРОНЕЩЕЛЬЮ (Y = 4.95..5.4, X = -1.8..+1.8)
	_add_box(self, Vector3(0.0, deck_y + 0.675, uz_start - 0.12), Vector3(w, 1.35, 0.24), mat_steel_dark, true)
	_add_box(self, Vector3(0.0, 6.0, uz_start - 0.12), Vector3(w, 1.2, 0.24), mat_steel_dark, true)
	_add_box(self, Vector3(-2.25, 5.175, uz_start - 0.12), Vector3(0.9, 0.45, 0.24), mat_steel_dark, true)
	_add_box(self, Vector3(2.25, 5.175, uz_start - 0.12), Vector3(0.9, 0.45, 0.24), mat_steel_dark, true)
	upper_shutter_front = _add_box(self, Vector3(0.0, 5.64, uz_start + 0.04), Vector3(3.66, 0.48, 0.06), mat_steel_mid, false)

	# Левая стена 2-го яруса (X = -2.7) со смотровой щелью (Z = 22.0..26.8, Y = 4.95..5.4)
	_add_box(self, Vector3(-2.82, deck_y + 0.675, ucz), Vector3(0.24, 1.35, ulen), mat_steel_dark, true)
	_add_box(self, Vector3(-2.82, 6.0, ucz), Vector3(0.24, 1.2, ulen), mat_steel_dark, true)
	_add_box(self, Vector3(-2.82, 5.175, 21.0), Vector3(0.24, 0.45, 2.0), mat_steel_dark, true)
	_add_box(self, Vector3(-2.82, 5.175, 27.8), Vector3(0.24, 0.45, 2.0), mat_steel_dark, true)
	upper_shutter_left = _add_box(self, Vector3(-2.66, 5.64, 24.4), Vector3(0.06, 0.48, 4.86), mat_steel_mid, false)

	# Правая стена 2-го яруса (X = +2.7) со смотровой щелью (Z = 22.0..26.8, Y = 4.95..5.4)
	_add_box(self, Vector3(2.82, deck_y + 0.675, ucz), Vector3(0.24, 1.35, ulen), mat_steel_dark, true)
	_add_box(self, Vector3(2.82, 6.0, ucz), Vector3(0.24, 1.2, ulen), mat_steel_dark, true)
	_add_box(self, Vector3(2.82, 5.175, 21.0), Vector3(0.24, 0.45, 2.0), mat_steel_dark, true)
	_add_box(self, Vector3(2.82, 5.175, 27.8), Vector3(0.24, 0.45, 2.0), mat_steel_dark, true)
	upper_shutter_right = _add_box(self, Vector3(2.66, 5.64, 24.4), Vector3(0.06, 0.48, 4.86), mat_steel_mid, false)

	# Защитные перила вокруг люка трапа на 2-м ярусе (свободный выход с трапа на Z = 20.0..22.0)
	_add_box(self, Vector3(1.15, deck_y + 0.55, 24.6), Vector3(0.1, 1.1, 5.2), mat_steel_rib, true)
	_add_box(self, Vector3(1.92, deck_y + 0.55, 27.2), Vector3(1.55, 1.1, 0.1), mat_steel_rib, true)

	# Рёбра жёсткости и потолочные фонари 2-го яруса (управляются общей кнопкой освещения!)
	_add_box(self, Vector3(0.0, roof_y - 0.1, 22.5), Vector3(w, 0.16, 0.16), mat_steel_rib, false)
	_add_box(self, Vector3(0.0, roof_y - 0.1, 26.2), Vector3(w, 0.16, 0.16), mat_steel_rib, false)
	_add_ceiling_lamp(Vector3(-0.7, roof_y - 0.16, 22.8), 2.3)
	_add_ceiling_lamp(Vector3(0.3, roof_y - 0.16, 26.5), 2.0)
	_add_label3d(Vector3(0.0, 5.88, 20.08), 0.0, "2-Й ЯРУС — ВЕРХНЯЯ ОРУДИЙНАЯ БАШНЯ", 26)

	# --- 3. ВЕРХНЯЯ СДВОЕННАЯ ПУШКА / ЗЕНИТНОЕ ОРУДИЕ ---
	# Массивная станина турели
	_add_box(self, Vector3(-0.65, deck_y + 0.55, 22.6), Vector3(1.35, 1.1, 1.35), mat_steel_mid, true)

	# Вращающийся лафет верхней пушки
	upper_turret_pivot = Node3D.new()
	upper_turret_pivot.position = Vector3(-0.65, deck_y + 1.35, 22.6)
	add_child(upper_turret_pivot)
	_add_box(upper_turret_pivot, Vector3(0.0, 0.0, 0.0), Vector3(0.95, 0.55, 1.1), mat_steel_dark, false)

	# Качающаяся часть со сдвоенными стволами
	upper_turret_barrels = Node3D.new()
	upper_turret_barrels.position = Vector3(0.0, 0.18, -0.35)
	upper_turret_pivot.add_child(upper_turret_barrels)
	_add_box(upper_turret_barrels, Vector3(-0.22, 0.0, -1.65), Vector3(0.16, 0.16, 3.4), mat_steel_rib, false)
	_add_box(upper_turret_barrels, Vector3(0.22, 0.0, -1.65), Vector3(0.16, 0.16, 3.4), mat_steel_rib, false)
	_add_box(upper_turret_barrels, Vector3(0.0, 0.0, 0.35), Vector3(0.68, 0.34, 0.65), mat_brass, false) # Казённик

	# Вспышка выстрела верхней пушки
	upper_muzzle_light = OmniLight3D.new()
	upper_muzzle_light.position = Vector3(-0.65, deck_y + 1.65, 20.5)
	upper_muzzle_light.light_color = Color(1.0, 0.58, 0.15)
	upper_muzzle_light.light_energy = 0.0
	upper_muzzle_light.omni_range = 10.0
	add_child(upper_muzzle_light)

	# Интерактивные органы управления верхней пушкой (прямо за станиной)
	_add_interactable(
		self, Vector3(-1.15, deck_y + 1.18, 23.45), Vector3(0.32, 0.32, 0.32), mat_brass,
		"upper_turret_aim", "Поворот верхней пушки (Азимут)", "[E/ЛКМ] Вправо +15°", "[Q/ПКМ] Влево -15°"
	)
	_add_interactable(
		self, Vector3(-0.15, deck_y + 1.18, 23.45), Vector3(0.32, 0.32, 0.32), mat_copper,
		"upper_turret_elev", "Возвышение стволов верхней пушки", "[E/ЛКМ] Выше +10°", "[Q/ПКМ] Ниже -10°"
	)
	_add_interactable(
		self, Vector3(-0.65, deck_y + 1.25, 23.55), Vector3(0.3, 0.26, 0.3), mat_red_valve,
		"upper_turret_fire", "Гашетка верхней сдвоенной пушки", "[E/ЛКМ] ОГОНЬ!"
	)
	upper_turret_label = _add_label3d(Vector3(-0.65, deck_y + 2.15, 23.25), 0.0, "ВЕРХНЯЯ ПУШКА ГОТОВА", 22, Color(0.45, 1.0, 0.6))

	# Ящик кассетных снарядов (левая стена 2-го яруса)
	_add_box(self, Vector3(-2.15, deck_y + 0.5, 26.0), Vector3(0.95, 1.0, 2.2), mat_crate, true)
	_add_interactable(
		self, Vector3(-1.85, deck_y + 1.12, 26.0), Vector3(0.65, 0.35, 1.4), mat_brass,
		"upper_ammo_rack", "Кассеты снарядов верхней пушки", "[E/ЛКМ] Перезарядить кассету (6 выстр.)"
	)
	_add_label3d(Vector3(-2.55, deck_y + 1.75, 26.0), 90.0, "КАССЕТЫ БК", 20)

	# Пульт бронешторок, верхнего прожектора и дублёр света у площадки трапа (Z = 20.7)
	_add_box(self, Vector3(0.6, deck_y + 0.5, 20.65), Vector3(1.1, 1.0, 0.7), mat_steel_dark, true)
	_add_interactable(
		self, Vector3(0.3, deck_y + 1.1, 20.65), Vector3(0.2, 0.18, 0.2), mat_red_valve,
		"upper_shutters", "Бронешторки 2-го яруса", "[E/ЛКМ] Закрыть / Открыть"
	)
	var sw_usl := _add_interactable(
		self, Vector3(0.62, deck_y + 1.1, 20.65), Vector3(0.2, 0.18, 0.2), mat_off_lamp,
		"upper_searchlight", "Верхний боевой прожектор", "[E/ЛКМ] Вкл / Выкл"
	)
	upper_searchlight_switch_mesh = sw_usl.get_child(1) as MeshInstance3D
	_add_interactable(
		self, Vector3(0.94, deck_y + 1.1, 20.65), Vector3(0.2, 0.18, 0.2), mat_blue_glow,
		"cabin_lights", "Выключатель освещения состава", "[E/ЛКМ] Вкл / Выкл"
	)

	# Верхний прожектор наружу с 2-го яруса
	upper_searchlight_spot = SpotLight3D.new()
	upper_searchlight_spot.position = Vector3(0.0, deck_y + 2.4, 19.4)
	upper_searchlight_spot.light_color = Color(0.95, 0.96, 1.0)
	upper_searchlight_spot.light_energy = 16.0
	upper_searchlight_spot.spot_range = 95.0
	upper_searchlight_spot.spot_angle = 28.0
	upper_searchlight_spot.shadow_enabled = true
	upper_searchlight_spot.visible = false
	add_child(upper_searchlight_spot)

	# Крышные детали Вагона 1 (видны из смотровой щели 2-го яруса!)
	_add_box(self, Vector3(0.0, 4.35, 5.2), Vector3(1.1, 1.6, 1.1), mat_steel_mid, false)
	_add_box(self, Vector3(0.0, 4.35, 8.2), Vector3(1.1, 1.6, 1.1), mat_steel_mid, false)
	_add_box(self, Vector3(0.0, 3.85, 13.5), Vector3(2.2, 0.55, 4.2), mat_steel_rib, false)


# ==============================================================================
# ОТСЕК 5: ЖИЛОЙ ОТСЕК И ШТУРМАНСКАЯ (Z = +29..+38)
# ==============================================================================
func _build_zone5_living_quarters() -> void:
	# Откидная койка слева
	_add_interactable(
		self, Vector3(-1.75, 0.52, 34.5), Vector3(1.4, 0.48, 2.4), mat_wood,
		"bunk_bed", "Койка машиниста", "[E/ЛКМ] Передохнуть (+100% сил, +дух)"
	)
	_add_label3d(Vector3(-2.5, 1.75, 34.5), 90.0, "ЗОНА ОТДЫХА", 22)

	# Печка-буржуйка с чайником
	_add_box(self, Vector3(-1.95, 0.5, 31.4), Vector3(0.85, 1.0, 0.85), mat_steel_dark, true)
	_add_interactable(
		self, Vector3(-1.95, 1.14, 31.4), Vector3(0.38, 0.3, 0.38), mat_copper,
		"stove_tea", "Печка с чайником и консервами", "[E/ЛКМ] Подкрепиться (+тепло, +силы)"
	)

	# Аптечка на стене
	_add_interactable(
		self, Vector3(-2.52, 1.58, 32.8), Vector3(0.18, 0.46, 0.46), mat_red_valve,
		"medkit", "Аптечка первой помощи", "[E/ЛКМ] Восстановить здоровье (100%)"
	)

	# Штурманский стол с картой и радиостанцией справа
	_add_box(self, Vector3(1.85, 0.48, 33.5), Vector3(1.4, 0.96, 3.4), mat_wood, true)
	_add_interactable(
		self, Vector3(1.75, 1.02, 32.8), Vector3(0.85, 0.1, 1.35), mat_brass,
		"route_map", "Штурманская карта маршрута", "[E/ЛКМ] Сверить дистанцию и запасы"
	)
	_add_interactable(
		self, Vector3(1.85, 1.24, 34.4), Vector3(0.65, 0.52, 0.8), mat_steel_dark,
		"radio_station", "Дальняя радиостанция", "[E/ЛКМ] Принять радиосводку"
	)
	# Патефон
	_add_interactable(
		self, Vector3(1.85, 1.16, 31.4), Vector3(0.45, 0.38, 0.45), mat_copper,
		"gramophone", "Патефон / Радиоприёмник", "[E/ЛКМ] Вкл / Выкл (+боевой дух)"
	)
	gramophone_lamp = _add_box(self, Vector3(1.85, 1.48, 31.4), Vector3(0.1, 0.1, 0.1), mat_off_lamp, false)
	_add_label3d(Vector3(2.5, 2.05, 33.5), -90.0, "ШТУРМАНСКИЙ СТОЛ И РАДИО", 22)


# ==============================================================================
# ОТСЕК 6: ТЕНДЕР-СКЛАД И ШЛЮЗ ВЫХОДА (Z = +40..+52)
# ==============================================================================
func _build_zone6_tender_airlock() -> void:
	# Основной угольный бункер (слева)
	_add_box(self, Vector3(-1.75, 0.75, 44.5), Vector3(1.75, 1.5, 4.4), mat_steel_mid, true)
	_add_interactable(
		self, Vector3(-1.65, 1.62, 44.5), Vector3(1.5, 0.45, 4.0), mat_coal,
		"main_coal_transfer", "Главный угольный бункер тендера", "[E/ЛКМ] Перегрузить +20 лопат в котельную"
	)
	_add_label3d(Vector3(-2.5, 2.45, 44.5), 90.0, "ГЛАВНЫЙ УГОЛЬНЫЙ БУНКЕР", 22)

	# Гигантский клёпаный водяной бак (слева ближе к хвосту)
	_add_box(self, Vector3(-1.75, 1.35, 49.0), Vector3(1.75, 2.5, 3.2), mat_water_tank, true)
	_add_interactable(
		self, Vector3(-0.82, 1.2, 49.0), Vector3(0.22, 0.44, 0.44), mat_blue_glow,
		"water_tank_valve", "Магистраль водяного бака", "[E/ЛКМ] Проверить резерв воды"
	)

	# Стеллажи с запчастями и ящиками (справа)
	_add_box(self, Vector3(1.9, 1.05, 45.0), Vector3(1.3, 2.1, 4.8), mat_crate, true)
	_add_interactable(
		self, Vector3(1.35, 1.15, 45.0), Vector3(0.55, 0.85, 2.2), mat_steel_mid,
		"parts_shelf", "Стеллаж запчастей и лома", "[E/ЛКМ] Взять +4 металлолома для верстака"
	)
	_add_label3d(Vector3(2.5, 2.45, 45.0), -90.0, "СКЛАД ЗАПЧАСТЕЙ", 22)

	# Вешалка снаряжения у шлюза (противогаз, фонарь)
	_add_interactable(
		self, Vector3(2.48, 1.45, 50.0), Vector3(0.28, 1.2, 0.75), mat_amber_glow,
		"gear_rack", "Вешалка снаряжения (противогаз, фонарь)", "[E/ЛКМ] Надеть / Снять"
	)

	# Бронированный шлюз выхода (задняя стенка Z = 51.9)
	_add_interactable(
		self, Vector3(0.0, 1.25, 51.88), Vector3(1.45, 2.35, 0.24), mat_steel_mid,
		"airlock_door", "Бронированный шлюз выхода", "[E/ЛКМ] Вылазка на остановке (дозаправка)"
	)
	_add_label3d(Vector3(0.0, 2.7, 51.82), 180.0, "ШЛЮЗ ВЫХОДА НА ПУТИ", 26)


# ==============================================================================
# ВНЕШНИЙ МИР ЗА ЩЕЛЯМИ
# ==============================================================================
func _build_exterior_scroller() -> void:
	_add_box(self, Vector3(0, -1.2, -55.0), Vector3(110.0, 0.4, 160.0), _make_mat(Color(0.16, 0.16, 0.15), 0.0, 1.0), false)
	# Массивный нос бронепоезда с двумя дымовыми трубами
	_add_box(self, Vector3(0, 1.25, -10.0), Vector3(3.4, 1.65, 7.5), mat_steel_dark, false)
	_add_box(self, Vector3(0, 2.45, -8.8), Vector3(0.95, 1.0, 0.95), mat_steel_mid, false)
	_add_box(self, Vector3(0, 2.45, -11.4), Vector3(0.95, 1.0, 0.95), mat_steel_mid, false)

	var mat_pole := _make_mat(Color(0.18, 0.16, 0.14), 0.1, 0.95)
	for i in range(12):
		var z_pos := -12.0 - float(i) * 11.0
		var pole_l := _add_box(self, Vector3(-6.8, 2.6, z_pos), Vector3(0.28, 7.5, 0.28), mat_pole, false)
		var pole_r := _add_box(self, Vector3(6.8, 2.6, z_pos), Vector3(0.28, 7.5, 0.28), mat_pole, false)
		passing_poles.append(pole_l)
		passing_poles.append(pole_r)


func _process(delta: float) -> void:
	if train_systems == null:
		return

	# Анимация рычагов в рубке
	if throttle_handle:
		throttle_handle.rotation_degrees.x = lerpf(throttle_handle.rotation_degrees.x, lerpf(28.0, -35.0, train_systems.throttle), 8.0 * delta)
	if reverser_handle:
		reverser_handle.rotation_degrees.x = lerpf(reverser_handle.rotation_degrees.x, float(-train_systems.reverser) * 25.0, 8.0 * delta)
	if brake_handle:
		brake_handle.rotation_degrees.y = lerpf(brake_handle.rotation_degrees.y, lerpf(-35.0, 45.0, train_systems.brake), 8.0 * delta)

	# Бронешторки
	var target_shutter_y := 1.9 if train_systems.shutters_closed else 2.34
	if shutter_left:
		shutter_left.position.y = lerpf(shutter_left.position.y, target_shutter_y, 5.0 * delta)
	if shutter_right:
		shutter_right.position.y = lerpf(shutter_right.position.y, target_shutter_y, 5.0 * delta)

	# Мерцание топки и столб воды
	_flicker_time += delta * 9.0
	if firebox_light:
		var heat_ratio := clampf((train_systems.fire_temp - 80.0) / 720.0, 0.05, 1.3)
		firebox_light.light_energy = (2.8 + sin(_flicker_time) * 0.4 + cos(_flicker_time * 2.3) * 0.22) * heat_ratio

	if water_sight_bar:
		var wl := clampf(train_systems.water_level / 100.0, 0.05, 1.0)
		water_sight_bar.scale.y = wl

	# Вращение нижней башни и текст боевого поста
	if turret_ring:
		turret_ring.rotation_degrees.y = lerpf(turret_ring.rotation_degrees.y, -train_systems.turret_angle, 6.0 * delta)
	if turret_status_label:
		var state_txt := "ЗАРЯЖЕНО" if train_systems.turret_loaded else "РАЗРЯЖЕНО"
		turret_status_label.text = "НИЖНЯЯ БАШНЯ: %d° | %s\nБК: %s (%d)\nНАГРЕВ: %d%%" % [
			int(train_systems.turret_angle), state_txt,
			TrainSystems.AMMO_NAMES[train_systems.ammo_type_index],
			train_systems.ammo_counts[train_systems.ammo_type_index],
			int(train_systems.turret_heat)
		]

	# Анимация 2-го яруса: верхняя сдвоенная пушка, шторки и вспышка
	if upper_turret_pivot:
		upper_turret_pivot.rotation_degrees.y = lerpf(upper_turret_pivot.rotation_degrees.y, -train_systems.upper_turret_angle, 7.0 * delta)
	if upper_turret_barrels:
		upper_turret_barrels.rotation_degrees.x = lerpf(upper_turret_barrels.rotation_degrees.x, train_systems.upper_turret_elev, 7.0 * delta)
	if upper_turret_label:
		upper_turret_label.text = "ВЕРХНЯЯ ПУШКА: %d° | УГОЛ +%d°\nКАССЕТА: %d/6 (ЗАПАС: %d)\nНАГРЕВ: %d%%" % [
			int(train_systems.upper_turret_angle), int(train_systems.upper_turret_elev),
			train_systems.upper_turret_ammo, train_systems.upper_turret_reserve,
			int(train_systems.upper_turret_heat)
		]
	var upper_shutter_y := 5.175 if train_systems.upper_shutters_closed else 5.64
	if upper_shutter_front:
		upper_shutter_front.position.y = lerpf(upper_shutter_front.position.y, upper_shutter_y, 5.0 * delta)
	if upper_shutter_left:
		upper_shutter_left.position.y = lerpf(upper_shutter_left.position.y, upper_shutter_y, 5.0 * delta)
	if upper_shutter_right:
		upper_shutter_right.position.y = lerpf(upper_shutter_right.position.y, upper_shutter_y, 5.0 * delta)
	if upper_muzzle_light:
		upper_muzzle_light.light_energy = 8.0 if train_systems.upper_muzzle_flash_timer > 0.0 else 0.0

	# Свет отсеков, плафоны и прожекторы
	var power_ok := train_systems.battery_charge > 1.0
	var lights_active := train_systems.cabin_lights_on and power_ok
	if headlight_spot:
		headlight_spot.visible = train_systems.headlight_on and power_ok
	if upper_searchlight_spot:
		upper_searchlight_spot.visible = train_systems.upper_searchlight_on and power_ok
	for l in cabin_lights:
		l.visible = lights_active
	for bulb in cabin_lamp_meshes:
		bulb.material_override = mat_lamp_warm if lights_active else mat_off_lamp
	if cabin_lights_switch_mesh:
		cabin_lights_switch_mesh.material_override = mat_blue_glow if lights_active else mat_off_lamp
	if headlight_switch_mesh:
		headlight_switch_mesh.material_override = mat_lamp_warm if (train_systems.headlight_on and power_ok) else mat_off_lamp
	if upper_searchlight_switch_mesh:
		upper_searchlight_switch_mesh.material_override = mat_lamp_warm if (train_systems.upper_searchlight_on and power_ok) else mat_off_lamp
	if dynamo_switch_mesh:
		dynamo_switch_mesh.material_override = mat_amber_glow if (train_systems.dynamo_on and not train_systems.fuse_blown) else mat_off_lamp

	# Экран телеметрии в рубке
	if console_screen:
		var rev_txt := "ВПЕРЁД" if train_systems.reverser == 1 else ("НАЗАД" if train_systems.reverser == -1 else "НЕЙТР.")
		console_screen.text = "СКР: %4.1f км/ч | %s | ПЕСОК: %s\nПАР: %4.1f бар | ВОДА: %2d%% | ШЛАК: %2d%%\nТЯГА: %3d%% | ТОРМ: %3d%% | БРОНЯ: %3d%%\nТОК: %3d%% | ТОПКА: %2d%% | ПУТЬ: %.2f км" % [
			train_systems.speed_kmh, rev_txt, ("ВКЛ" if train_systems.sanders_on else "ВЫКЛ"),
			train_systems.steam_pressure, int(train_systems.water_level), int(train_systems.slag_level),
			int(train_systems.throttle * 100.0), int(train_systems.brake * 100.0), int(train_systems.armor_integrity),
			int(train_systems.battery_charge), int(train_systems.coal_in_firebox), train_systems.distance_km
		]

	# Лампы
	if pressure_lamp:
		if train_systems.steam_pressure > 13.5 or train_systems.steam_pressure < 2.0:
			pressure_lamp.material_override = mat_red_glow
		elif train_systems.steam_pressure > 11.5:
			pressure_lamp.material_override = mat_amber_glow
		else:
			pressure_lamp.material_override = mat_green_glow
	if water_lamp:
		water_lamp.material_override = mat_red_glow if train_systems.water_level < 22.0 else mat_green_glow
	if power_lamp:
		power_lamp.material_override = mat_red_glow if (train_systems.fuse_blown or train_systems.battery_charge < 15.0) else mat_green_glow
	if fuse_lamp:
		fuse_lamp.material_override = mat_red_glow if train_systems.fuse_blown else mat_green_glow
	if leak_lamp:
		leak_lamp.material_override = mat_red_glow if train_systems.pipe_leak else mat_green_glow
	if armor_lamp:
		armor_lamp.material_override = mat_red_glow if train_systems.hull_breach else mat_green_glow
	if gramophone_lamp:
		gramophone_lamp.material_override = mat_amber_glow if train_systems.gramophone_on else mat_off_lamp

	# Движение столбов за щелями
	var speed_mps := train_systems.speed_kmh / 3.6
	for pole in passing_poles:
		pole.position.z += speed_mps * delta
		if pole.position.z > 8.0:
			pole.position.z -= 132.0
		elif pole.position.z < -124.0:
			pole.position.z += 132.0
