extends RefCounted
class_name ProceduralMaterials

var mat_armor_riveted: StandardMaterial3D
var mat_armor_mid: StandardMaterial3D
var mat_steel_rib: StandardMaterial3D
var mat_floor_grate: StandardMaterial3D
var mat_copper: StandardMaterial3D
var mat_brass: StandardMaterial3D
var mat_red_valve: StandardMaterial3D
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
var mat_crt_screen: StandardMaterial3D
var mat_route_map: StandardMaterial3D
var mat_paper_orders: StandardMaterial3D


func _init() -> void:
	var armor_tex := _gen_riveted_steel_tex(256, Color(0.14, 0.15, 0.17), Color(0.08, 0.085, 0.095))
	var armor_mid_tex := _gen_riveted_steel_tex(256, Color(0.22, 0.24, 0.26), Color(0.12, 0.13, 0.14))
	var floor_tex := _gen_floor_grate_tex(256)
	var wood_tex := _gen_wood_tex(128)
	var ember_tex := _gen_embers_tex(128)
	var gauge_tex := _gen_gauge_dial_tex(128)
	var crt_tex := _gen_crt_tracks_tex(256, 128)
	var map_tex := _gen_route_map_tex(256)
	var paper_tex := _gen_paper_orders_tex(128)

	var gun_alb := _load_tex("res://assets/textures/kitbash_rivets_plaques/gunmetal_albedo.png")
	var gun_nrm := _load_tex("res://assets/textures/kitbash_rivets_plaques/gunmetal_normal.png")
	var gun_met := _load_tex("res://assets/textures/kitbash_rivets_plaques/gunmetal_metallic.png")
	var gun_rgh := _load_tex("res://assets/textures/kitbash_rivets_plaques/gunmetal_roughness.png")

	var brs_alb := _load_tex("res://assets/textures/kitbash_rivets_plaques/brass_albedo.png")
	var brs_nrm := _load_tex("res://assets/textures/kitbash_rivets_plaques/brass_normal.png")
	var brs_met := _load_tex("res://assets/textures/kitbash_rivets_plaques/brass_metallic.png")
	var brs_rgh := _load_tex("res://assets/textures/kitbash_rivets_plaques/brass_roughness.png")

	if gun_alb != null:
		mat_armor_riveted = _make_pbr_mat(gun_alb, gun_nrm, gun_met, gun_rgh, Color(0.86, 0.88, 0.92), 0.85, 0.72, Vector3(0.42, 0.42, 0.42), true)
		mat_armor_mid = _make_pbr_mat(gun_alb, gun_nrm, gun_met, gun_rgh, Color(1.15, 1.18, 1.22), 0.82, 0.65, Vector3(0.55, 0.55, 0.55), true)
		mat_steel_rib = _make_pbr_mat(gun_alb, gun_nrm, gun_met, gun_rgh, Color(0.72, 0.74, 0.78), 0.9, 0.55, Vector3(0.75, 0.75, 0.75), true)
	else:
		mat_armor_riveted = _make_textured_mat(armor_tex, 0.72, 0.62, Vector3(2.2, 1.8, 2.2), true)
		mat_armor_mid = _make_textured_mat(armor_mid_tex, 0.7, 0.56, Vector3(1.5, 1.5, 1.5), true)
		mat_steel_rib = _make_mat(Color(0.17, 0.18, 0.2), 0.82, 0.48)

	mat_floor_grate = _make_textured_mat(floor_tex, 0.68, 0.65, Vector3(3.0, 1.0, 6.0), true)
	if gun_nrm != null:
		mat_floor_grate.normal_enabled = true
		mat_floor_grate.normal_texture = gun_nrm
		mat_floor_grate.normal_scale = 0.65

	if brs_alb != null:
		mat_brass = _make_pbr_mat(brs_alb, brs_nrm, brs_met, brs_rgh, Color(1.05, 0.96, 0.82), 0.92, 0.42, Vector3(0.8, 0.8, 0.8), true)
		mat_copper = _make_pbr_mat(brs_alb, brs_nrm, brs_met, brs_rgh, Color(0.95, 0.52, 0.34), 0.92, 0.44, Vector3(0.8, 0.8, 0.8), true)
	else:
		mat_copper = _make_mat(Color(0.58, 0.31, 0.18), 0.88, 0.34)
		mat_brass = _make_mat(Color(0.72, 0.56, 0.23), 0.88, 0.28)
	mat_red_valve = _make_mat(Color(0.62, 0.11, 0.09), 0.38, 0.48)
	mat_coal = _make_mat(Color(0.045, 0.045, 0.055), 0.22, 0.82)
	mat_wood = _make_textured_mat(wood_tex, 0.05, 0.84, Vector3(1.5, 1.5, 1.5), true)
	mat_crate = _make_textured_mat(wood_tex, 0.08, 0.88, Vector3(1.0, 1.0, 1.0), false)
	mat_crate.albedo_color = Color(0.78, 0.75, 0.62)
	mat_water_tank = _make_textured_mat(armor_mid_tex, 0.65, 0.52, Vector3(1.5, 1.5, 1.5), true)
	mat_water_tank.albedo_color = Color(0.62, 0.78, 0.88)
	mat_fabric_dark = _make_mat(Color(0.22, 0.24, 0.2), 0.0, 0.95)
	mat_medkit_white = _make_mat(Color(0.84, 0.83, 0.78), 0.15, 0.55)

	mat_fire_embers = StandardMaterial3D.new()
	mat_fire_embers.albedo_texture = ember_tex
	mat_fire_embers.emission_enabled = true
	mat_fire_embers.emission_texture = ember_tex
	mat_fire_embers.emission_energy_multiplier = 4.2
	mat_fire_embers.roughness = 0.9

	mat_lamp_warm = _make_emissive(Color(1.0, 0.82, 0.46), 3.6)
	mat_green_glow = _make_emissive(Color(0.15, 0.95, 0.32), 2.8)
	mat_amber_glow = _make_emissive(Color(1.0, 0.68, 0.12), 2.8)
	mat_red_glow = _make_emissive(Color(1.0, 0.14, 0.1), 3.0)
	mat_blue_glow = _make_emissive(Color(0.22, 0.68, 1.0), 2.8)
	mat_off_lamp = _make_mat(Color(0.14, 0.14, 0.15), 0.25, 0.38)

	mat_gauge_face = StandardMaterial3D.new()
	mat_gauge_face.albedo_texture = gauge_tex
	mat_gauge_face.emission_enabled = true
	mat_gauge_face.emission_texture = gauge_tex
	mat_gauge_face.emission_energy_multiplier = 0.85
	mat_gauge_face.roughness = 0.25

	mat_crt_screen = StandardMaterial3D.new()
	mat_crt_screen.albedo_texture = crt_tex
	mat_crt_screen.emission_enabled = true
	mat_crt_screen.emission_texture = crt_tex
	mat_crt_screen.emission_energy_multiplier = 1.65
	mat_crt_screen.roughness = 0.18

	mat_route_map = StandardMaterial3D.new()
	mat_route_map.albedo_texture = map_tex
	mat_route_map.roughness = 0.85

	mat_paper_orders = StandardMaterial3D.new()
	mat_paper_orders.albedo_texture = paper_tex
	mat_paper_orders.roughness = 0.88


func _make_mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _make_emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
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


func _make_pbr_mat(alb: Texture2D, nrm: Texture2D, met: Texture2D, rgh: Texture2D, tint: Color, metal_val: float, rough_val: float, uv_scale: Vector3, triplanar: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = alb
	m.albedo_color = tint
	m.metallic = metal_val
	m.roughness = rough_val
	if met != null:
		m.metallic_texture = met
	if rgh != null:
		m.roughness_texture = rgh
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 1.15
	m.uv1_scale = uv_scale
	m.uv1_triplanar = triplanar
	return m


func _make_textured_mat(tex: ImageTexture, metal: float, rough: float, uv_scale: Vector3, triplanar: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.metallic = metal
	m.roughness = rough
	m.uv1_scale = uv_scale
	m.uv1_triplanar = triplanar
	return m


# --- Процедурная текстура клёпаной потёртой стали со швами и ржавчиной ---
func _gen_riveted_steel_tex(sz: int, base_col: Color, seam_col: Color) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1918

	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.025, 0.025)
			# Лёгкие потёки ржавчины и копоти
			var rust_wave := sin(float(x) * 0.09 + sin(float(y) * 0.04) * 2.0) * 0.5 + 0.5
			var rust_amt := clampf((rust_wave - 0.72) * 0.65, 0.0, 0.22)
			var c := Color(
				clampf(base_col.r + n + rust_amt * 0.28, 0.0, 1.0),
				clampf(base_col.g + n + rust_amt * 0.11, 0.0, 1.0),
				clampf(base_col.b + n - rust_amt * 0.04, 0.0, 1.0),
				1.0
			)
			# Швы бронелистов (сетка 128x128)
			var lx := x % 128
			var ly := y % 128
			if lx < 3 or ly < 3:
				c = seam_col
			elif lx == 3 or ly == 3:
				c = c.lightened(0.18)
			img.set_pixel(x, y, c)

	# Заклёпки вдоль краёв бронелистов
	var rivet_col := base_col.lightened(0.35)
	var rivet_shadow := seam_col.darkened(0.3)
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
			var d2 := dx * dx + dy * dy
			if d2 <= 9:
				var px := (cx + dx + sz) % sz
				var py := (cy + dy + sz) % sz
				img.set_pixel(px, py, hi if (dx + dy) <= 0 else lo)


# --- Процедурная текстура металлического рифлёного и решётчатого пола ---
func _gen_floor_grate_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.02, 0.02)
			var gx := x % 16
			var gy := y % 16
			var is_bar := (gx < 4 or gy < 4)
			var c: Color
			if is_bar:
				c = Color(0.18 + n, 0.19 + n, 0.20 + n, 1.0)
				if gx == 0 or gy == 0:
					c = c.lightened(0.15)
			else:
				# Тёмная глубина под решёткой
				c = Color(0.04 + n * 0.5, 0.04 + n * 0.5, 0.045 + n * 0.5, 1.0)
			# Поперечные балки пола
			if (y % 64) < 5 or (x % 128) < 6:
				c = Color(0.15 + n, 0.15 + n, 0.16 + n, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Дерево для верстака, стола, койки ---
func _gen_wood_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var grain := sin(float(y) * 0.45 + sin(float(x) * 0.08) * 3.0) * 0.04
			var plank := -0.08 if (y % 32) < 2 else 0.0
			var c := Color(
				clampf(0.30 + grain + plank, 0.05, 1.0),
				clampf(0.20 + grain * 0.7 + plank, 0.04, 1.0),
				clampf(0.12 + grain * 0.5 + plank, 0.02, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Раскалённые угли в топке ---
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
				c = Color(1.0, 0.92, 0.52, 1.0)
			elif heat > 0.38:
				c = Color(1.0, 0.42, 0.06, 1.0)
			else:
				c = Color(0.18, 0.04, 0.02, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Циферблат аналогового манометра ---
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
				var ang := atan2(dy, dx) # -PI..PI
				var c := Color(0.92, 0.83, 0.62, 1.0)
				# Красная опасная зона справа внизу
				if r > r_max - 15.0 and r < r_max - 8.0 and ang > -0.25 and ang < 0.85:
					c = Color(0.85, 0.16, 0.12, 1.0)
				# Шкала делений
				if r > r_max - 18.0 and r < r_max - 7.0:
					var deg := fmod(rad_to_deg(ang) + 360.0, 30.0)
					if deg < 3.5 or deg > 26.5:
						c = Color(0.12, 0.1, 0.08, 1.0)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- ЭЛТ-экран со схемой железнодорожных путей ---
func _gen_crt_tracks_tex(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := Color(0.03, 0.11, 0.05, 1.0)
			if (x % 24) == 0 or (y % 24) == 0:
				c = Color(0.06, 0.24, 0.10, 1.0)
			# Главная ветка пути
			if abs(y - 64) <= 1:
				c = Color(0.28, 0.98, 0.42, 1.0)
			# Стрелка-ответвление вверх
			if x > 70 and x < 185:
				var by := int(64.0 - clampf(float(x - 70) * 0.45, 0.0, 32.0))
				if abs(y - by) <= 1:
					c = Color(0.98, 0.72, 0.18, 1.0)
			# Вторая ветка вниз
			if x > 115 and x < 230:
				var by2 := int(64.0 + clampf(float(x - 115) * 0.4, 0.0, 30.0))
				if abs(y - by2) <= 1:
					c = Color(0.25, 0.88, 0.38, 1.0)
			# Светящиеся точки-семафоры
			for sx in [50, 140, 210]:
				if (x - sx) * (x - sx) + (y - 64) * (y - 64) <= 16:
					c = Color(1.0, 0.85, 0.25, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# --- Штурманская карта маршрута (пергамент, сетка, ветки путей, красные метки станций) ---
func _gen_route_map_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1941
	for y in range(sz):
		for x in range(sz):
			var n := rng.randf_range(-0.03, 0.03)
			var c := Color(0.76 + n, 0.68 + n, 0.50 + n, 1.0)
			# Координатная сетка
			if (x % 32) == 0 or (y % 32) == 0:
				c = c.darkened(0.18)
			# Рамка карты
			if x < 6 or x > sz - 7 or y < 6 or y > sz - 7:
				c = Color(0.28, 0.22, 0.15, 1.0)
			# Основная железная дорога (извилистая тёмная линия)
			var ry := int(128.0 + sin(float(x) * 0.028) * 48.0)
			if abs(y - ry) <= 2:
				c = Color(0.16, 0.13, 0.11, 1.0)
			# Второстепенная ветка
			var ry2 := int(68.0 + float(x) * 0.42)
			if x > 40 and x < 210 and abs(y - ry2) <= 1:
				c = Color(0.32, 0.26, 0.20, 1.0)
			img.set_pixel(x, y, c)

	# Красные кружки станций вдоль маршрута
	for st in [Vector2i(42, 170), Vector2i(118, 122), Vector2i(196, 94), Vector2i(228, 134)]:
		for dy in range(-7, 8):
			for dx in range(-7, 8):
				var d2 := dx * dx + dy * dy
				if d2 <= 49 and d2 >= 16:
					img.set_pixel(clampi(st.x + dx, 0, sz - 1), clampi(st.y + dy, 0, sz - 1), Color(0.78, 0.12, 0.1, 1.0))
	return ImageTexture.create_from_image(img)


# --- Маршрутные листы / приказы на планшете ---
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
