extends RefCounted
class_name ProceduralMaterials

# Разнообразные материалы стен и полов по отсекам (матовая состаренная сталь без жёстких бликов!)
var mat_armor_riveted: StandardMaterial3D      # Отсек 1: Бронерубка (тёмная воронёная броня)
var mat_armor_mid: StandardMaterial3D          # Переборки и корпуса механизмов
var mat_console_panel: StandardMaterial3D      # Приборные панели рубки (оливково-серый крашеный металл)
var mat_boiler_soot: StandardMaterial3D        # Отсек 2: Котельная (закопчённый чугун и сажа)
var mat_workshop_wall: StandardMaterial3D      # Отсек 3: Машинный (индустриальная панель с жёлто-чёрной полосой)
var mat_turret_armor: StandardMaterial3D       # Отсек 4 и Бронекупол: защитная армейская оливково-серая броня
var mat_living_wall: StandardMaterial3D        # Отсек 5: Жилой отсек (тёплая деревянная обшивка + светлый верх)
var mat_cargo_wall: StandardMaterial3D         # Отсек 6: Склад-тендер (гофрированный грузовой металл)
var mat_ceiling_dark: StandardMaterial3D       # Матовый тёмный потолок (не даёт бликов от ламп!)

var mat_steel_rib: StandardMaterial3D
var mat_floor_grate: StandardMaterial3D        # Решётчатый пол (рубка, переходы, боевой пост)
var mat_floor_soot: StandardMaterial3D         # Закопчённый пол котельной и машинного отсека
var mat_floor_wood: StandardMaterial3D         # Дощатый пол жилого отсека
var mat_floor_cargo: StandardMaterial3D        # Потёртый стальной грузовой пол склада

var mat_copper: StandardMaterial3D
var mat_brass: StandardMaterial3D
var mat_red_valve: StandardMaterial3D
var mat_blue_valve: StandardMaterial3D
var mat_coal: StandardMaterial3D
var mat_wood: StandardMaterial3D
var mat_crate: StandardMaterial3D
var mat_water_tank: StandardMaterial3D
var mat_fabric_dark: StandardMaterial3D
var mat_medkit_white: StandardMaterial3D

var mat_fire_embers: StandardMaterial3D
var mat_lamp_warm: StandardMaterial3D
var mat_green_glow: StandardMaterial3D
var mat_amber_glow: StandardMaterial3D
var mat_red_glow: StandardMaterial3D
var mat_blue_glow: StandardMaterial3D
var mat_off_lamp: StandardMaterial3D

var mat_gauge_face: StandardMaterial3D
var mat_gauge_pressure: StandardMaterial3D
var mat_gauge_speed: StandardMaterial3D
var mat_gauge_voltage: StandardMaterial3D
var mat_crt_screen: StandardMaterial3D
var mat_route_map: StandardMaterial3D
var mat_paper_orders: StandardMaterial3D


func _init() -> void:
	var cab_alb := _load_tex("res://assets/textures/cab_interior/cab_wall_albedo.png")
	var cab_nrm := _load_tex("res://assets/textures/cab_interior/cab_wall_normal.png")
	var cab_rgh := _load_tex("res://assets/textures/cab_interior/cab_wall_roughness.png")
	var gun_alb := _load_tex("res://assets/textures/kitbash_rivets_plaques/gunmetal_albedo.png")
	var gun_nrm := _load_tex("res://assets/textures/kitbash_rivets_plaques/gunmetal_normal.png")
	var brs_alb := _load_tex("res://assets/textures/kitbash_rivets_plaques/brass_albedo.png")
	var brs_nrm := _load_tex("res://assets/textures/kitbash_rivets_plaques/brass_normal.png")

	var armor_tex := _gen_riveted_steel_tex(256, Color(0.15, 0.16, 0.18), Color(0.08, 0.085, 0.095))
	var boiler_tex := _gen_riveted_steel_tex(256, Color(0.11, 0.10, 0.095), Color(0.05, 0.045, 0.045))
	var turret_tex := _gen_riveted_steel_tex(256, Color(0.18, 0.20, 0.16), Color(0.09, 0.10, 0.08))
	var workshop_tex := _gen_workshop_wall_tex(256)
	var living_tex := _gen_living_wall_tex(256)
	var cargo_tex := _gen_corrugated_steel_tex(256)

	var floor_tex := _gen_floor_grate_tex(256)
	var floor_wood_tex := _gen_wood_plank_floor_tex(256)
	var wood_tex := _gen_wood_tex(128)
	var ember_tex := _gen_embers_tex(128)
	var gauge_tex := _gen_gauge_dial_tex(128)
	var crt_tex := _gen_crt_tracks_tex(256, 128)
	var map_tex := _gen_route_map_tex(256)
	var paper_tex := _gen_paper_orders_tex(128)

	# Стены старой рубки: уникальная 1024x1024 PBR-текстура со швами, ржавчиной, потёками и неровностями (без однообразной плитки!)
	if cab_alb != null:
		mat_armor_riveted = _make_soft_pbr(cab_alb, cab_nrm, Color(1.05, 1.03, 1.0), 0.34, 0.92, 0.24, Vector3(0.32, 0.30, 0.32), true)
		if cab_rgh != null:
			mat_armor_riveted.roughness_texture = cab_rgh
		if cab_nrm != null:
			mat_armor_riveted.normal_scale = 1.15
	elif gun_alb != null:
		mat_armor_riveted = _make_soft_pbr(gun_alb, gun_nrm, Color(0.78, 0.80, 0.85), 0.34, 0.84, 0.25, Vector3(0.45, 0.45, 0.45), true)
	else:
		mat_armor_riveted = _make_soft_pbr(armor_tex, null, Color.WHITE, 0.32, 0.84, 0.24, Vector3(2.2, 1.8, 2.2), true)

	if gun_alb != null:
		mat_armor_mid = _make_soft_pbr(gun_alb, gun_nrm, Color(0.95, 0.98, 1.02), 0.32, 0.80, 0.28, Vector3(0.55, 0.55, 0.55), true)
		mat_steel_rib = _make_soft_pbr(gun_alb, gun_nrm, Color(0.64, 0.66, 0.70), 0.42, 0.76, 0.30, Vector3(0.75, 0.75, 0.75), true)
		mat_ceiling_dark = _make_soft_pbr(gun_alb, gun_nrm, Color(0.55, 0.57, 0.60), 0.20, 0.92, 0.14, Vector3(0.5, 0.5, 0.5), true)
	else:
		mat_armor_mid = _make_soft_pbr(armor_tex, null, Color(1.15, 1.15, 1.15), 0.30, 0.80, 0.26, Vector3(1.5, 1.5, 1.5), true)
		mat_steel_rib = _make_mat(Color(0.17, 0.18, 0.2), 0.42, 0.76, 0.28)
		mat_ceiling_dark = _make_mat(Color(0.11, 0.12, 0.13), 0.18, 0.92, 0.14)

	# Отдельные уникальные материалы для каждого отсека!
	mat_console_panel = _make_soft_pbr(gun_alb if gun_alb != null else armor_tex, gun_nrm, Color(0.68, 0.76, 0.68), 0.28, 0.82, 0.25, Vector3(0.7, 0.7, 0.7), true)
	mat_boiler_soot = _make_soft_pbr(boiler_tex, gun_nrm, Color(0.95, 0.88, 0.82), 0.26, 0.88, 0.20, Vector3(1.8, 1.5, 1.8), true)
	mat_workshop_wall = _make_soft_pbr(workshop_tex, gun_nrm, Color.WHITE, 0.20, 0.85, 0.22, Vector3(0.45, 0.30, 0.45), true)
	mat_turret_armor = _make_soft_pbr(turret_tex, gun_nrm, Color(0.96, 1.0, 0.92), 0.30, 0.84, 0.24, Vector3(1.8, 1.5, 1.8), true)
	mat_living_wall = _make_soft_pbr(living_tex, null, Color.WHITE, 0.06, 0.88, 0.16, Vector3(0.45, 0.30, 0.45), true)
	mat_cargo_wall = _make_soft_pbr(cargo_tex, gun_nrm, Color(0.92, 0.94, 0.96), 0.34, 0.84, 0.24, Vector3(1.4, 1.2, 1.4), true)

	# Разнообразные полы по отсекам
	mat_floor_grate = _make_soft_pbr(floor_tex, gun_nrm, Color.WHITE, 0.36, 0.80, 0.24, Vector3(3.0, 1.0, 6.0), true)
	mat_floor_soot = _make_soft_pbr(floor_tex, gun_nrm, Color(0.72, 0.68, 0.64), 0.28, 0.88, 0.18, Vector3(3.0, 1.0, 6.0), true)
	mat_floor_wood = _make_soft_pbr(floor_wood_tex, null, Color.WHITE, 0.04, 0.88, 0.16, Vector3(1.8, 1.0, 3.2), true)
	mat_floor_cargo = _make_soft_pbr(gun_alb if gun_alb != null else floor_tex, gun_nrm, Color(0.65, 0.66, 0.64), 0.30, 0.86, 0.20, Vector3(0.8, 0.8, 0.8), true)

	# Мягкая сатиновая латунь и медь (без ослепляющих пятен)
	if brs_alb != null:
		mat_brass = _make_soft_pbr(brs_alb, brs_nrm, Color(0.98, 0.90, 0.76), 0.62, 0.56, 0.36, Vector3(0.8, 0.8, 0.8), true)
		mat_copper = _make_soft_pbr(brs_alb, brs_nrm, Color(0.90, 0.48, 0.32), 0.60, 0.58, 0.34, Vector3(0.8, 0.8, 0.8), true)
	else:
		mat_copper = _make_mat(Color(0.56, 0.30, 0.18), 0.58, 0.58, 0.32)
		mat_brass = _make_mat(Color(0.70, 0.55, 0.24), 0.60, 0.54, 0.34)

	mat_red_valve = _make_mat(Color(0.58, 0.12, 0.10), 0.22, 0.68, 0.28)
	mat_blue_valve = _make_mat(Color(0.14, 0.36, 0.58), 0.24, 0.66, 0.28)
	mat_coal = _make_mat(Color(0.05, 0.05, 0.06), 0.10, 0.88, 0.18)
	mat_wood = _make_soft_pbr(wood_tex, null, Color.WHITE, 0.04, 0.88, 0.16, Vector3(1.5, 1.5, 1.5), true)
	mat_crate = _make_soft_pbr(wood_tex, null, Color(0.80, 0.76, 0.62), 0.04, 0.90, 0.14, Vector3(1.0, 1.0, 1.0), false)
	mat_water_tank = _make_soft_pbr(gun_alb if gun_alb != null else armor_tex, gun_nrm, Color(0.54, 0.70, 0.80), 0.35, 0.78, 0.25, Vector3(0.7, 0.7, 0.7), true)
	mat_fabric_dark = _make_mat(Color(0.22, 0.25, 0.20), 0.0, 0.96, 0.08)
	mat_medkit_white = _make_mat(Color(0.82, 0.81, 0.76), 0.08, 0.72, 0.20)

	mat_fire_embers = StandardMaterial3D.new()
	mat_fire_embers.albedo_texture = ember_tex
	mat_fire_embers.emission_enabled = true
	mat_fire_embers.emission_texture = ember_tex
	mat_fire_embers.emission_energy_multiplier = 3.2
	mat_fire_embers.roughness = 0.92

	mat_lamp_warm = _make_emissive(Color(1.0, 0.82, 0.48), 2.1)
	mat_green_glow = _make_emissive(Color(0.16, 0.92, 0.34), 2.0)
	mat_amber_glow = _make_emissive(Color(1.0, 0.68, 0.14), 2.0)
	mat_red_glow = _make_emissive(Color(1.0, 0.16, 0.12), 2.2)
	mat_blue_glow = _make_emissive(Color(0.24, 0.68, 1.0), 2.0)
	mat_off_lamp = _make_mat(Color(0.14, 0.14, 0.15), 0.18, 0.55, 0.20)

	var g_pres := _load_tex("res://assets/textures/gauges/gauge_pressure.png")
	var g_spd := _load_tex("res://assets/textures/gauges/gauge_speed.png")
	var g_volt := _load_tex("res://assets/textures/gauges/gauge_voltage.png")

	mat_gauge_pressure = _make_dial_mat(g_pres if g_pres != null else gauge_tex)
	mat_gauge_speed = _make_dial_mat(g_spd if g_spd != null else gauge_tex)
	mat_gauge_voltage = _make_dial_mat(g_volt if g_volt != null else gauge_tex)
	mat_gauge_face = mat_gauge_pressure

	mat_crt_screen = StandardMaterial3D.new()
	mat_crt_screen.albedo_texture = crt_tex
	mat_crt_screen.emission_enabled = true
	mat_crt_screen.emission_texture = crt_tex
	mat_crt_screen.emission_energy_multiplier = 1.25
	mat_crt_screen.roughness = 0.32

	mat_route_map = StandardMaterial3D.new()
	mat_route_map.albedo_texture = map_tex
	mat_route_map.roughness = 0.88
	mat_route_map.metallic_specular = 0.12

	mat_paper_orders = StandardMaterial3D.new()
	mat_paper_orders.albedo_texture = paper_tex
	mat_paper_orders.roughness = 0.90
	mat_paper_orders.metallic_specular = 0.10


func _make_dial_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.42
	m.roughness = 0.32
	m.metallic_specular = 0.22
	return m


func _make_mat(col: Color, metal: float, rough: float, spec: float = 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.metallic_specular = spec
	return m


func _make_emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.38
	return m


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is Texture2D:
			return res
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _make_soft_pbr(alb: Texture2D, nrm: Texture2D, tint: Color, metal_val: float, rough_val: float, spec_val: float, uv_scale: Vector3, triplanar: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = alb
	m.albedo_color = tint
	m.metallic = metal_val
	m.roughness = rough_val
	m.metallic_specular = spec_val
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.72
	m.uv1_scale = uv_scale
	m.uv1_triplanar = triplanar
	return m


# --- Клёпаная сталь ---
func _gen_riveted_steel_tex(sz: int, base_col: Color, seam_col: Color) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1918
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.02, 0.02)
			var rust_wave := sin(float(x) * 0.09 + sin(float(y) * 0.04) * 2.0) * 0.5 + 0.5
			var rust_amt := clampf((rust_wave - 0.74) * 0.55, 0.0, 0.18)
			var c := Color(
				clampf(base_col.r + n + rust_amt * 0.25, 0.0, 1.0),
				clampf(base_col.g + n + rust_amt * 0.10, 0.0, 1.0),
				clampf(base_col.b + n - rust_amt * 0.03, 0.0, 1.0),
				1.0
			)
			var lx := x % 128
			var ly := y % 128
			if lx < 3 or ly < 3:
				c = seam_col
			elif lx == 3 or ly == 3:
				c = c.lightened(0.14)
			img.set_pixel(x, y, c)
	var rivet_col := base_col.lightened(0.28)
	var rivet_shadow := seam_col.darkened(0.25)
	for py in [0, 128]:
		for px in [0, 128]:
			for step in range(12, 120, 18):
				_draw_rivet(img, px + step, py + 9, rivet_col, rivet_shadow)
				_draw_rivet(img, px + step, py + 119, rivet_col, rivet_shadow)
				_draw_rivet(img, px + 9, py + step, rivet_col, rivet_shadow)
				_draw_rivet(img, px + 119, py + step, rivet_col, rivet_shadow)
	return ImageTexture.create_from_image(img)


func _draw_rivet(img: Image, cx: int, cy: int, hi: Color, lo: Color) -> void:
	var sz := img.get_width()
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if dx * dx + dy * dy <= 9:
				img.set_pixel((cx + dx + sz) % sz, (cy + dy + sz) % sz, hi if (dx + dy) <= 0 else lo)


# --- Стена машинно-ремонтного отсека: серо-зелёная заводская краска снизу + сигнальная полоса + тёмная сталь сверху ---
func _gen_workshop_wall_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.02, 0.02)
			var c: Color
			if y > 142:
				# Нижняя индустриальная панель (тёмно-зелёная заводская эмаль)
				c = Color(0.14 + n, 0.20 + n, 0.16 + n, 1.0)
			elif y >= 126 and y <= 142:
				# Жёлто-чёрная диагональная полоса безопасности!
				var stripe := ((x + y) / 14) % 2
				c = Color(0.68 + n, 0.52 + n, 0.10 + n, 1.0) if stripe == 0 else Color(0.08, 0.08, 0.08, 1.0)
			else:
				# Верхняя потёртая стальная стена
				c = Color(0.22 + n, 0.23 + n, 0.23 + n, 1.0)
			if (x % 128) < 2:
				c = c.darkened(0.35)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Стена жилого отсека: тёплая деревянная вагонка снизу + светло-бежевая утеплённая обшивка сверху ---
func _gen_living_wall_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.015, 0.015)
			var c: Color
			if y > 136:
				# Деревянная вертикальная обшивка-вагонка
				var grain := sin(float(x) * 0.35 + sin(float(y) * 0.05) * 2.0) * 0.025
				var seam := -0.09 if (x % 24) < 2 else 0.0
				c = Color(
					clampf(0.32 + grain + seam + n, 0.05, 1.0),
					clampf(0.21 + grain * 0.7 + seam + n, 0.04, 1.0),
					clampf(0.13 + grain * 0.5 + seam + n, 0.02, 1.0),
					1.0
				)
			elif y >= 128 and y <= 136:
				# Тёмная деревянная рейка-молдинг
				c = Color(0.18 + n, 0.11 + n, 0.07 + n, 1.0)
			else:
				# Утеплённые светло-бежевые панели купе
				c = Color(0.46 + n, 0.43 + n, 0.36 + n, 1.0)
				if (x % 128) < 2:
					c = c.darkened(0.22)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Гофрированная грузовая сталь для склада-тендера ---
func _gen_corrugated_steel_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.018, 0.018)
			var rib := sin(float(x) * (TAU / 24.0)) * 0.055
			var c := Color(
				clampf(0.18 + rib + n, 0.04, 1.0),
				clampf(0.19 + rib + n, 0.04, 1.0),
				clampf(0.20 + rib + n, 0.04, 1.0),
				1.0
			)
			if (y % 128) < 3:
				c = c.darkened(0.35)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Дощатый тёплый пол жилого отсека ---
func _gen_wood_plank_floor_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	for y in range(sz):
		for x in range(sz):
			var plank_id := x / 32
			var shade := fmod(float(plank_id) * 0.037, 0.07) - 0.035
			var grain := sin(float(y) * 0.25 + float(plank_id) * 1.7) * 0.02 + rng.randf_range(-0.012, 0.012)
			var seam := -0.10 if (x % 32) < 2 or ((y + plank_id * 73) % 128) < 2 else 0.0
			var c := Color(
				clampf(0.26 + shade + grain + seam, 0.04, 1.0),
				clampf(0.18 + shade * 0.8 + grain + seam, 0.03, 1.0),
				clampf(0.11 + shade * 0.6 + grain + seam, 0.02, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Решётчатый стальной пол ---
func _gen_floor_grate_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.018, 0.018)
			var gx := x % 16
			var gy := y % 16
			var is_bar := (gx < 4 or gy < 4)
			var c: Color
			if is_bar:
				c = Color(0.17 + n, 0.18 + n, 0.19 + n, 1.0)
			else:
				c = Color(0.045 + n * 0.5, 0.045 + n * 0.5, 0.05 + n * 0.5, 1.0)
			if (y % 64) < 5 or (x % 128) < 6:
				c = Color(0.14 + n, 0.14 + n, 0.15 + n, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _gen_wood_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var grain := sin(float(y) * 0.45 + sin(float(x) * 0.08) * 3.0) * 0.035
			var plank := -0.07 if (y % 32) < 2 else 0.0
			var c := Color(
				clampf(0.30 + grain + plank, 0.05, 1.0),
				clampf(0.20 + grain * 0.7 + plank, 0.04, 1.0),
				clampf(0.12 + grain * 0.5 + plank, 0.02, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _gen_embers_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for y in range(sz):
		for x in range(sz):
			var v := sin(float(x) * 0.16) * cos(float(y) * 0.16) + sin(float(x + y) * 0.27) * 0.5 + rng.randf_range(-0.3, 0.3)
			var heat := clampf((v + 1.2) * 0.48, 0.0, 1.0)
			var c: Color
			if heat > 0.72:
				c = Color(1.0, 0.88, 0.48, 1.0)
			elif heat > 0.38:
				c = Color(0.95, 0.38, 0.06, 1.0)
			else:
				c = Color(0.18, 0.04, 0.02, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _gen_gauge_dial_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	var r_max := half - 2.0
	for y in range(sz):
		for x in range(sz):
			var dx := float(x) - half
			var dy := float(y) - half
			var r := sqrt(dx * dx + dy * dy)
			if r > r_max:
				img.set_pixel(x, y, Color(0.08, 0.08, 0.09, 1.0))
			elif r > r_max - 5.0:
				img.set_pixel(x, y, Color(0.32, 0.25, 0.12, 1.0))
			else:
				var ang := atan2(dy, dx)
				var c := Color(0.88, 0.80, 0.60, 1.0)
				if r > r_max - 15.0 and r < r_max - 8.0 and ang > -0.25 and ang < 0.85:
					c = Color(0.82, 0.16, 0.12, 1.0)
				if r > r_max - 18.0 and r < r_max - 7.0:
					var deg := fmod(rad_to_deg(ang) + 360.0, 30.0)
					if deg < 3.5 or deg > 26.5:
						c = Color(0.12, 0.1, 0.08, 1.0)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _gen_crt_tracks_tex(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := Color(0.03, 0.11, 0.05, 1.0)
			if (x % 24) == 0 or (y % 24) == 0:
				c = Color(0.06, 0.22, 0.10, 1.0)
			if abs(y - 64) <= 1:
				c = Color(0.28, 0.92, 0.42, 1.0)
			if x > 70 and x < 185:
				var by := int(64.0 - clampf(float(x - 70) * 0.45, 0.0, 32.0))
				if abs(y - by) <= 1:
					c = Color(0.92, 0.68, 0.18, 1.0)
			if x > 115 and x < 230:
				var by2 := int(64.0 + clampf(float(x - 115) * 0.4, 0.0, 30.0))
				if abs(y - by2) <= 1:
					c = Color(0.25, 0.82, 0.38, 1.0)
			for sx in [50, 140, 210]:
				if (x - sx) * (x - sx) + (y - 64) * (y - 64) <= 16:
					c = Color(0.95, 0.80, 0.25, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _gen_route_map_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1941
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.03, 0.03)
			var c := Color(0.76 + n, 0.68 + n, 0.50 + n, 1.0)
			if (x % 32) == 0 or (y % 32) == 0:
				c = c.darkened(0.18)
			if x < 6 or x > sz - 7 or y < 6 or y > sz - 7:
				c = Color(0.28, 0.22, 0.15, 1.0)
			var ry := int(128.0 + sin(float(x) * 0.028) * 48.0)
			if abs(y - ry) <= 2:
				c = Color(0.16, 0.13, 0.11, 1.0)
			var ry2 := int(68.0 + float(x) * 0.42)
			if x > 40 and x < 210 and abs(y - ry2) <= 1:
				c = Color(0.32, 0.26, 0.20, 1.0)
			img.set_pixel(x, y, c)
	for st in [Vector2i(42, 170), Vector2i(118, 122), Vector2i(196, 94), Vector2i(228, 134)]:
		for dy in range(-7, 8):
			for dx in range(-7, 8):
				var d2 := dx * dx + dy * dy
				if d2 <= 49 and d2 >= 16:
					img.set_pixel(clampi(st.x + dx, 0, sz - 1), clampi(st.y + dy, 0, sz - 1), Color(0.78, 0.12, 0.1, 1.0))
	return ImageTexture.create_from_image(img)


func _gen_paper_orders_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var c := Color(0.82, 0.78, 0.66, 1.0)
			if y > 16 and y < sz - 14 and x > 14 and x < sz - 14:
				if (y % 11) < 2 and x < sz - 24:
					c = Color(0.24, 0.22, 0.20, 1.0)
			if y >= 10 and y <= 14 and x > 22 and x < sz - 22:
				c = Color(0.68, 0.14, 0.12, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
