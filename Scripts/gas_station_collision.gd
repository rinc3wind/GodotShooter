extends Node

@export_flags_3d_physics var collision_layer := 1
@export_flags_3d_physics var collision_mask := 1
@export var directional_shadow_distance := 150.0

func _ready() -> void:
	_enable_shadows()
	call_deferred("_build_collisions")

func _enable_shadows() -> void:
	for node in find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light:
			light.shadow_enabled = light is DirectionalLight3D
			if light is DirectionalLight3D:
				(light as DirectionalLight3D).directional_shadow_max_distance = directional_shadow_distance

func _build_collisions() -> void:
	if get_node_or_null("GasStationCollision"):
		return

	var collision_body := StaticBody3D.new()
	collision_body.name = "GasStationCollision"
	collision_body.collision_layer = collision_layer
	collision_body.collision_mask = collision_mask
	add_child(collision_body)

	var faces := PackedVector3Array()
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if not mesh_instance or not mesh_instance.mesh:
			continue

		var mesh_faces := mesh_instance.mesh.get_faces()
		var mesh_transform := collision_body.global_transform.affine_inverse() * mesh_instance.global_transform
		for vertex in mesh_faces:
			faces.append(mesh_transform * vertex)

	if faces.is_empty():
		push_warning("GasStation collision builder found no mesh geometry.")
		return

	var collision_shape := CollisionShape3D.new()
	var concave_shape := ConcavePolygonShape3D.new()
	concave_shape.set_faces(faces)
	collision_shape.shape = concave_shape
	collision_body.add_child(collision_shape)
