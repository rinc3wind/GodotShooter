extends Interactable
class_name InteractableItem

@export var item_name := "Health Pack"
@export var heal_amount := 25

func _ready():
	interaction_prompt = "Press E to pick up " + item_name

func interact(player):
	if is_queued_for_deletion() or not player.has_method("heal") or heal_amount <= 0:
		return
	if player.heal(heal_amount) == false:
		return
	queue_free()
