extends Node
class_name TrainSystems

signal log_message(text: String)

# --- 1. Топка, котёл и ресурсы ---
var coal_in_firebox: float = 55.0        # 0..100 %
var coal_chute: int = 25                 # Уголь в лотке котельной (лопат)
var coal_tender_reserve: int = 120       # Главный угольный бункер в 3-м вагоне
var player_holding_coal: bool = false
var slag_level: float = 12.0             # 0..100 % (шлак душит горение, чистится кочергой)
var fire_temp: float = 440.0             # °C (20..920)
var water_level: float = 75.0            # 0..100 % (в котле)
var water_tank_reserve: float = 100.0    # 0..100 % (в водяном баке 3-го вагона)
var steam_pressure: float = 7.0          # бар (0..16)

# --- 2. Управление движением ---
var throttle: float = 0.0                # 0.0..1.0
var reverser: int = 1                    # -1, 0, +1
var brake: float = 0.6                   # 0.0..1.0
var sanders_on: bool = false             # Подача песка под колёса
var speed_kmh: float = 0.0               # -35..+75 км/ч
var distance_km: float = 0.0

# --- 3. Системы рубки и электричество ---
var water_valve_open: bool = false
var steam_vent_open: bool = false
var dynamo_on: bool = true
var headlight_on: bool = true
var shutters_closed: bool = false
var cabin_lights_on: bool = true
var battery_charge: float = 88.0         # 0..100 %

# --- 4. Машинный отсек, ремонт и крафт ---
var engine_lubrication: float = 85.0     # 0..100 %
var armor_integrity: float = 95.0        # 0..100 %
var fuse_blown: bool = false
var pipe_leak: bool = false
var hull_breach: bool = false
var scrap_metal: int = 6                 # Металлолом со склада
var spare_parts: int = 3                 # Готовые запчасти с верстака
var _event_timer: float = 40.0

# --- 5. Боевой пост (Нижняя и Верхняя башни) ---
var turret_angle: float = 0.0            # Градусы поворота нижней башни
var turret_heat: float = 0.0             # 0..100 %
var turret_loaded: bool = true
var ammo_type_index: int = 0             # 0=Бронебойный, 1=Фугасный, 2=Осветительный
var ammo_counts: Array[int] = [18, 12, 8]
const AMMO_NAMES: Array[String] = ["Бронебойный", "Фугасный", "Осветительный"]

# --- 5Б. 2-й ярус: Верхняя сдвоенная автопушка / зенитная башня ---
var upper_turret_angle: float = 0.0      # Азимут (-180..+180)
var upper_turret_elev: float = 10.0      # Угол возвышения (-5..+55°)
var upper_turret_ammo: int = 6           # Снарядов в кассете (макс 6)
var upper_turret_reserve: int = 36       # Запас кассетных снарядов
var upper_turret_heat: float = 0.0       # 0..100 %
var upper_shutters_closed: bool = false
var upper_searchlight_on: bool = false
var upper_muzzle_flash_timer: float = 0.0
var upper_recoil_offset: float = 0.0

# --- 6. Жилой отсек и экипаж ---
var health: float = 100.0                # 0..100 %
var stamina: float = 100.0               # 0..100 %
var warmth: float = 82.0                 # 0..100 %
var morale: float = 85.0                 # 0..100 %
var gramophone_on: bool = false
var gear_equipped: bool = false          # Противогаз и фонарь у шлюза

const RADIO_MESSAGES: Array[String] = [
	"РАДИО [Станция-4]: «Впереди туман и обледенение путей, используйте песочницу на подъёмах.»",
	"РАДИО [Диспетчер]: «Перегон свободен. Следующий узел снабжения через 12 км.»",
	"РАДИО [Пост-9]: «В секторе замечена активность. Держите бронешторки и башню в готовности.»",
	"РАДИО [Помехи]: «...давление в магистрали... проверьте предохранители динамо...»"
]


func _process(delta: float) -> void:
	_simulate_boiler(delta)
	_simulate_motion(delta)
	_simulate_power(delta)
	_simulate_turret(delta)
	_simulate_crew(delta)
	_simulate_events(delta)


func _simulate_boiler(delta: float) -> void:
	if coal_in_firebox > 0.0:
		var burn_rate := 0.48 + throttle * 0.85
		coal_in_firebox = max(0.0, coal_in_firebox - burn_rate * delta)
		slag_level = min(100.0, slag_level + burn_rate * 0.35 * delta)
		var slag_penalty := 1.0 - (slag_level / 100.0) * 0.55
		var target_temp := (180.0 + (coal_in_firebox / 100.0) * 720.0) * slag_penalty
		fire_temp = move_toward(fire_temp, target_temp, 26.0 * delta)
	else:
		fire_temp = move_toward(fire_temp, 40.0, 18.0 * delta)

	if water_valve_open and water_tank_reserve > 0.0:
		var flow := 4.5 * delta
		water_level = min(100.0, water_level + flow)
		water_tank_reserve = max(0.0, water_tank_reserve - flow * 0.22)
		steam_pressure = max(0.0, steam_pressure - 0.16 * delta)

	if fire_temp > 120.0 and water_level > 2.0:
		var steam_gen := ((fire_temp - 120.0) / 780.0) * 0.56
		steam_pressure = min(16.0, steam_pressure + steam_gen * delta)
		water_level = max(0.0, water_level - (0.1 + throttle * 0.32) * delta)
	else:
		steam_pressure = max(0.0, steam_pressure - 0.25 * delta)

	var steam_use := throttle * 0.4
	if dynamo_on and not fuse_blown:
		steam_use += 0.08
	if steam_vent_open:
		steam_use += 1.45
	if pipe_leak:
		steam_use += 0.65

	steam_pressure = max(0.0, steam_pressure - steam_use * delta)

	if steam_pressure > 14.8 and not pipe_leak:
		pipe_leak = true
		log_message.emit("АВАРИЯ: Избыточное давление! Прорыв паровой магистрали в машинном отсеке!")


func _simulate_motion(delta: float) -> void:
	var steam_factor := clampf(steam_pressure / 10.0, 0.0, 1.3)
	var lube_factor := 0.65 + (engine_lubrication / 100.0) * 0.35
	var sand_bonus := 1.25 if sanders_on else 1.0
	var tractive_force := float(reverser) * throttle * steam_factor * lube_factor * sand_bonus * 13.5
	var brake_decel := brake * 20.0
	var rolling_drag := 1.3 + absf(speed_kmh) * 0.055

	if reverser != 0 and throttle > 0.01 and steam_pressure > 0.8:
		speed_kmh += tractive_force * delta
		engine_lubrication = max(0.0, engine_lubrication - 0.14 * throttle * delta)

	var total_drag := (brake_decel + rolling_drag) * delta
	if absf(speed_kmh) <= total_drag:
		speed_kmh = 0.0
	else:
		speed_kmh -= signf(speed_kmh) * total_drag

	speed_kmh = clampf(speed_kmh, -35.0, 75.0)
	distance_km += absf(speed_kmh) * (delta / 3600.0)


func _simulate_power(delta: float) -> void:
	var load := 0.2
	if headlight_on:
		load += 0.5
	if upper_searchlight_on:
		load += 0.45
	if cabin_lights_on:
		load += 0.2
	if gramophone_on:
		load += 0.05

	if dynamo_on and not fuse_blown and steam_pressure > 1.5:
		battery_charge = min(100.0, battery_charge + (1.55 - load) * delta)
	else:
		battery_charge = max(0.0, battery_charge - load * delta)


func _simulate_turret(delta: float) -> void:
	if turret_heat > 0.0:
		turret_heat = max(0.0, turret_heat - 2.5 * delta)
	if upper_turret_heat > 0.0:
		upper_turret_heat = max(0.0, upper_turret_heat - 4.0 * delta)
	if upper_muzzle_flash_timer > 0.0:
		upper_muzzle_flash_timer = max(0.0, upper_muzzle_flash_timer - delta)
	if upper_recoil_offset > 0.0:
		upper_recoil_offset = move_toward(upper_recoil_offset, 0.0, 2.2 * delta)


func _simulate_crew(delta: float) -> void:
	stamina = max(0.0, stamina - 0.09 * delta)
	var warmth_delta := 0.14 if fire_temp > 200.0 else -0.3
	if hull_breach:
		warmth_delta -= 0.45
	warmth = clampf(warmth + warmth_delta * delta, 0.0, 100.0)

	if gramophone_on:
		morale = min(100.0, morale + 0.35 * delta)
	else:
		morale = max(0.0, morale - 0.05 * delta)


func _simulate_events(delta: float) -> void:
	if absf(speed_kmh) < 5.0:
		return
	_event_timer -= delta
	if _event_timer <= 0.0:
		_event_timer = randf_range(50.0, 90.0)
		var roll := randf()
		if not fuse_blown and dynamo_on and roll < 0.35:
			fuse_blown = true
			log_message.emit("ВНИМАНИЕ: Выбило предохранитель динамо в машинном отсеке (Отсек 3)!")
		elif not pipe_leak and steam_pressure > 6.5 and roll < 0.7:
			pipe_leak = true
			log_message.emit("ВНИМАНИЕ: Свищ на паровой магистрали в машинном отсеке (Отсек 3)!")
		elif not hull_breach:
			hull_breach = true
			armor_integrity = max(0.0, armor_integrity - 15.0)
			log_message.emit("ВНИМАНИЕ: Повреждена броня в машинном отсеке! Требуется сварка.")


func rotate_upper_dome(delta_deg: float) -> void:
	upper_turret_angle = wrapf(upper_turret_angle + delta_deg, -180.0, 180.0)
	turret_angle = upper_turret_angle


func pitch_upper_dome(delta_deg: float) -> void:
	upper_turret_elev = clampf(upper_turret_elev + delta_deg, -6.0, 24.0)


func get_compartment_name(pos: Vector3) -> String:
	if pos.y > 2.4:
		return "2-й ярус: Вращающийся бронекупол с пушкой (над Вагоном 2)"
	var z_pos := pos.z
	if z_pos < 2.0:
		return "Отсек 1: Бронерубка управления (Вагон 1)"
	elif z_pos < 10.0:
		return "Отсек 2: Котельная и Топка (Вагон 1)"
	elif z_pos < 18.0:
		return "Отсек 3: Машинно-ремонтный отсек (Вагон 1)"
	elif z_pos < 20.0:
		return "Бронированный переход (Вагон 1 ↔ Вагон 2)"
	elif z_pos < 29.0:
		return "Отсек 4: Боевой пост / Турель (Вагон 2)"
	elif z_pos < 38.0:
		return "Отсек 5: Жилой отсек и Штурманская (Вагон 2)"
	elif z_pos < 40.0:
		return "Бронированный переход (Вагон 2 ↔ Вагон 3)"
	else:
		return "Отсек 6: Тендер-склад и Шлюз (Вагон 3)"


func handle_action(action_id: String, alt: bool = false) -> void:
	match action_id:
		# --- Отсек 1: Бронерубка ---
		"throttle":
			var step := -0.2 if alt else 0.2
			throttle = snappedf(clampf(throttle + step, 0.0, 1.0), 0.01)
			log_message.emit("Регулятор тяги: %d%%" % int(round(throttle * 100.0)))
		"reverser":
			reverser = maxi(-1, reverser - 1) if alt else mini(1, reverser + 1)
			var mode := "ВПЕРЁД" if reverser == 1 else ("НАЗАД" if reverser == -1 else "НЕЙТРАЛЬ")
			log_message.emit("Реверс хода: %s" % mode)
		"brake":
			var step := -0.2 if alt else 0.2
			brake = snappedf(clampf(brake + step, 0.0, 1.0), 0.01)
			log_message.emit("Воздушный тормоз: %d%%" % int(round(brake * 100.0)))
		"sanders":
			sanders_on = not sanders_on
			log_message.emit("Песочница под колёса: %s" % ("ВКЛ (+сцепление)" if sanders_on else "ВЫКЛ"))
		"water_valve":
			water_valve_open = not water_valve_open
			log_message.emit("Подача воды в котёл: %s" % ("ОТКРЫТА" if water_valve_open else "ЗАКРЫТА"))
		"steam_vent":
			steam_vent_open = not steam_vent_open
			log_message.emit("Клапан стравливания пара: %s" % ("ОТКРЫТ" if steam_vent_open else "ЗАКРЫТ"))
		"dynamo":
			dynamo_on = not dynamo_on
			log_message.emit("Динамо-машина: %s" % ("ВКЛ" if dynamo_on else "ВЫКЛ"))
		"headlight":
			headlight_on = not headlight_on
			log_message.emit("Главный прожектор: %s" % ("ВКЛ" if headlight_on else "ВЫКЛ"))
		"shutters":
			shutters_closed = not shutters_closed
			log_message.emit("Бронешторки на щелях: %s" % ("ЗАКРЫТЫ" if shutters_closed else "ОТКРЫТЫ"))
		"cabin_lights":
			cabin_lights_on = not cabin_lights_on
			log_message.emit("Освещение отсеков: %s" % ("ВКЛ" if cabin_lights_on else "ВЫКЛ"))
		"horn":
			if steam_pressure > 1.2:
				steam_pressure = max(0.0, steam_pressure - 0.35)
				log_message.emit("ПАРОВОЙ ГУДОК: ТУ-У-У-У! (расход пара -0.35 бар)")
			else:
				log_message.emit("Недостаточно давления пара для гудка!")
		"route_orders":
			log_message.emit("ПРИКАЗ: Довести бронесостав до Узла-7. Пройдено: %.2f км | Броня: %d%%." % [distance_km, int(armor_integrity)])
		"intercom":
			var status := "Все отсеки в норме."
			if fuse_blown or pipe_leak or hull_breach:
				status = "Требуется ремонт в Отсеке 3!"
			log_message.emit("ИНТЕРКОМ: Проверка линии... %s" % status)

		# --- Отсек 2: Котельная и Топка ---
		"coal_bunker":
			if player_holding_coal:
				log_message.emit("На лопате уже есть уголь — закиньте его в топку.")
			elif coal_chute > 0:
				coal_chute -= 1
				player_holding_coal = true
				log_message.emit("Набрана лопата угля из лотка (в лотке осталось: %d)." % coal_chute)
			else:
				log_message.emit("Лоток пуст! Перегрузите уголь из главного тендера в Отсеке 6.")
		"firebox":
			if player_holding_coal:
				player_holding_coal = false
				coal_in_firebox = min(100.0, coal_in_firebox + 24.0)
				stamina = max(0.0, stamina - 3.5)
				log_message.emit("Уголь закинут в топку! Загрузка: %d%%" % int(coal_in_firebox))
			else:
				log_message.emit("Сначала наберите уголь в лотке котельной.")
		"slag_poker":
			if slag_level > 5.0:
				slag_level = 0.0
				stamina = max(0.0, stamina - 5.0)
				log_message.emit("Колосники прочищены кочергой от шлака! Тяга топки восстановлена.")
			else:
				log_message.emit("Колосники чистые, шлака почти нет.")
		"blowdown_valve":
			steam_pressure = max(0.0, steam_pressure - 2.2)
			water_level = max(0.0, water_level - 4.0)
			log_message.emit("Продувка котла выполнена: давление сброшено до %.1f бар." % steam_pressure)

		# --- Отсек 3: Машинно-ремонтный отсек ---
		"lubricate_engine":
			engine_lubrication = 100.0
			log_message.emit("Цилиндры и динамо-машина смазаны (100%). КПД двигателя максимален.")
		"fuse_box":
			if fuse_blown:
				if spare_parts > 0:
					spare_parts -= 1
					fuse_blown = false
					log_message.emit("Предохранитель заменён (запчастей осталось: %d). Питание в норме!" % spare_parts)
				else:
					log_message.emit("Нет запчастей! Сделайте их на верстаке из металлолома.")
			else:
				log_message.emit("Щиток предохранителей исправен.")
		"pipe_repair":
			if pipe_leak:
				if spare_parts > 0:
					spare_parts -= 1
					pipe_leak = false
					stamina = max(0.0, stamina - 6.0)
					log_message.emit("Паровая магистраль затянута хомутом (запчастей: %d)!" % spare_parts)
				else:
					log_message.emit("Нужна запчасть с верстака для ремонта магистрали.")
			else:
				log_message.emit("Паровые магистрали герметичны.")
		"armor_weld":
			if hull_breach or armor_integrity < 100.0:
				if spare_parts > 0:
					spare_parts -= 1
					hull_breach = false
					armor_integrity = min(100.0, armor_integrity + 25.0)
					stamina = max(0.0, stamina - 8.0)
					log_message.emit("Пробоина заварена стальной заплаткой! Броня: %d%%" % int(armor_integrity))
				else:
					log_message.emit("Нужна стальная заплатка с верстака.")
			else:
				log_message.emit("Броневой корпус цел (100%).")
		"workbench":
			if scrap_metal >= 2:
				scrap_metal -= 2
				spare_parts += 1
				stamina = max(0.0, stamina - 4.0)
				log_message.emit("Верстак: изготовлена 1 запчасть (всего запчастей: %d, лома: %d)." % [spare_parts, scrap_metal])
			else:
				log_message.emit("Мало металлолома (нужно 2). Возьмите лом на стеллажах в Отсеке 6.")

		# --- Отсек 4: Боевой пост (Нижний привод связан с бронекуполом!) ---
		"turret_aim":
			var delta_deg := -10.0 if alt else 10.0
			rotate_upper_dome(delta_deg)
			log_message.emit("Привод башни и купола: азимут %d° (синхронизировано с 2-м ярусом)" % int(turret_angle))
		"turret_fire":
			if not turret_loaded:
				log_message.emit("Орудие не заряжено! Зарядите снаряд со стеллажа БК.")
			elif turret_heat > 85.0:
				log_message.emit("Перегрев ствола (%d%%)! Включите охлаждение." % int(turret_heat))
			else:
				turret_loaded = false
				turret_heat = min(100.0, turret_heat + 32.0)
				log_message.emit("ЗАЛП ГЛАВНОГО КАЛИБРА! (%s, азимут %d°, нагрев %d%%)" % [AMMO_NAMES[ammo_type_index], int(turret_angle), int(turret_heat)])
		"ammo_rack":
			if alt:
				ammo_type_index = (ammo_type_index + 1) % AMMO_NAMES.size()
				log_message.emit("Выбран тип снаряда: %s (в наличии: %d)." % [AMMO_NAMES[ammo_type_index], ammo_counts[ammo_type_index]])
			else:
				if turret_loaded:
					log_message.emit("Казённик уже заряжен. [Q/ПКМ] чтобы сменить тип снаряда.")
				elif ammo_counts[ammo_type_index] > 0:
					ammo_counts[ammo_type_index] -= 1
					turret_loaded = true
					stamina = max(0.0, stamina - 4.0)
					log_message.emit("Орудие заряжено: %s (осталось %d)." % [AMMO_NAMES[ammo_type_index], ammo_counts[ammo_type_index]])
				else:
					log_message.emit("Снаряды типа «%s» закончились!" % AMMO_NAMES[ammo_type_index])
		"barrel_coolant":
			if turret_heat > 0.0 and water_tank_reserve > 1.0:
				turret_heat = max(0.0, turret_heat - 45.0)
				water_tank_reserve = max(0.0, water_tank_reserve - 1.5)
				log_message.emit("Водяное охлаждение стволов: температура снижена до %d%%." % int(turret_heat))
			else:
				log_message.emit("Стволы холодные.")

		# --- 2-й ярус: Вращающийся и качающийся бронекупол с гигантской пушкой ---
		"upper_turret_aim":
			var step_deg := -10.0 if alt else 10.0
			rotate_upper_dome(step_deg)
			log_message.emit("Поворот бронекупола и башни: азимут %d° (удерживайте для плавного хода)" % int(upper_turret_angle))
		"upper_turret_elev":
			var step_el := -6.0 if alt else 6.0
			pitch_upper_dome(step_el)
			log_message.emit("Наклон бронекупола с пушкой: %d° (удерживайте для плавного хода)" % int(upper_turret_elev))
		"upper_turret_fire":
			if upper_turret_ammo <= 0:
				log_message.emit("Кассета пушки купола пуста! Перезарядите у ящика снарядов.")
			elif upper_turret_heat > 85.0:
				log_message.emit("Перегрев автопушки купола (%d%%)! Подождите остывания." % int(upper_turret_heat))
			else:
				upper_turret_ammo -= 1
				upper_turret_heat = min(100.0, upper_turret_heat + 18.0)
				upper_muzzle_flash_timer = 0.15
				upper_recoil_offset = 0.32
				log_message.emit("ЗАЛП ИЗ БРОНЕКУПОЛА! (Азимут %d°, угол %d° | в кассете: %d/6)" % [int(upper_turret_angle), int(upper_turret_elev), upper_turret_ammo])
		"upper_ammo_rack":
			if upper_turret_ammo >= 6:
				log_message.emit("Кассета верхней пушки полная (6/6).")
			elif upper_turret_reserve > 0:
				var need := 6 - upper_turret_ammo
				var load_cnt := mini(need, upper_turret_reserve)
				upper_turret_ammo += load_cnt
				upper_turret_reserve -= load_cnt
				stamina = max(0.0, stamina - 3.0)
				log_message.emit("Верхняя пушка перезаряжена (%d/6, в запасе: %d)." % [upper_turret_ammo, upper_turret_reserve])
			else:
				log_message.emit("Снаряды верхней пушки закончились!")
		"upper_shutters":
			upper_shutters_closed = not upper_shutters_closed
			log_message.emit("Бронешторки 2-го яруса: %s" % ("ЗАКРЫТЫ" if upper_shutters_closed else "ОТКРЫТЫ"))
		"upper_searchlight":
			upper_searchlight_on = not upper_searchlight_on
			log_message.emit("Верхний боевой прожектор: %s" % ("ВКЛ" if upper_searchlight_on else "ВЫКЛ"))

		# --- Отсек 5: Жилой отсек ---
		"bunk_bed":
			stamina = 100.0
			morale = min(100.0, morale + 15.0)
			log_message.emit("Отдых на койке: силы восстановлены (100%), дух: %d%%." % int(morale))
		"stove_tea":
			warmth = 100.0
			stamina = min(100.0, stamina + 28.0)
			morale = min(100.0, morale + 8.0)
			log_message.emit("Горячий чай и консервы с печки: согрелись (100%) и подкрепились.")
		"route_map":
			log_message.emit("КАРТА: пройдено %.2f км | скорость %.1f км/ч | уголь (лоток/тендер): %d/%d." % [distance_km, speed_kmh, coal_chute, coal_tender_reserve])
		"radio_station":
			log_message.emit(RADIO_MESSAGES[randi() % RADIO_MESSAGES.size()])
		"medkit":
			health = 100.0
			log_message.emit("Аптечка использована: ожоги и ссадины обработаны (Здоровье 100%).")
		"gramophone":
			gramophone_on = not gramophone_on
			log_message.emit("Патефон: %s" % ("ИГРАЕТ (повышает боевой дух)" if gramophone_on else "ВЫКЛЮЧЕН"))

		# --- Отсек 6: Тендер-склад и Шлюз ---
		"main_coal_transfer":
			if coal_tender_reserve > 0:
				var moved := mini(20, coal_tender_reserve)
				coal_tender_reserve -= moved
				coal_chute += moved
				stamina = max(0.0, stamina - 6.0)
				log_message.emit("Перегружено %d лопат угля в лоток котельной (в тендере осталось: %d)." % [moved, coal_tender_reserve])
			else:
				log_message.emit("Главный угольный бункер пуст! Требуется дозаправка на станции.")
		"water_tank_valve":
			log_message.emit("Водяной бак тендера: %d%% | Котёл: %d%%. Откройте вентиль подачи в рубке." % [int(water_tank_reserve), int(water_level)])
		"parts_shelf":
			scrap_metal += 4
			log_message.emit("Взято 4 ед. металлолома со стеллажа (всего лома: %d)." % scrap_metal)
		"gear_rack":
			gear_equipped = not gear_equipped
			log_message.emit("Снаряжение для вылазок (противогаз, фонарь): %s" % ("НАДЕТО" if gear_equipped else "НА ВЕШАЛКЕ"))
		"airlock_door":
			if absf(speed_kmh) > 0.5:
				log_message.emit("ШЛЮЗ ЗАБЛОКИРОВАН: Нельзя открывать бронедверь на ходу (%.1f км/ч)!" % speed_kmh)
			elif not gear_equipped:
				log_message.emit("ШЛЮЗ: Сначала наденьте противогаз и фонарь с вешалки рядом!")
			else:
				coal_tender_reserve = min(150, coal_tender_reserve + 30)
				water_tank_reserve = 100.0
				log_message.emit("ВЫЛАЗКА НА ОСТАНОВКЕ: Осмотрена ходовая, пополнены запасы угля (+30) и воды (100%)!")
