extends CharacterBody3D

@export var walk_speed: float = 4.2
@export var sprint_speed: float = 6.6
@export var climb_speed: float = 3.5
@export var mouse_sensitivity: float = 0.0022
@export var train_systems_path: NodePath

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var raycast: RayCast3D = $Head/Camera3D/InteractRay

var train_systems: TrainSystems
var current_target: Interactable = null
var _rumble_time: float = 0.0
var _base_head_y: float = 0.72
var _ladder_overlap_count: int = 0

signal target_changed(prompt: String)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.2
	_base_head_y = head.position.y
	if train_systems_path != NodePath():
		train_systems = get_node(train_systems_path) as TrainSystems


func set_on_ladder(active: bool) -> void:
	_ladder_overlap_count = maxi(0, _ladder_overlap_count + (1 if active else -1))


func is_on_ladder() -> bool:
	return _ladder_overlap_count > 0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))

	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and current_target != null and train_systems != null:
		if event.is_action_pressed("interact"):
			train_systems.handle_action(current_target.action_id, false)
		elif event.is_action_pressed("interact_alt"):
			train_systems.handle_action(current_target.action_id, true)


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if is_on_ladder():
		# Вертикальная лестница: W/Space вверх, S (или взгляд вниз + W) вниз, A/D и выход наверху — свободно!
		var forward_in := -input_dir.y # +1 при W, -1 при S
		var looking_down := head.rotation.x < deg_to_rad(-28.0)
		var climb_vel := 0.0

		if Input.is_key_pressed(KEY_SPACE):
			climb_vel = climb_speed
		elif forward_in > 0.1:
			if looking_down:
				climb_vel = -climb_speed
			elif global_position.y < 4.52:
				climb_vel = climb_speed
		elif forward_in < -0.1:
			if not (is_on_floor() and global_position.y < 1.2):
				climb_vel = -climb_speed

		velocity.y = climb_vel
		# На вершине или внизу позволяем свободно сойти с лестницы
		var horiz_speed := walk_speed * 0.72
		velocity.x = direction.x * horiz_speed
		velocity.z = direction.z * horiz_speed
	else:
		if not is_on_floor():
			velocity.y -= 9.8 * delta

		var current_speed := sprint_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
		if direction != Vector3.ZERO:
			velocity.x = direction.x * current_speed
			velocity.z = direction.z * current_speed
		else:
			velocity.x = move_toward(velocity.x, 0.0, current_speed * 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, current_speed * 8.0 * delta)

	move_and_slide()
	_update_interaction_ray()
	_handle_continuous_controls(delta)
	_update_train_rumble(delta)


func _handle_continuous_controls(delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or current_target == null or train_systems == null:
		return
	if current_target.action_id == "upper_turret_aim" or current_target.action_id == "turret_aim":
		if Input.is_action_pressed("interact"):
			train_systems.rotate_upper_dome(48.0 * delta)
		elif Input.is_action_pressed("interact_alt"):
			train_systems.rotate_upper_dome(-48.0 * delta)
	elif current_target.action_id == "upper_turret_elev":
		if Input.is_action_pressed("interact"):
			train_systems.pitch_upper_dome(28.0 * delta)
		elif Input.is_action_pressed("interact_alt"):
			train_systems.pitch_upper_dome(-28.0 * delta)


func _update_interaction_ray() -> void:
	var new_target: Interactable = null
	if raycast.is_colliding():
		var col := raycast.get_collider()
		if col is Interactable:
			new_target = col

	if new_target != current_target:
		current_target = new_target
		if current_target != null:
			target_changed.emit(current_target.get_prompt())
		else:
			target_changed.emit("")


func _update_train_rumble(delta: float) -> void:
	if train_systems == null:
		return
	var speed_ratio := clampf(absf(train_systems.speed_kmh) / 50.0, 0.0, 1.0)
	_rumble_time += delta * (4.0 + speed_ratio * 14.0)
	var shake_y := sin(_rumble_time * 1.7) * 0.006 * speed_ratio
	var shake_x := cos(_rumble_time * 1.1) * 0.004 * speed_ratio
	head.position.y = _base_head_y + shake_y
	head.position.x = shake_x
