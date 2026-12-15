extends Interactable

@export var timeline:String
var player

func _ready():
	interaction_prompt = "Talk"
	
	# Connect to Dialogic signals
	Dialogic.timeline_started.connect(_on_dialogue_started)
	Dialogic.timeline_ended.connect(_on_dialogue_ended)	

func interact(_player):
	player = _player
	if timeline.is_empty():
		push_error("NPC '%s' has no dialogue timeline assigned." % name)
		return
	Dialogic.start(timeline)

func _on_dialogue_started():
	if not is_instance_valid(player):
		return
	if player.has_method("set_dialogue_active"):
		player.set_dialogue_active(true)
	else:
		player.is_in_dialogue = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_dialogue_ended():
	if not is_instance_valid(player):
		return
	if player.has_method("set_dialogue_active"):
		player.set_dialogue_active(false)
	else:
		player.is_in_dialogue = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
