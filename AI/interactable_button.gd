extends Interactable
class_name InteractableButton

signal button_pressed

@export var is_active := false
@export var one_time_use := false

var has_been_used := false

func _ready():
	interaction_prompt = "Press E to activate"

func interact(_player):
	if one_time_use and has_been_used:
		return

	is_active = !is_active
	has_been_used = true
	button_pressed.emit()

	if has_node("MeshInstance3D"):
		var mesh := $MeshInstance3D
		var material := mesh.get_active_material(0) as StandardMaterial3D
		if material:
			material.emission_enabled = is_active

	if one_time_use:
		interaction_prompt = "Already used"
