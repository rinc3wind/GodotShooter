extends Control
class_name MapOverlay

var player: CharacterBody3D
var map_viewport: SubViewport
var map_camera: Camera3D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()

func setup(target_player: CharacterBody3D) -> void:
	player = target_player
	if map_viewport:
		map_viewport.world_3d = player.get_world_3d()

func toggle() -> void:
	visible = not visible
	if map_viewport:
		map_viewport.render_target_update_mode = (
			SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
		)
	if visible:
		_update_camera()

func _process(_delta: float) -> void:
	if visible:
		_update_camera()

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.015, 0.02, 0.03, 0.94)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var title := Label.new()
	title.text = "MAP"
	title.position = Vector2(32, 24)
	title.add_theme_font_size_override("font_size", 28)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	var hint := Label.new()
	hint.text = "M to close"
	hint.position = Vector2(32, 60)
	hint.add_theme_color_override("font_color", Color(0.7, 0.75, 0.8))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

	var container := SubViewportContainer.new()
	container.set_anchors_preset(Control.PRESET_CENTER)
	container.position = Vector2(-450, -300)
	container.size = Vector2(900, 600)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)

	map_viewport = SubViewport.new()
	map_viewport.size = Vector2i(600, 400)
	map_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	map_viewport.transparent_bg = false
	container.add_child(map_viewport)

	map_camera = Camera3D.new()
	map_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	map_camera.size = 300.0
	map_camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	var map_environment := Environment.new()
	map_environment.background_mode = Environment.BG_COLOR
	map_environment.background_color = Color(0.015, 0.02, 0.03, 1.0)
	map_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	map_environment.ambient_light_color = Color.WHITE
	map_environment.ambient_light_energy = 1.0
	map_environment.fog_enabled = false
	map_environment.volumetric_fog_enabled = false
	map_environment.glow_enabled = false
	map_camera.environment = map_environment
	map_camera.current = true
	map_viewport.add_child(map_camera)

	var marker := Label.new()
	marker.text = "+"
	marker.anchor_left = 0.5
	marker.anchor_top = 0.5
	marker.anchor_right = 0.5
	marker.anchor_bottom = 0.5
	marker.offset_left = -14.0
	marker.offset_top = -20.0
	marker.offset_right = 14.0
	marker.offset_bottom = 20.0
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.add_theme_font_size_override("font_size", 28)
	marker.add_theme_color_override("font_color", Color(0.2, 1.0, 0.35))
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marker)

func _update_camera() -> void:
	if not player or not map_camera:
		return
	map_camera.global_position = player.global_position + Vector3.UP * 70.0
