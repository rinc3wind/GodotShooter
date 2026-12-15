extends Weapon
class_name Firearm

@export_group("Firearm")
@export var damage := 20
@export var weapon_range := 100.0
@export var fire_rate := 0.15
@export var recoil_kick := 0.8
@export var recoil_return := 18.0
@export var automatic := false
@export var max_bullet_holes := 100
@export var bullet_hole_lifetime := 20.0

@export_group("Visuals")
@export var idle_texture: Texture2D
@export var fire_texture: Texture2D
@export var reload_texture: Texture2D
@export var visual_scale := 1.0

@export_group("Sound Effects")
@export var shoot_sound: AudioStream
@export var reload_sound: AudioStream

var fire_cooldown := 0.0
var is_reloading := false
var sprite: AnimatedSprite3D

func _ready() -> void:
	if max_ammo <= 0:
		max_ammo = 120
	if clip_size <= 0:
		clip_size = 12
	if current_ammo <= 0:
		current_ammo = max_ammo - clip_size
	if ammo_in_clip <= 0:
		ammo_in_clip = clip_size

func setup(cam: Camera3D) -> void:
	super.setup(cam)
	sprite = cam.get_node_or_null("WeaponSprite")

func on_equipped() -> void:
	if not sprite:
		return

	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.add_animation("shoot")
	frames.add_animation("reload")
	frames.add_frame("idle", idle_texture)
	frames.add_frame("shoot", fire_texture if fire_texture else idle_texture)
	frames.add_frame("reload", reload_texture if reload_texture else idle_texture)
	sprite.sprite_frames = frames
	sprite.scale = Vector3.ONE * visual_scale
	sprite.play("idle")

func process_weapon(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta

	apply_recoil(delta, recoil_return)

	if is_reloading:
		return

	var fire_pressed := Input.is_action_pressed("fire") if automatic else Input.is_action_just_pressed("fire")
	if fire_pressed and fire_cooldown <= 0.0:
		fire()

	if Input.is_action_just_pressed("reload"):
		start_reload()

func fire() -> void:
	if not camera:
		return
	if ammo_in_clip <= 0:
		start_reload()
		return

	fire_cooldown = fire_rate
	recoil_offset -= recoil_kick
	if sprite:
		sprite.play("shoot")

	var from := camera.global_position
	var direction := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * weapon_range)
	query.exclude = [get_parent().get_parent()]
	query.collide_with_areas = false

	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		handle_hit(result)

	GameManager.play_sound(shoot_sound)
	super.fire()

func start_reload() -> void:
	if is_reloading or ammo_in_clip >= clip_size or current_ammo <= 0:
		return

	is_reloading = true
	GameManager.play_sound(reload_sound)
	if sprite:
		sprite.play("reload")

	var reload_time := 0.8
	await get_tree().create_timer(reload_time).timeout
	if not is_inside_tree():
		return
	super.reload()
	is_reloading = false
	if sprite:
		sprite.play("idle")

func handle_hit(result: Dictionary) -> void:
	create_bullet_hole(result)
	if result.collider.has_method("take_damage"):
		result.collider.take_damage(damage)

func create_bullet_hole(result: Dictionary) -> void:
	_trim_bullet_holes()

	var decal := Decal.new()
	decal.add_to_group("bullet_decals")
	get_tree().current_scene.add_child(decal)
	decal.texture_albedo = preload("res://Assets/effects/bullet_hole.png")
	var normal: Vector3 = result["normal"].normalized()
	decal.global_position = result["position"] + normal * 0.01

	var tangent: Vector3
	if abs(normal.dot(Vector3.UP)) < 0.99:
		tangent = normal.cross(Vector3.UP).normalized()
	else:
		tangent = normal.cross(Vector3.RIGHT).normalized()
	var bitangent := tangent.cross(normal).normalized()

	var angle := randf() * TAU
	tangent = tangent.rotated(normal, angle)
	bitangent = bitangent.rotated(normal, angle)
	decal.global_transform.basis = Basis(tangent, -normal, bitangent)
	decal.size = Vector3(0.2, 0.2, 0.2)

	await get_tree().create_timer(bullet_hole_lifetime).timeout
	if is_instance_valid(decal):
		decal.queue_free()

func _trim_bullet_holes() -> void:
	var existing_holes := get_tree().get_nodes_in_group("bullet_decals")
	while existing_holes.size() >= max_bullet_holes:
		var oldest_hole: Node = existing_holes.pop_front()
		if is_instance_valid(oldest_hole):
			oldest_hole.queue_free()

