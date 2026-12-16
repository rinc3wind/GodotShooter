extends CanvasLayer
class_name HUD

const MAP_OVERLAY := preload("res://Scripts/map_overlay.gd")

# References to UI elements
@onready var health_label: Label = $MarginContainer/HBoxContainer/HealthLabel
@onready var ammo_label: Label = $MarginContainer2/HBoxContainer/AmmoLabel

# Reference to player
var player: CharacterBody3D
var weapon_manager: WeaponManager
var inventory: Inventory
var map_overlay: Control

func _ready():
	player = GameManager.get_player()
	weapon_manager = GameManager.get_weapon_manager()
	inventory = Inventory.new()
	add_child(inventory)
	map_overlay = MAP_OVERLAY.new()
	add_child(map_overlay)
	if player:
		map_overlay.setup(player)

func _process(_delta):
	if player:
		update_hud()
	else:
		player = GameManager.get_player()
		if player and map_overlay:
			map_overlay.setup(player)

	if not weapon_manager:
		weapon_manager = GameManager.get_weapon_manager()
	if inventory and weapon_manager and not inventory.items_initialized:
		inventory.set_weapons(weapon_manager.weapons)

func update_hud():
	# Update health
	if player.has_method("get_health"):
		health_label.text = "HEALTH: " + str(player.get_health())
	
	# Update ammo
	if !weapon_manager:
		weapon_manager = GameManager.get_weapon_manager()
	elif weapon_manager and weapon_manager.has_method("get_current_ammo"):
		ammo_label.text = "AMMO: " + str(weapon_manager.get_current_ammo())
	else:
		ammo_label.text = "AMMO: --"

func toggle_inventory() -> void:
	if not inventory or not player or player.is_map_open or player.is_in_dialogue or player.is_in_vehicle:
		return
	inventory.toggle()
	if player and player.has_method("set_inventory_active"):
		player.set_inventory_active(inventory.is_open)

func toggle_map() -> void:
	if not map_overlay or not player or player.is_inventory_open or player.is_in_dialogue or player.is_in_vehicle:
		return
	map_overlay.toggle()
	player.set_map_active(map_overlay.visible)

# Call this from player when taking damage
func flash_damage():
	# Flash red on damage
	var flash = ColorRect.new()
	flash.color = Color(1, 0, 0, 0.3)  # Red, semi-transparent
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(flash)
	
	# Fade out
	var tween = create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)
