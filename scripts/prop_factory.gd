extends RefCounted
class_name PropFactory

const KITBASH_DIR := "res://assets/models/kitbash_rivets_plaques/individual/"
static var _kitbash_cache: Dictionary = {}


# Загружает и кеширует .glb ассет из kitbash_rivets_plaques/individual/ (поддерживает и импортированный PackedScene, и прямой GLTFDocument)
static func place_kitbash(parent: Node3D, filename: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, uniform_scale: float = 1.0) -> Node3D:
	var res_path := KITBASH_DIR + filename
	var proto: Node3D = null

	if _kitbash_cache.has(filename):
		proto = _kitbash_cache[filename]
	else:
		if ResourceLoader.exists(res_path):
			var packed := ResourceLoader.load(res_path)
			if packed is PackedScene:
				proto = packed.instantiate() as Node3D
		if proto == null:
			var abs_path := ProjectSettings.globalize_path(res_path)
			if FileAccess.file_exists(abs_path):
				var doc := GLTFDocument.new()
				var state := GLTFState.new()
				if doc.append_from_file(abs_path, state) == OK:
					proto = doc.generate_scene(state) as Node3D
		if proto != null:
			_kitbash_cache[filename] = proto

	if proto == null:
		return null

	var inst := proto.duplicate() as Node3D
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = Vector3.ONE * uniform_scale
	parent.add_child(inst)
	return inst


# Ставит полосу заклёпок строго ВЕРТИКАЛЬНО и ПЛОСКО вдоль стены (wall_yaw_deg: 0=+Z, 180=-Z, 90=+X, -90=-X)
static func place_rivet_vertical(parent: Node3D, filename: String, pos: Vector3, wall_yaw_deg: float, uniform_scale: float = 1.0) -> Node3D:
	var inst := place_kitbash(parent, filename, pos, Vector3.ZERO, uniform_scale)
	if inst == null:
		return null
	# 1) Поднимаем плашку вертикально (normal +Y -> +Z)
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	# 2) Разворачиваем длину полосы (local X) вертикально вверх (+Y) в плоскости стены
	b = Basis(Vector3.BACK, PI * 0.5) * b
	# 3) Поворачиваем вокруг мировой оси Y к нужной стене
	b = Basis(Vector3.UP, deg_to_rad(wall_yaw_deg)) * b
	inst.basis = b.scaled(Vector3.ONE * uniform_scale)
	return inst


static func clear_kitbash_cache() -> void:
	for key in _kitbash_cache.keys():
		var node = _kitbash_cache[key]
		if node is Node and is_instance_valid(node):
			node.free()
	_kitbash_cache.clear()


static func add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool = false) -> MeshInstance3D:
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


static func add_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = h
	cyl.radial_segments = 14
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func add_sphere(parent: Node3D, pos: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = r
	sph.height = r * 2.0
	sph.radial_segments = 12
	sph.rings = 8
	mi.mesh = sph
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func make_interactable(parent: Node3D, pos: Vector3, col_size: Vector3, action_id: String, display_name: String, hint: String, alt_hint: String = "", rot_deg: Vector3 = Vector3.ZERO) -> Interactable:
	var inter := Interactable.new()
	inter.action_id = action_id
	inter.display_name = display_name
	inter.hint_text = hint
	inter.alt_hint_text = alt_hint
	inter.position = pos
	inter.rotation_degrees = rot_deg
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = col_size
	col.shape = shape
	inter.add_child(col)
	parent.add_child(inter)
	return inter


# 1. Промышленный потолочный фонарь в металлической сетке (как на концептах!)
static func build_caged_lamp(parent: Node3D, pos: Vector3, energy: float, mats: ProceduralMaterials, lights_arr: Array[OmniLight3D], bulbs_arr: Array[MeshInstance3D]) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	# Основание плафона
	add_cyl(root, Vector3(0, 0.14, 0), 0.14, 0.16, 0.08, mats.mat_steel_rib)
	# Стеклянный колпак-лампа
	var bulb := add_sphere(root, Vector3(0, 0.02, 0), 0.11, mats.mat_lamp_warm)
	bulbs_arr.append(bulb)
	# Защитная сетка вокруг фонаря (кольцо + 4 дуги)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.12
	tor.outer_radius = 0.14
	ring.mesh = tor
	ring.material_override = mats.mat_steel_rib
	ring.position = Vector3(0, 0.02, 0)
	root.add_child(ring)
	for ang in [0.0, 90.0]:
		add_box(root, Vector3(0, 0.02, 0), Vector3(0.28, 0.018, 0.018), mats.mat_steel_rib).rotation_degrees.y = ang
		add_box(root, Vector3(0, -0.09, 0), Vector3(0.22, 0.018, 0.018), mats.mat_steel_rib).rotation_degrees.y = ang

	var light := OmniLight3D.new()
	light.position = Vector3(0, -0.18, 0)
	light.light_color = Color(1.0, 0.80, 0.54)
	light.light_energy = energy * 0.65
	light.light_specular = 0.18
	light.light_size = 0.42
	light.omni_range = 11.0
	light.omni_attenuation = 1.0
	root.add_child(light)
	lights_arr.append(light)


# Создаёт круглый 32-сегментный диск с идеальной 1:1 планарной UV-развёрткой (0..1) для циферблатов!
static func _make_disk_mesh(radius: float, segments: int = 32) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		var a0 := float(i) * (TAU / float(segments))
		var a1 := float(i + 1) * (TAU / float(segments))
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)

		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(0, 0, 0))

		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(0.5 + 0.49 * c0, 0.5 - 0.49 * s0))
		st.add_vertex(Vector3(c0 * radius, s0 * radius, 0))

		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(0.5 + 0.49 * c1, 0.5 - 0.49 * s1))
		st.add_vertex(Vector3(c1 * radius, s1 * radius, 0))
	return st.commit()


# 2. Реалистичный аналоговый манометр (гладкий 32-гранный латунный корпус, 1:1 UV-циферблат с цифрами, точная стрелка с противовесом!)
static func build_analog_gauge(parent: Node3D, pos: Vector3, rot_deg: Vector3, radius: float, mats: ProceduralMaterials, dial_mat: Material = null) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = rot_deg
	parent.add_child(root)

	# Гладкий 32-сегментный корпус манометра
	var body_mi := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = radius
	bcyl.bottom_radius = radius * 1.06
	bcyl.height = 0.08
	bcyl.radial_segments = 32
	body_mi.mesh = bcyl
	body_mi.material_override = mats.mat_steel_rib
	body_mi.position = Vector3(0, 0, -0.036)
	body_mi.rotation_degrees = Vector3(90, 0, 0)
	root.add_child(body_mi)

	# Гладкий латунный обод-безель (TorusMesh 28 сегментов)
	var bezel_mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = radius * 0.87
	tor.outer_radius = radius * 1.04
	tor.rings = 28
	tor.ring_segments = 12
	bezel_mi.mesh = tor
	bezel_mi.material_override = mats.mat_brass
	bezel_mi.position = Vector3(0, 0, 0.012)
	bezel_mi.rotation_degrees = Vector3(90, 0, 0)
	root.add_child(bezel_mi)

	# Идеально отмапленный круглый циферблат (утоплен внутрь обода!)
	var face_mi := MeshInstance3D.new()
	face_mi.mesh = _make_disk_mesh(radius * 0.90, 32)
	face_mi.material_override = dial_mat if dial_mat != null else mats.mat_gauge_pressure
	face_mi.position = Vector3(0, 0, 0.006)
	root.add_child(face_mi)

	# Тонкая профилированная стрелка с противовесом и латунной осью
	var needle := Node3D.new()
	needle.position = Vector3(0, 0, 0.015)
	root.add_child(needle)
	add_box(needle, Vector3(0, radius * 0.34, 0), Vector3(radius * 0.055, radius * 0.72, 0.006), mats.mat_red_valve)
	add_box(needle, Vector3(0, -radius * 0.14, 0), Vector3(radius * 0.09, radius * 0.24, 0.006), mats.mat_coal)
	add_cyl(needle, Vector3(0, 0, 0.004), radius * 0.11, radius * 0.12, 0.014, mats.mat_brass, Vector3(90, 0, 0))
	return needle


# 3. Промышленный тумблер / защищённая кнопка с колпачком и сигнальной лампой
static func build_toggle_switch(parent: Node3D, pos: Vector3, rot_deg: Vector3, mats: ProceduralMaterials, action_id: String, display_name: String, hint: String, guarded_red: bool, glow_mat: Material) -> Dictionary:
	var inter := make_interactable(parent, pos, Vector3(0.2, 0.22, 0.24), action_id, display_name, hint, "", rot_deg)
	# Стальная подложка-панель
	add_box(inter, Vector3(0, 0, 0), Vector3(0.18, 0.03, 0.22), mats.mat_steel_rib)
	# Сигнальная лампа сверху на плашке
	var lamp := add_sphere(inter, Vector3(0, 0.03, -0.06), 0.028, glow_mat)
	add_cyl(inter, Vector3(0, 0.018, -0.06), 0.034, 0.038, 0.02, mats.mat_brass)
	# Сам поворотный рычажок-тумблер
	var lever := Node3D.new()
	lever.position = Vector3(0, 0.02, 0.03)
	inter.add_child(lever)
	add_cyl(lever, Vector3(0, 0.045, 0), 0.012, 0.014, 0.09, mats.mat_brass)
	add_sphere(lever, Vector3(0, 0.092, 0), 0.02, mats.mat_red_valve if guarded_red else mats.mat_steel_rib)
	if guarded_red:
		# Открытые боковые защитные бортики-предохранители (рычажок ходит строго МЕЖДУ ними, ничего не врезается!)
		add_box(inter, Vector3(-0.044, 0.048, 0.03), Vector3(0.014, 0.068, 0.115), mats.mat_red_valve)
		add_box(inter, Vector3(0.044, 0.048, 0.03), Vector3(0.014, 0.068, 0.115), mats.mat_red_valve)
		add_box(inter, Vector3(0.0, 0.048, 0.092), Vector3(0.102, 0.068, 0.014), mats.mat_red_valve)
	return {"lever": lever, "lamp": lamp}


# 4. Зубчатый стальной рычаг тяги / реверса (как на концепте кабины!)
static func build_notched_lever(parent: Node3D, pos: Vector3, scale_v: float, mats: ProceduralMaterials, action_id: String, display_name: String, hint: String, alt_hint: String, grip_mat: Material) -> Node3D:
	var inter := make_interactable(parent, pos, Vector3(0.32 * scale_v, 0.45 * scale_v, 0.55 * scale_v), action_id, display_name, hint, alt_hint)
	# Тумба-сектор с зубцами
	add_box(inter, Vector3(-0.08 * scale_v, 0.06 * scale_v, 0), Vector3(0.04 * scale_v, 0.22 * scale_v, 0.46 * scale_v), mats.mat_armor_mid)
	add_box(inter, Vector3(0.08 * scale_v, 0.06 * scale_v, 0), Vector3(0.04 * scale_v, 0.22 * scale_v, 0.46 * scale_v), mats.mat_armor_mid)
	for zi in range(-2, 3):
		add_box(inter, Vector3(0.08 * scale_v, 0.18 * scale_v, float(zi) * 0.085 * scale_v), Vector3(0.05 * scale_v, 0.03 * scale_v, 0.03 * scale_v), mats.mat_brass)
	# Подвижная рукоять рычага
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 0.05 * scale_v, 0)
	inter.add_child(pivot)
	add_box(pivot, Vector3(0, 0.22 * scale_v, 0), Vector3(0.04 * scale_v, 0.44 * scale_v, 0.045 * scale_v), mats.mat_steel_rib)
	# Т-образная рукоятка
	add_cyl(pivot, Vector3(0, 0.44 * scale_v, 0), 0.03 * scale_v, 0.03 * scale_v, 0.24 * scale_v, grip_mat, Vector3(0, 0, 90))
	return pivot


# 5. Латунный кран воздушного тормоза на стойке (как на концепте кабины!)
static func build_brake_stand(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String, display_name: String, hint: String, alt_hint: String) -> Node3D:
	var inter := make_interactable(parent, pos, Vector3(0.36, 0.42, 0.36), action_id, display_name, hint, alt_hint)
	add_cyl(inter, Vector3(0, -0.05, 0), 0.09, 0.11, 0.32, mats.mat_brass)
	add_cyl(inter, Vector3(0, 0.11, 0), 0.13, 0.13, 0.06, mats.mat_steel_rib)
	var handle := Node3D.new()
	handle.position = Vector3(0, 0.16, 0)
	inter.add_child(handle)
	add_box(handle, Vector3(0.14, 0, 0), Vector3(0.28, 0.036, 0.045), mats.mat_brass)
	add_cyl(handle, Vector3(0.28, 0.03, 0), 0.025, 0.022, 0.09, mats.mat_wood)
	return handle


# 6. 3D-вентиль со спицами и рукояткой
static func build_handwheel(parent: Node3D, pos: Vector3, radius: float, rot_deg: Vector3, wheel_mat: Material, mats: ProceduralMaterials, action_id: String, display_name: String, hint: String, alt_hint: String = "") -> Node3D:
	var inter := Interactable.new()
	inter.action_id = action_id
	inter.display_name = display_name
	inter.hint_text = hint
	inter.alt_hint_text = alt_hint
	inter.position = pos
	inter.rotation_degrees = rot_deg

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius * 1.15
	shape.height = 0.22
	col.shape = shape
	inter.add_child(col)

	add_cyl(inter, Vector3(0, -0.09, 0), radius * 0.16, radius * 0.2, 0.22, mats.mat_steel_rib)
	var wheel := Node3D.new()
	wheel.position = Vector3(0, 0.04, 0)
	inter.add_child(wheel)

	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.78
	torus.outer_radius = radius
	torus.rings = 16
	torus.ring_segments = 10
	rim.mesh = torus
	rim.material_override = wheel_mat
	wheel.add_child(rim)

	add_cyl(wheel, Vector3.ZERO, radius * 0.22, radius * 0.22, 0.07, mats.mat_armor_mid)
	for ang in [0.0, 90.0]:
		add_box(wheel, Vector3.ZERO, Vector3(radius * 1.72, 0.035, 0.035), wheel_mat).rotation_degrees.y = ang
	add_cyl(wheel, Vector3(radius * 0.88, 0.06, 0), 0.024, 0.024, 0.1, mats.mat_steel_rib)

	parent.add_child(inter)
	return wheel


# 7. Броневой интерком с телефонной трубкой (правая стена рубки!)
static func build_intercom(parent: Node3D, pos: Vector3, rot_deg: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	var inter := make_interactable(parent, pos, Vector3(0.22, 0.48, 0.3), action_id, "Броневой интерком", "[E/ЛКМ] Проверить связь с отсеками", "", rot_deg)
	add_box(inter, Vector3(0, 0, 0), Vector3(0.12, 0.42, 0.24), mats.mat_armor_mid)
	for sy in [-0.08, -0.04, 0.0, 0.04, 0.08]:
		add_box(inter, Vector3(0.065, sy, 0), Vector3(0.015, 0.014, 0.15), mats.mat_steel_rib)
	# Телефонная трубка на крючке
	add_cyl(inter, Vector3(0.09, 0.0, 0.0), 0.024, 0.024, 0.28, mats.mat_coal)
	add_cyl(inter, Vector3(0.07, 0.13, 0.0), 0.048, 0.036, 0.06, mats.mat_coal, Vector3(0, 0, 90))
	add_cyl(inter, Vector3(0.07, -0.13, 0.0), 0.048, 0.036, 0.06, mats.mat_coal, Vector3(0, 0, 90))


# 8. Планшет с маршрутными листами на устойчивой стальной подставке (плотно стоит на пульте!)
static func build_clipboard_orders(parent: Node3D, pos: Vector3, rot_deg: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	# Неподвижная подставка-опора прямо на столешнице пульта
	add_box(parent, pos + Vector3(0, -0.025, 0), Vector3(0.42, 0.05, 0.48), mats.mat_steel_rib)
	var inter := make_interactable(parent, pos + Vector3(0, 0.015, 0), Vector3(0.55, 0.16, 0.52), action_id, "Маршрутные листы и приказы", "[E/ЛКМ] Прочитать приказы", "", rot_deg)
	add_box(inter, Vector3(0, 0, 0), Vector3(0.46, 0.03, 0.36), mats.mat_wood)
	add_box(inter, Vector3(-0.1, 0.02, 0), Vector3(0.19, 0.008, 0.28), mats.mat_paper_orders)
	add_box(inter, Vector3(0.11, 0.02, 0), Vector3(0.19, 0.008, 0.28), mats.mat_paper_orders)
	add_box(inter, Vector3(-0.1, 0.028, -0.13), Vector3(0.08, 0.016, 0.025), mats.mat_brass)
	add_box(inter, Vector3(0.11, 0.028, -0.13), Vector3(0.08, 0.016, 0.025), mats.mat_brass)


# 9. Глубокая двухстворчатая чугунная топка с настоящей 3D-камерой сгорания внутри котла!
static func build_firebox(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> OmniLight3D:
	var inter := make_interactable(parent, pos, Vector3(0.65, 1.18, 1.65), action_id, "Чугунная топка котла", "[E/ЛКМ] Закинуть лопату угля")
	# Массивная клёпаная рама портала топки (на уровне X = -0.82)
	add_box(inter, Vector3(-0.08, 0.56, 0), Vector3(0.22, 0.16, 1.68), mats.mat_steel_rib)
	add_box(inter, Vector3(-0.08, -0.52, 0), Vector3(0.22, 0.16, 1.68), mats.mat_steel_rib)
	add_box(inter, Vector3(-0.08, 0.02, -0.76), Vector3(0.22, 1.12, 0.16), mats.mat_steel_rib)
	add_box(inter, Vector3(-0.08, 0.02, 0.76), Vector3(0.22, 1.12, 0.16), mats.mat_steel_rib)

	# ГЛУБОКАЯ ВНУТРЕННЯЯ КАМЕРА ТОПКИ (глубина ~1.0 м внутрь котла: X = -0.10..-1.05!)
	add_box(inter, Vector3(-1.05, 0.02, 0), Vector3(0.1, 1.04, 1.48), mats.mat_boiler_soot) # Дальняя стенка топки
	add_box(inter, Vector3(-0.58, 0.50, 0), Vector3(0.95, 0.08, 1.48), mats.mat_boiler_soot) # Свод топки
	add_box(inter, Vector3(-0.58, -0.46, 0), Vector3(0.95, 0.08, 1.48), mats.mat_boiler_soot) # Под топки
	add_box(inter, Vector3(-0.58, 0.02, -0.72), Vector3(0.95, 1.0, 0.08), mats.mat_boiler_soot)
	add_box(inter, Vector3(-0.58, 0.02, 0.72), Vector3(0.95, 1.0, 0.08), mats.mat_boiler_soot)

	# Чугунные колосники в глубине топки
	for gz in [-0.52, -0.35, -0.17, 0.0, 0.17, 0.35, 0.52]:
		add_box(inter, Vector3(-0.56, -0.39, gz), Vector3(0.86, 0.04, 0.05), mats.mat_steel_rib)

	# Глубокий раскалённый слой углей и пламени (в 2 ряда в глубину топки!)
	add_box(inter, Vector3(-0.62, -0.34, 0), Vector3(0.78, 0.12, 1.32), mats.mat_fire_embers)
	add_box(inter, Vector3(-0.94, -0.14, 0), Vector3(0.14, 0.42, 1.24), mats.mat_fire_embers) # Зарево на дальней стенке
	for row in [0, 1]:
		var rx := -0.34 if row == 0 else -0.74
		for ci in range(7):
			var cz := lerpf(-0.54, 0.54, float(ci) / 6.0) + (0.06 if row == 1 else 0.0)
			var ch := 0.12 + fmod(float(ci + row * 3) * 0.06, 0.15)
			var c_mat := mats.mat_fire_embers if (ci + row) % 2 == 0 else mats.mat_coal
			add_box(inter, Vector3(rx, -0.28 + ch * 0.35, cz), Vector3(0.22, ch, 0.22), c_mat).rotation_degrees = Vector3(ci * 19, ci * 31, 14)

	# Две тяжёлые чугунные дверцы, распахнутые наружу на петлях
	var door_l := add_box(inter, Vector3(0.28, 0.02, -0.82), Vector3(0.68, 0.94, 0.08), mats.mat_armor_mid)
	door_l.rotation_degrees.y = -24.0
	var door_r := add_box(inter, Vector3(0.28, 0.02, 0.82), Vector3(0.68, 0.94, 0.08), mats.mat_armor_mid)
	door_r.rotation_degrees.y = 24.0
	add_box(inter, Vector3(0.56, 0.02, -0.94), Vector3(0.06, 0.24, 0.06), mats.mat_brass)
	add_box(inter, Vector3(0.56, 0.02, 0.94), Vector3(0.06, 0.24, 0.06), mats.mat_brass)

	var fire_light := OmniLight3D.new()
	fire_light.position = pos + Vector3(-0.22, 0.08, 0.0)
	fire_light.light_color = Color(1.0, 0.42, 0.08)
	fire_light.light_energy = 3.6
	fire_light.light_specular = 0.20
	fire_light.omni_range = 8.5
	fire_light.shadow_enabled = true
	parent.add_child(fire_light)
	return fire_light


# 10. Полноценный полый стальной ящик-бункер с углём, уровень которого РЕАЛЬНО уменьшается по мере расхода!
static func build_coal_bunker_and_shovel(parent: Node3D, pos: Vector3, size_z: float, mats: ProceduralMaterials, action_id: String, display_name: String, hint: String, face_left: bool = true) -> Dictionary:
	var dir := -1.0 if face_left else 1.0
	var bin_w := 1.28
	var bin_h := 1.08
	var wall_t := 0.08
	# pos.y — уровень пола (0.0)!
	var inter := make_interactable(parent, pos + Vector3(0, bin_h * 0.5, 0), Vector3(bin_w + 0.16, bin_h + 0.25, size_z + 0.1), action_id, display_name, hint)

	# 4 реальных толстых стенки полого стального ящика + дно + уголки жёсткости
	# Дно ящика (лежит на полу)
	add_box(inter, Vector3(0, -bin_h * 0.5 + 0.04, 0), Vector3(bin_w, 0.08, size_z), mats.mat_boiler_soot, true)
	# Задняя высокая стенка (к борту вагона)
	add_box(inter, Vector3(-dir * (bin_w * 0.5 - wall_t * 0.5), 0.05, 0), Vector3(wall_t, bin_h + 0.1, size_z), mats.mat_boiler_soot, true)
	# Передняя стенка-бортик (чуть ниже, чтобы сверху и сбоку было отлично видно уровень угля внутри!)
	add_box(inter, Vector3(dir * (bin_w * 0.5 - wall_t * 0.5), -0.14, 0), Vector3(wall_t, bin_h - 0.28, size_z), mats.mat_armor_mid, true)
	# Два боковых торца ящика
	add_box(inter, Vector3(0, 0.0, -size_z * 0.5 + wall_t * 0.5), Vector3(bin_w, bin_h, wall_t), mats.mat_armor_mid, true)
	add_box(inter, Vector3(0, 0.0, size_z * 0.5 - wall_t * 0.5), Vector3(bin_w, bin_h, wall_t), mats.mat_armor_mid, true)
	# Стальная обвязка по верхним кромкам и угловые стойки
	add_box(inter, Vector3(dir * (bin_w * 0.5 - wall_t * 0.5), bin_h * 0.5 - 0.28, 0), Vector3(wall_t + 0.04, 0.05, size_z + 0.04), mats.mat_steel_rib)
	for sx in [-bin_w * 0.5, bin_w * 0.5]:
		for sz in [-size_z * 0.5, size_z * 0.5]:
			add_box(inter, Vector3(sx, 0.0, sz), Vector3(0.09, bin_h + 0.02, 0.09), mats.mat_steel_rib)

	# ДИНАМИЧЕСКАЯ НАСЫПЬ УГЛЯ ВНУТРИ ЯЩИКА (опускается и убывает при каждом наборе лопаты!)
	var coal_pile := Node3D.new()
	coal_pile.position = Vector3(0, 0.34, 0)
	inter.add_child(coal_pile)

	# Базовая толща угля (растягивается/сжимается вниз к дну ящика)
	add_box(coal_pile, Vector3(0, -0.36, 0), Vector3(bin_w - wall_t * 2.2, 0.72, size_z - wall_t * 2.2), mats.mat_coal)
	# 24 объёмных граненых куска угля сверху насыпи
	var cols := 3
	var rows := 8
	for r in range(rows):
		for c in range(cols):
			var idx := r * cols + c
			var cz := lerpf(-size_z * 0.42, size_z * 0.42, float(r) / float(rows - 1))
			var cx := lerpf(-(bin_w * 0.32), (bin_w * 0.32), float(c) / float(cols - 1))
			var mound := (1.0 - absf(cx) / (bin_w * 0.5)) * 0.14 + sin(float(idx) * 1.9) * 0.05
			var chunk := add_box(coal_pile, Vector3(cx, 0.02 + mound, cz), Vector3(0.30, 0.22, 0.32), mats.mat_coal)
			chunk.rotation_degrees = Vector3(idx * 23, idx * 41, idx * 17)

	# Угольная лопата, прислонённая сбоку к ящику (исчезает с подставки, когда игрок держит её с углём!)
	var shovel := Node3D.new()
	shovel.position = Vector3(dir * (bin_w * 0.5 + 0.14), 0.02, size_z * 0.36)
	shovel.rotation_degrees = Vector3(8, 0, dir * -12)
	inter.add_child(shovel)
	add_box(shovel, Vector3(0, -0.38, 0), Vector3(0.03, 0.32, 0.26), mats.mat_steel_rib)
	add_cyl(shovel, Vector3(0, 0.22, 0), 0.022, 0.024, 0.96, mats.mat_wood)
	add_box(shovel, Vector3(0, 0.72, 0), Vector3(0.03, 0.04, 0.16), mats.mat_steel_rib)

	return {"pile": coal_pile, "shovel": shovel}


# 11. Кочерга на настенном крюке
static func build_slag_poker(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	var inter := make_interactable(parent, pos, Vector3(0.32, 1.6, 0.45), action_id, "Кочерга кочегара", "[E/ЛКМ] Прочистить колосники от шлака")
	add_box(inter, Vector3(0.06, 0.65, 0), Vector3(0.08, 0.12, 0.36), mats.mat_armor_mid)
	add_cyl(inter, Vector3(-0.02, -0.05, -0.08), 0.016, 0.016, 1.45, mats.mat_steel_rib)
	add_box(inter, Vector3(-0.08, -0.74, -0.08), Vector3(0.16, 0.035, 0.035), mats.mat_steel_rib) # Крюк кочерги
	add_cyl(inter, Vector3(-0.02, -0.05, 0.08), 0.016, 0.016, 1.45, mats.mat_steel_rib)
	add_box(inter, Vector3(-0.02, -0.74, 0.08), Vector3(0.04, 0.08, 0.22), mats.mat_steel_rib)   # Грабли для шлака


# 12. Электрощит с предохранителями, медными шинами, кабелепроводами и рубильником (плотно на стене!)
static func build_fuse_cabinet(parent: Node3D, pos: Vector3, rot_deg: Vector3, mats: ProceduralMaterials, action_id: String) -> MeshInstance3D:
	# Кабельные трубы от щитка к полу и потолку
	add_cyl(parent, Vector3(pos.x + 0.02, 1.7, pos.z - 0.18), 0.032, 0.032, 3.4, mats.mat_steel_rib)
	add_cyl(parent, Vector3(pos.x + 0.02, 1.7, pos.z + 0.18), 0.032, 0.032, 3.4, mats.mat_steel_rib)
	var inter := make_interactable(parent, pos, Vector3(0.28, 0.85, 0.78), action_id, "Щиток предохранителей динамо", "[E/ЛКМ] Заменить предохранитель (1 запчасть)", "", rot_deg)
	add_box(inter, Vector3(0, 0, 0), Vector3(0.18, 0.78, 0.68), mats.mat_armor_mid)
	add_box(inter, Vector3(-0.09, 0, 0), Vector3(0.02, 0.66, 0.56), mats.mat_steel_rib)
	# 4 керамических предохранителя на медных шинах
	add_box(inter, Vector3(-0.11, 0.16, 0), Vector3(0.02, 0.03, 0.48), mats.mat_copper)
	add_box(inter, Vector3(-0.11, -0.06, 0), Vector3(0.02, 0.03, 0.48), mats.mat_copper)
	for fz in [-0.18, -0.06, 0.06, 0.18]:
		add_cyl(inter, Vector3(-0.12, 0.05, fz), 0.028, 0.028, 0.2, mats.mat_medkit_white)
		add_cyl(inter, Vector3(-0.12, 0.15, fz), 0.031, 0.031, 0.04, mats.mat_brass)
		add_cyl(inter, Vector3(-0.12, -0.05, fz), 0.031, 0.031, 0.04, mats.mat_brass)
	# Рубильник внизу
	add_box(inter, Vector3(-0.14, -0.22, 0), Vector3(0.12, 0.04, 0.22), mats.mat_red_valve)
	# Сигнальная лампа на стойке сверху щитка
	add_cyl(inter, Vector3(-0.04, 0.41, 0), 0.03, 0.035, 0.06, mats.mat_steel_rib)
	var lamp := add_sphere(inter, Vector3(-0.04, 0.47, 0), 0.06, mats.mat_green_glow)
	return lamp


# 13. Ремонтный верстак со стальными тисками и инструментами (тиски плотно на столешнице Y=0.99!)
static func build_workbench_vise(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	# Стол-верстак
	add_box(parent, pos + Vector3(0, 0.94, 0), Vector3(1.25, 0.1, 3.1), mats.mat_wood, true)
	for lx in [-0.52, 0.52]:
		for lz in [-1.4, 1.4]:
			add_box(parent, pos + Vector3(lx, 0.46, lz), Vector3(0.1, 0.92, 0.1), mats.mat_steel_rib, true)
	add_box(parent, pos + Vector3(0, 0.25, 0), Vector3(1.1, 0.06, 2.85), mats.mat_armor_mid, false)
	# Интерактивные чугунные тиски + инструменты (основание точно на Y = 0.99!)
	var inter := make_interactable(parent, pos + Vector3(-0.22, 1.13, 0), Vector3(0.85, 0.38, 1.4), action_id, "Ремонтный верстак и тиски", "[E/ЛКМ] Скрафтить запчасть (2 лома -> 1 запч.)")
	add_box(inter, Vector3(0, -0.05, 0), Vector3(0.32, 0.18, 0.26), mats.mat_armor_mid)
	add_box(inter, Vector3(-0.14, 0.05, 0), Vector3(0.08, 0.16, 0.24), mats.mat_steel_rib)
	add_box(inter, Vector3(0.1, 0.05, 0), Vector3(0.08, 0.16, 0.24), mats.mat_steel_rib)
	add_cyl(inter, Vector3(-0.24, -0.03, 0), 0.018, 0.018, 0.28, mats.mat_brass, Vector3(90, 0, 0))
	add_cyl(inter, Vector3(0.05, -0.12, 0.48), 0.14, 0.14, 0.04, mats.mat_brass)
	add_box(inter, Vector3(-0.08, -0.125, -0.45), Vector3(0.38, 0.025, 0.06), mats.mat_steel_rib).rotation_degrees.y = 25.0


# 14. Паровой двигатель, динамо-машина и маслёнка (все детали жёстко скреплены без висения!)
static func build_steam_engine_oiler(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	# Фундаментная рама двигателя на полу (X = -2.50..-1.00, Y = 0..0.90)
	add_box(parent, pos + Vector3(-0.4, 0.45, 0), Vector3(1.5, 0.9, 4.6), mats.mat_armor_mid, true)
	add_cyl(parent, pos + Vector3(-0.4, 1.25, -0.9), 0.56, 0.56, 2.2, mats.mat_boiler_soot, Vector3(90, 0, 0))
	add_cyl(parent, pos + Vector3(-0.4, 1.25, 1.15), 0.48, 0.48, 1.6, mats.mat_copper, Vector3(90, 0, 0))
	# Вал и опора маховика (жёстко соединяют маховик с двигателем!)
	add_cyl(parent, pos + Vector3(-0.02, 1.2, 0.2), 0.1, 0.1, 0.85, mats.mat_steel_rib, Vector3(0, 0, 90))
	add_cyl(parent, pos + Vector3(0.32, 1.2, 0.2), 0.62, 0.62, 0.14, mats.mat_steel_rib, Vector3(0, 0, 90))
	# Интерактивная латунная маслёнка — стоит плотно на раме двигателя (Y=0.90) с трубкой в цилиндр!
	var inter := make_interactable(parent, pos + Vector3(0.18, 1.02, -1.35), Vector3(0.42, 0.45, 0.45), action_id, "Маслёнка парового двигателя и динамо", "[E/ЛКМ] Смазать узлы (100%)")
	add_cyl(inter, Vector3(0, 0, 0), 0.11, 0.13, 0.24, mats.mat_brass)
	add_cyl(inter, Vector3(0, 0.18, 0), 0.025, 0.07, 0.16, mats.mat_brass)
	add_cyl(inter, Vector3(-0.18, 0.04, 0), 0.024, 0.024, 0.36, mats.mat_copper, Vector3(0, 0, 90))


# 15. Фланцевый узел паровой магистрали (чистый Т-образный тройник со спицевым вентилем, без пересечения с маховиком!)
static func build_pipe_repair_joint(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> MeshInstance3D:
	# Вертикальный стояк от пола до узла и горизонтальный ввод в динамо-двигатель
	add_cyl(parent, Vector3(pos.x - 0.06, pos.y * 0.5, pos.z), 0.075, 0.075, pos.y, mats.mat_copper)
	add_cyl(parent, Vector3(pos.x - 0.06, 0.04, pos.z), 0.17, 0.19, 0.08, mats.mat_steel_rib)
	add_cyl(parent, Vector3(pos.x - 0.42, pos.y, pos.z), 0.085, 0.085, 0.78, mats.mat_copper, Vector3(0, 0, 90))
	var inter := make_interactable(parent, pos, Vector3(0.46, 0.68, 0.68), action_id, "Узел паровой магистрали", "[E/ЛКМ] Затянуть прорыв пара (1 запчасть)")
	# Латунный корпус-тройник и два болтовых фланца
	add_cyl(inter, Vector3(-0.06, 0, 0), 0.13, 0.13, 0.44, mats.mat_brass, Vector3(90, 0, 0))
	add_cyl(inter, Vector3(-0.06, 0, -0.22), 0.18, 0.18, 0.06, mats.mat_steel_rib, Vector3(90, 0, 0))
	add_cyl(inter, Vector3(-0.06, 0, 0.22), 0.18, 0.18, 0.06, mats.mat_steel_rib, Vector3(90, 0, 0))
	# Полноценный красный вентиль со ступицей и 4 спицами
	add_cyl(inter, Vector3(0.06, 0, 0), 0.028, 0.032, 0.22, mats.mat_steel_rib, Vector3(0, 0, 90))
	var wheel := Node3D.new()
	wheel.position = Vector3(0.17, 0, 0)
	wheel.rotation_degrees = Vector3(0, 0, -90)
	inter.add_child(wheel)
	var rim := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.14
	tor.outer_radius = 0.18
	rim.mesh = tor
	rim.material_override = mats.mat_red_valve
	wheel.add_child(rim)
	add_cyl(wheel, Vector3.ZERO, 0.04, 0.04, 0.06, mats.mat_armor_mid)
	for ang in [0.0, 90.0]:
		add_box(wheel, Vector3.ZERO, Vector3(0.32, 0.028, 0.028), mats.mat_red_valve).rotation_degrees.y = ang
	# Стойка под сигнальную лампу сверху узла
	add_cyl(inter, Vector3(-0.06, 0.22, 0), 0.025, 0.03, 0.22, mats.mat_steel_rib)
	return add_sphere(inter, Vector3(-0.06, 0.36, 0), 0.055, mats.mat_green_glow)


# 16. Сварочный пост брони на левой бронестене (баллон стоит прямо на полу Y=0!)
static func build_armor_weld_station(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> MeshInstance3D:
	# Газовый баллон сварки стоит прочно на полу прямо у стены!
	add_cyl(parent, Vector3(pos.x + 0.22, 0.46, pos.z + 0.52), 0.12, 0.12, 0.92, mats.mat_water_tank)
	add_cyl(parent, Vector3(pos.x + 0.22, 0.98, pos.z + 0.52), 0.04, 0.09, 0.14, mats.mat_brass)
	add_box(parent, Vector3(pos.x + 0.08, 0.52, pos.z + 0.52), Vector3(0.28, 0.05, 0.06), mats.mat_steel_rib) # Хомут к стене
	var inter := make_interactable(parent, pos, Vector3(0.45, 0.85, 0.85), action_id, "Сварочный пост брони", "[E/ЛКМ] Заварить пробоину (1 запчасть)")
	add_box(inter, Vector3(-0.04, 0, 0), Vector3(0.08, 0.68, 0.68), mats.mat_steel_rib)
	add_box(inter, Vector3(0.0, 0.44, 0), Vector3(0.12, 0.04, 0.08), mats.mat_steel_rib)
	return add_sphere(inter, Vector3(0.04, 0.49, 0), 0.06, mats.mat_green_glow)


# 17. Откидная койка с матрасом, подушкой и одеялом
static func build_bunk_bed(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	var inter := make_interactable(parent, pos, Vector3(1.38, 0.72, 2.35), action_id, "Койка машиниста", "[E/ЛКМ] Передохнуть (+100% сил, +дух)")
	# Стальной каркас и ножки
	add_box(inter, Vector3(0, -0.14, 0), Vector3(1.32, 0.08, 2.28), mats.mat_steel_rib, true)
	for lx in [-0.58, 0.58]:
		for lz in [-1.05, 1.05]:
			add_box(inter, Vector3(lx, -0.35, lz), Vector3(0.07, 0.42, 0.07), mats.mat_steel_rib)
	# Матрас, одеяло и подушка
	add_box(inter, Vector3(0, -0.02, 0), Vector3(1.22, 0.18, 2.16), mats.mat_fabric_dark)
	add_box(inter, Vector3(0, 0.09, 0.25), Vector3(1.24, 0.06, 1.48), mats.mat_crate)
	add_box(inter, Vector3(0, 0.12, -0.78), Vector3(0.76, 0.12, 0.42), mats.mat_medkit_white)


# 18. Печка-буржуйка с дымоходом, горящим зольником и медным чайником (стоит ровно на полу Y=0!)
static func build_stove_kettle(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	# Корпус буржуйки (низ ровно на Y=0, верх Y=0.96) и дымоход до потолка
	add_cyl(parent, pos + Vector3(0, 0.48, 0), 0.36, 0.38, 0.96, mats.mat_boiler_soot)
	add_cyl(parent, pos + Vector3(0, 2.18, -0.12), 0.09, 0.09, 2.5, mats.mat_steel_rib)
	add_box(parent, pos + Vector3(0.35, 0.42, 0), Vector3(0.05, 0.22, 0.28), mats.mat_fire_embers)
	# Интерактивный медный чайник стоит плотно на верху печки (Y=0.96)
	var inter := make_interactable(parent, pos + Vector3(0, 1.11, 0), Vector3(0.45, 0.36, 0.45), action_id, "Печка с чайником и консервами", "[E/ЛКМ] Подкрепиться (+тепло, +силы)")
	add_cyl(inter, Vector3(0, -0.04, 0), 0.14, 0.17, 0.22, mats.mat_copper)
	add_cyl(inter, Vector3(0, 0.09, 0), 0.09, 0.14, 0.06, mats.mat_brass)
	add_cyl(inter, Vector3(0.17, 0.0, 0), 0.02, 0.035, 0.16, mats.mat_copper, Vector3(0, 0, -55))
	add_box(inter, Vector3(0, 0.16, 0), Vector3(0.02, 0.02, 0.28), mats.mat_steel_rib)
	add_cyl(inter, Vector3(0.18, -0.1, 0.22), 0.05, 0.045, 0.1, mats.mat_medkit_white)


# 19. Аптечка с красным крестом
static func build_medkit(parent: Node3D, pos: Vector3, rot_deg: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	var inter := make_interactable(parent, pos, Vector3(0.24, 0.52, 0.52), action_id, "Аптечка первой помощи", "[E/ЛКМ] Восстановить здоровье (100%)", "", rot_deg)
	add_box(inter, Vector3(0, 0, 0), Vector3(0.16, 0.44, 0.44), mats.mat_medkit_white)
	add_box(inter, Vector3(0.088, 0, 0), Vector3(0.014, 0.26, 0.075), mats.mat_red_valve)
	add_box(inter, Vector3(0.088, 0, 0), Vector3(0.014, 0.075, 0.26), mats.mat_red_valve)


# 20. Штурманский стол длиной 4.2 м — карта, радиостанция И патефон стоят 100% на столешнице Y=0.965!
static func build_route_map_table(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	add_box(parent, pos + Vector3(0, 0.92, 0), Vector3(1.38, 0.09, 4.2), mats.mat_wood, true)
	for lx in [-0.58, 0.58]:
		for lz in [-1.95, 0.0, 1.95]:
			add_box(parent, pos + Vector3(lx, 0.44, lz), Vector3(0.1, 0.88, 0.1), mats.mat_steel_rib, true)
	# Развёрнутая карта маршрута (плотно на столешнице Y=0.965!)
	var inter := make_interactable(parent, pos + Vector3(-0.08, 0.995, -0.25), Vector3(0.95, 0.14, 1.45), action_id, "Штурманская карта маршрута", "[E/ЛКМ] Сверить дистанцию и запасы")
	add_box(inter, Vector3(0, -0.022, 0), Vector3(0.86, 0.016, 1.28), mats.mat_route_map)
	add_box(inter, Vector3(0.18, -0.008, 0.22), Vector3(0.05, 0.012, 0.46), mats.mat_brass).rotation_degrees.y = 18.0
	add_cyl(inter, Vector3(-0.26, 0.0, -0.42), 0.05, 0.05, 0.04, mats.mat_brass)
	# Настольная лампа штурмана (основание плотно на Y=0.965)
	add_cyl(parent, pos + Vector3(0.42, 0.995, -0.95), 0.09, 0.12, 0.06, mats.mat_brass)
	add_cyl(parent, pos + Vector3(0.42, 1.22, -0.95), 0.02, 0.02, 0.42, mats.mat_brass)
	add_cyl(parent, pos + Vector3(0.32, 1.42, -0.95), 0.06, 0.16, 0.14, mats.mat_green_glow)


# 21. Дизельпанк-радиостанция со шкалой частот и ручками настройки
static func build_radio_transceiver(parent: Node3D, pos: Vector3, rot_deg: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	var inter := make_interactable(parent, pos, Vector3(0.68, 0.58, 0.88), action_id, "Дальняя радиостанция", "[E/ЛКМ] Принять радиосводку", "", rot_deg)
	add_box(inter, Vector3(0, 0, 0), Vector3(0.56, 0.48, 0.78), mats.mat_armor_mid)
	add_box(inter, Vector3(-0.285, 0.1, 0), Vector3(0.02, 0.11, 0.56), mats.mat_amber_glow)
	for kz in [-0.22, 0.0, 0.22]:
		add_cyl(inter, Vector3(-0.3, -0.1, kz), 0.045, 0.045, 0.05, mats.mat_brass, Vector3(0, 0, 90))
	add_box(inter, Vector3(0, 0.25, 0), Vector3(0.32, 0.03, 0.48), mats.mat_steel_rib)


# 22. Патефон с пластинкой и латунной трубой (стоит плотно на столешнице!)
static func build_gramophone(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> MeshInstance3D:
	var inter := make_interactable(parent, pos, Vector3(0.52, 0.65, 0.52), action_id, "Патефон / Радиоприёмник", "[E/ЛКМ] Вкл / Выкл (+боевой дух)")
	add_box(inter, Vector3(0, -0.14, 0), Vector3(0.42, 0.2, 0.42), mats.mat_wood)
	add_cyl(inter, Vector3(0, -0.02, 0), 0.16, 0.16, 0.02, mats.mat_coal)
	add_cyl(inter, Vector3(0.14, 0.1, 0.1), 0.03, 0.02, 0.24, mats.mat_brass)
	add_cyl(inter, Vector3(-0.02, 0.28, 0.04), 0.19, 0.035, 0.38, mats.mat_brass, Vector3(0, 0, 62))
	return add_sphere(inter, Vector3(-0.18, -0.02, -0.16), 0.035, mats.mat_off_lamp)


# 23. Гигантский клёпаный водяной бак (плотно на полу Y=0, вентиль на трубе из бака!)
static func build_water_tank(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	add_cyl(parent, pos + Vector3(0, 1.325, 0), 0.85, 0.85, 2.65, mats.mat_water_tank)
	for by in [0.45, 1.35, 2.25]:
		add_cyl(parent, pos + Vector3(0, by, 0), 0.89, 0.89, 0.09, mats.mat_steel_rib)
	add_cyl(parent, pos + Vector3(0.84, 1.2, 0), 0.06, 0.06, 0.24, mats.mat_copper, Vector3(0, 0, 90))
	build_handwheel(parent, pos + Vector3(0.92, 1.2, 0), 0.22, Vector3(0, 0, -90), mats.mat_blue_valve, mats, action_id, "Магистраль водяного бака", "[E/ЛКМ] Проверить резерв воды")


# 24. Стеллаж с ящиками и запчастями
static func build_supply_shelves(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	for sy in [0.15, 0.95, 1.75]:
		add_box(parent, pos + Vector3(0, sy, 0), Vector3(1.18, 0.08, 4.6), mats.mat_steel_rib, sy == 0.15)
	for lz in [-2.2, 0.0, 2.2]:
		add_box(parent, pos + Vector3(-0.55, 1.05, lz), Vector3(0.08, 2.1, 0.08), mats.mat_steel_rib)
		add_box(parent, pos + Vector3(0.55, 1.05, lz), Vector3(0.08, 2.1, 0.08), mats.mat_steel_rib)
	# Ящики и связки труб на полках
	add_box(parent, pos + Vector3(0, 0.52, -1.3), Vector3(0.85, 0.62, 1.15), mats.mat_crate, true)
	add_box(parent, pos + Vector3(0, 0.52, 1.25), Vector3(0.85, 0.62, 1.2), mats.mat_crate, true)
	add_box(parent, pos + Vector3(0, 1.32, 1.1), Vector3(0.75, 0.58, 0.95), mats.mat_crate)
	add_cyl(parent, pos + Vector3(0, 1.12, -1.2), 0.08, 0.08, 1.6, mats.mat_copper, Vector3(90, 0, 0))
	add_cyl(parent, pos + Vector3(0.18, 1.12, -1.2), 0.08, 0.08, 1.6, mats.mat_steel_rib, Vector3(90, 0, 0))
	var inter := make_interactable(parent, pos + Vector3(-0.35, 1.25, 0.0), Vector3(0.75, 0.95, 2.2), action_id, "Стеллаж запчастей и лома", "[E/ЛКМ] Взять +4 металлолома для верстака")
	add_box(inter, Vector3(0.2, 0.05, 0), Vector3(0.65, 0.42, 0.85), mats.mat_armor_mid)


# 25. Вешалка снаряжения (противогаз и латунный фонарь)
static func build_gear_rack(parent: Node3D, pos: Vector3, rot_deg: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	var inter := make_interactable(parent, pos, Vector3(0.32, 1.25, 0.85), action_id, "Вешалка снаряжения (противогаз, фонарь)", "[E/ЛКМ] Надеть / Снять", "", rot_deg)
	add_box(inter, Vector3(0.06, 0, 0), Vector3(0.06, 1.05, 0.78), mats.mat_wood)
	# Фильтр и маска противогаза
	add_cyl(inter, Vector3(-0.08, 0.14, -0.18), 0.09, 0.09, 0.22, mats.mat_fabric_dark)
	add_cyl(inter, Vector3(-0.08, -0.05, -0.18), 0.06, 0.06, 0.14, mats.mat_steel_rib)
	# Латунный железнодорожный фонарь
	add_cyl(inter, Vector3(-0.08, 0.06, 0.2), 0.075, 0.085, 0.16, mats.mat_amber_glow)
	add_cyl(inter, Vector3(-0.08, 0.17, 0.2), 0.09, 0.09, 0.05, mats.mat_brass)
	add_cyl(inter, Vector3(-0.08, -0.04, 0.2), 0.09, 0.09, 0.05, mats.mat_brass)


# 26. Тяжёлая герметичная бронедверь шлюза с задрайкой-штурвалом
static func build_airlock_door(parent: Node3D, pos: Vector3, mats: ProceduralMaterials, action_id: String) -> void:
	var inter := make_interactable(parent, pos, Vector3(1.55, 2.4, 0.34), action_id, "Бронированный шлюз выхода", "[E/ЛКМ] Вылазка на остановке (дозаправка)")
	# Рама и полотно двери
	add_box(inter, Vector3(0, 0, 0.04), Vector3(1.52, 2.38, 0.16), mats.mat_steel_rib, true)
	add_box(inter, Vector3(0, 0, -0.04), Vector3(1.26, 2.14, 0.12), mats.mat_armor_mid)
	# Колесо-задрайка в центре двери
	var rim := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.22
	tor.outer_radius = 0.27
	rim.mesh = tor
	rim.material_override = mats.mat_red_valve
	rim.position = Vector3(0, 0.05, -0.16)
	rim.rotation_degrees = Vector3(90, 0, 0)
	inter.add_child(rim)
	for ang in [0.0, 90.0]:
		add_box(inter, Vector3(0, 0.05, -0.16), Vector3(0.48, 0.04, 0.04), mats.mat_red_valve).rotation_degrees.z = ang


# 27. Настоящая вертикальная стальная лестница с круглыми перекладинами и поручнями сверху
static func build_vertical_ladder(parent: Node3D, base_pos: Vector3, height: float, mats: ProceduralMaterials) -> void:
	var root := Node3D.new()
	root.position = base_pos
	parent.add_child(root)
	# Две вертикальные стальные стойки (выступают на 0.75 м выше 2-го яруса как поручни выхода!)
	var rail_h := height + 0.75
	add_cyl(root, Vector3(-0.34, rail_h * 0.5, 0), 0.028, 0.028, rail_h, mats.mat_steel_rib)
	add_cyl(root, Vector3(0.34, rail_h * 0.5, 0), 0.028, 0.028, rail_h, mats.mat_steel_rib)
	# Горизонтальные ступени-перекладины каждые 0.30 м
	var y := 0.30
	while y <= height - 0.1:
		add_cyl(root, Vector3(0, y, 0), 0.02, 0.02, 0.68, mats.mat_brass, Vector3(0, 0, 90))
		y += 0.30
	# Крепёжные кронштейны к задней стойке
	for by in [0.6, 1.8, 3.0]:
		add_box(root, Vector3(-0.34, by, 0.14), Vector3(0.05, 0.06, 0.28), mats.mat_steel_rib)
		add_box(root, Vector3(0.34, by, 0.14), Vector3(0.05, 0.06, 0.28), mats.mat_steel_rib)
