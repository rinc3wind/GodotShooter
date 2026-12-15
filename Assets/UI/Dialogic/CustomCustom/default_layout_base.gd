@tool
extends DialogicLayoutBase

## The default layout base scene.

@export var canvas_layer: int = 1
@export var follow_viewport: bool = false

@export_subgroup("Global")
@export var global_bg_color: Color = Color(0, 0, 0, 0.9)
@export var global_font_color: Color = Color("white")
@export_file('*.ttf', '*.tres') var global_font: String = ""
@export var global_font_size: int = 18
@export var choice_margin := 20.0

func _ready() -> void:
	set_process(true)

func _apply_export_overrides() -> void:
	# apply layer
	set(&'layer', canvas_layer)
	set(&'follow_viewport_enabled', follow_viewport)

func _process(_delta: float) -> void:
	var speech_panel: Control = get_node_or_null("TextboxWithSpeakerPortrait/Anchor/Panel")
	var choices: Control = get_node_or_null("VN_ChoiceLayer/Choices")
	if not speech_panel or not choices:
		return

	var speech_bottom := speech_panel.get_global_rect().end.y
	var desired_top := speech_bottom + choice_margin
	choices.position.y = desired_top
