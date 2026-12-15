extends Interactable
class_name InteractableReadable

@export_multiline var text_content := "This is a readable note."
@export var title := "Note"

signal text_displayed(text: String, title: String)

func _ready():
	interaction_prompt = "Press E to read"

func interact(_player):
	text_displayed.emit(text_content, title)
