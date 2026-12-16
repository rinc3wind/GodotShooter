extends Node
class_name InteractionManager

@export var interaction_range := 3.0
@export var interaction_raycast_from_center := true
@export var check_interval := 0.05

var camera: Camera3D
var current_interactable: Interactable = null
var player: CharacterBody3D
var _check_timer := 0.0

# UI reference (optional)
var prompt_label: Label = null
var _interaction_blocked_until_release := false

func setup(cam: Camera3D, plr: CharacterBody3D):
	camera = cam
	player = plr
	
	# Try to find prompt label in HUD
	var scene: Node = get_tree().current_scene
	var hud: Node = scene.get_node_or_null("HUD") if scene else null
	if not hud and player:
		hud = player.get_node_or_null("CameraPivot/Camera3D/HUD")
	if hud:
		prompt_label = hud.get_node_or_null("InteractionPrompt")

func _interaction_blocked() -> bool:
	return not player or player.is_in_dialogue or player.is_inventory_open or player.is_map_open or player.is_in_vehicle

func _process(_delta):
	if _interaction_blocked_until_release:
		if not Input.is_action_pressed("interact"):
			_interaction_blocked_until_release = false
		return

	if not is_instance_valid(current_interactable) and current_interactable != null:
		current_interactable = null
		update_prompt()

	if _interaction_blocked():
		if current_interactable:
			current_interactable.on_unfocused()
			current_interactable = null
			update_prompt()
		return

	_check_timer -= _delta
	if _check_timer <= 0.0:
		_check_timer = check_interval
		check_for_interactable()
	
	# Handle interaction input
	if Input.is_action_just_pressed("interact"):
		if current_interactable:
			current_interactable.interact(player)
			if not is_instance_valid(current_interactable) or current_interactable.is_queued_for_deletion():
				current_interactable = null
			update_prompt()

func suppress_interaction_until_release() -> void:
	_interaction_blocked_until_release = true

func check_for_interactable():
	if not camera or _interaction_blocked():
		return
	
	var space_state := camera.get_world_3d().direct_space_state
	
	# Raycast from camera center
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * interaction_range
	
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	query.collide_with_areas = true
	query.collide_with_bodies = true
	
	var result := space_state.intersect_ray(query)
	
	var new_interactable: Interactable = null
	
	if not result.is_empty():
		# Check if hit object or its parent is interactable
		new_interactable = get_interactable_from_collision(result.collider)
	
	# Handle focus changes
	if new_interactable != current_interactable:
		# Unfocus old
		if current_interactable:
			current_interactable.on_unfocused()
		
		# Focus new
		current_interactable = new_interactable
		if current_interactable:
			current_interactable.on_focused()
		
		# Update prompt
		update_prompt()

func get_interactable_from_collision(collider) -> Interactable:
	# Check if the collider itself is an Interactable
	if collider is Interactable:
		return collider

	if collider.has_meta("interactable_owner"):
		var owner = collider.get_meta("interactable_owner")
		if owner is Interactable:
			return owner
	
	# Check parent nodes
	var parent = collider.get_parent()
	while parent:
		if parent is Interactable:
			return parent
		parent = parent.get_parent()
	
	return null

func update_prompt():
	if not prompt_label:
		return
	
	if _interaction_blocked():
		prompt_label.visible = false
	elif current_interactable:
		prompt_label.text = current_interactable.get_prompt()
		prompt_label.visible = true
	else:
		prompt_label.visible = false

func get_current_interactable() -> Interactable:
	return current_interactable
