extends Interactable
class_name InteractableItem

@export var item_name := "Health Pack"
@export var heal_amount := 25

func _ready():
	interaction_prompt = "Press E to pick up " + item_name

func interact(player):
	if player.has_method("heal"):
		player.heal(heal_amount)
		print("Picked up ", item_name, " - healed ", heal_amount)
	queue_free()
