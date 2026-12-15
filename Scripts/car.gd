extends Interactable
class_name DrivableCar

@export var drive_speed := 12.0
@export var reverse_speed := 6.0
@export var acceleration := 7.0
@export var braking := 18.0
@export var rolling_resistance := 3.0
@export var steering_speed := 1.5
@export var driver_height := 1.4
@export var collision_check_interval := 0.05

var driver: Node3D
var _collision_body: CharacterBody3D
var _current_speed := 0.0
var _collision_check_timer := 0.0
var _cached_motion_blocked := false
var _cached_collision_direction := Vector3.ZERO

func _ready() -> void:
	interaction_prompt = "Press E to drive"
	call_deferred("_build_collision")

func interact(player) -> void:
	if driver:
		return
	if player and player.has_method("enter_vehicle"):
		driver = player
		_current_speed = 0.0
		if _collision_body:
			_collision_body.add_collision_exception_with(player)
		player.enter_vehicle(self)
		interaction_prompt = "Press E to exit"

func _physics_process(delta: float) -> void:
	if not is_instance_valid(driver):
		driver = null
		interaction_prompt = "Press E to drive"
		return

	if Input.is_action_just_pressed("interact"):
		exit_vehicle(driver)
		return

	_collision_check_timer = maxf(_collision_check_timer - delta, 0.0)

	var throttle := Input.get_axis("move_backward", "move_forward")
	var steering := Input.get_axis("move_left", "move_right")
	var target_speed := 0.0
	if throttle > 0.0:
		target_speed = drive_speed * throttle
	elif throttle < 0.0:
		target_speed = reverse_speed * throttle

	var same_direction := is_zero_approx(_current_speed) or signf(_current_speed) == signf(target_speed)
	var speed_change := acceleration if not is_zero_approx(throttle) and same_direction else braking
	if is_zero_approx(throttle):
		speed_change = rolling_resistance
	_current_speed = move_toward(_current_speed, target_speed, speed_change * delta)

	var steering_factor: float = clamp(abs(_current_speed) / drive_speed, 0.0, 1.0)
	var steering_direction := signf(_current_speed)
	rotate_y(-steering * steering_speed * delta * steering_factor * steering_direction)
	_sync_collision_proxy()
	var motion := -global_transform.basis.x * _current_speed * delta
	if not _is_motion_blocked(motion):
		global_position += motion
		_sync_collision_proxy()
	else:
		_current_speed = move_toward(_current_speed, 0.0, braking * delta)

	if driver.has_method("sync_vehicle_pose"):
		driver.sync_vehicle_pose(self, driver_height, delta)

func exit_vehicle(occupant: Node3D) -> void:
	if occupant != driver:
		return
	var exiting_driver := driver
	_current_speed = 0.0
	if _collision_body and exiting_driver is CollisionObject3D:
		_collision_body.remove_collision_exception_with(exiting_driver)
	driver = null
	interaction_prompt = "Press E to drive"
	if is_instance_valid(exiting_driver) and exiting_driver.has_method("exit_vehicle"):
		exiting_driver.exit_vehicle(self)

func _build_collision() -> void:
	if _collision_body:
		return

	_collision_body = CharacterBody3D.new()
	_collision_body.name = name + "Collision"
	_collision_body.collision_layer = 1
	_collision_body.collision_mask = 1
	_collision_body.set_meta("interactable_owner", self)
	get_parent().add_child(_collision_body)
	_collision_body.global_transform = global_transform

	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if not mesh_instance or not mesh_instance.mesh:
			continue
		var shape := mesh_instance.mesh.create_trimesh_shape()
		if not shape:
			continue
		var collision_shape := CollisionShape3D.new()
		collision_shape.shape = shape
		_collision_body.add_child(collision_shape)
		collision_shape.global_transform = mesh_instance.global_transform

func _sync_collision_proxy() -> void:
	if not _collision_body:
		return
	_collision_body.global_position = global_position
	_collision_body.global_rotation = global_rotation

func _is_motion_blocked(motion: Vector3) -> bool:
	if motion.length_squared() <= 0.000001:
		return false

	var direction := motion.normalized()
	var ray_length: float = max(motion.length() + 2.5, 2.5)
	if _collision_check_timer > 0.0 and _cached_collision_direction.dot(direction) > 0.98:
		return _cached_motion_blocked

	_collision_check_timer = collision_check_interval
	_cached_collision_direction = direction

	var origins := [global_position + Vector3.UP * 1.3]
	var side_offsets := [
		Vector3.ZERO,
		global_transform.basis.z * 1.5,
		global_transform.basis.z * -1.5,
	]
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	for origin_value in origins:
		var origin: Vector3 = origin_value
		for side_offset_value in side_offsets:
			var side_offset: Vector3 = side_offset_value
			var from: Vector3 = origin + side_offset
			var query := PhysicsRayQueryParameters3D.create(from, from + direction * ray_length)
			query.collision_mask = 1
			var excluded: Array[RID] = []
			if _collision_body:
				excluded.append(_collision_body.get_rid())
			if driver is CollisionObject3D:
				excluded.append(driver.get_rid())
			query.exclude = excluded
			if not space_state.intersect_ray(query).is_empty():
				_cached_motion_blocked = true
				return true

	_cached_motion_blocked = false
	return false
