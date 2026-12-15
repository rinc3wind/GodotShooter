extends Interactable
class_name InteractableDoor

@export var is_locked := false
@export var required_key := ""

var is_open := false

func _ready():
	interaction_prompt = "Locked - Need " + required_key if is_locked else "Press E to open door"

func interact(player):
	if is_locked:
		if player.has_method("has_item") and player.has_item(required_key):
			is_locked = false
			print("Door unlocked!")
		else:
			print("Door is locked!")
			return

	is_open = !is_open
	if is_open:
		open_door()
	else:
		close_door()

func open_door():
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", deg_to_rad(90), 0.5)
	interaction_prompt = "Press E to close door"

func close_door():
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", 0.0, 0.5)
	interaction_prompt = "Press E to open door"

func get_prompt() -> String:
	if is_locked:
		return "Locked - Need " + required_key
	return "Press E to close door" if is_open else "Press E to open door"
