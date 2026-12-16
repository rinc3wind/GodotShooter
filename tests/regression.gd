extends Node

var failures := 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ", description)

func _ready() -> void:
	get_tree().create_timer(5.0).timeout.connect(_timeout)
	for child in Dialogic.get_children():
		if child is DialogicSubsystem:
			check(Dialogic.get(child.name) == child, "Dialogic getter " + child.name)
	var player = preload("res://player.tscn").instantiate()
	add_child(player)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: HUD = player.get_node("CameraPivot/Camera3D/HUD/HealthAmmoLayer")
	var manager: InteractionManager = player.get_node("InteractionManager")
	var target := InteractableButton.new()
	target.one_time_use = true
	add_child(target)
	manager.current_interactable = target
	manager._check_timer = 1.0
	manager.update_prompt()
	Input.action_press("interact")
	manager._process(0.0)
	Input.action_release("interact")
	check(manager.prompt_label.text == "Already used", "prompt follows activation")
	hud.toggle_map()
	manager._process(0.0)
	check(manager.current_interactable == null, "map clears focus")
	hud.toggle_inventory()
	check(not player.is_inventory_open, "map excludes inventory")
	if player.is_inventory_open:
		hud.toggle_inventory()
	hud.toggle_map()

	player.set_dialogue_active(true)
	hud.toggle_inventory()
	hud.toggle_map()
	check(not player.is_inventory_open and not player.is_map_open, "dialogue excludes overlays")
	player.set_dialogue_active(false)

	var extra := Inventory.new()
	add_child(extra)
	var entries: Array[Weapon] = []
	for i in 5:
		var entry := Weapon.new()
		add_child(entry)
		entries.append(entry)
	extra.set_weapons(entries)
	check(extra.placements.size() == 5, "first-fit beyond preset positions")
	extra._on_slot_pressed(0)
	extra._on_slot_pressed(4)
	check(extra.held_item == entries[1] and extra.items[4] == entries[0], "swap")
	extra._on_slot_pressed(0)
	check(extra.items[0] == entries[1], "place swapped item")

	var inventory := hud.inventory
	var styles := {}
	for slot in inventory.grid.get_children():
		styles[slot.get_theme_stylebox("normal")] = true
	print("Distinct normal styles: ", styles.size())
	check(styles.size() == 2, "shared empty and occupied styles")
	var first: Weapon = inventory.items[0]
	var start := Time.get_ticks_usec()
	for i in 100:
		inventory._on_slot_pressed(0)
		inventory._on_slot_pressed(0)
	print("100 pickup/return pairs (us): ", Time.get_ticks_usec() - start)
	check(first != null and inventory.items[0] == first and not inventory.held_item, "return item")
	for i in 128:
		if inventory.items[i] == null:
			check(inventory.grid.get_child(i).get_theme_stylebox("normal") != inventory.grid.get_child(0).get_theme_stylebox("normal"), "occupied style restored")
			break
	await check_vehicle(player, hud)
	var pickup := InteractableItem.new()
	add_child(pickup)
	pickup.interact(player)
	check(not pickup.is_queued_for_deletion(), "keep pickup at full health")
	player.health = 90
	pickup.interact(player)
	check(player.health == 100 and pickup.is_queued_for_deletion(), "health pickup restores up to spawn health")
	await check_enemy(player)
	print("Failures: ", failures)
	get_tree().quit(1 if failures else 0)

func check_vehicle(player, hud: HUD) -> void:
	var car := DrivableCar.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	car.add_child(mesh)
	car.position = Vector3(20, 0, 0)
	add_child(car)
	await get_tree().process_frame
	var proxy := car._collision_body
	car.position.x += 5.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ray := PhysicsRayQueryParameters3D.create(car.position + Vector3.UP * 3, car.position)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	check(hit.get("collider") == proxy, "collision follows moved vehicle")
	car.interact(player)
	check(player.is_in_vehicle and car.driver == player, "vehicle entry")
	hud.toggle_map()
	hud.toggle_inventory()
	check(not player.is_map_open and not player.is_inventory_open, "driving keeps camera control")
	if player.is_map_open:
		hud.toggle_map()
	car.exit_vehicle(player)
	check(not player.is_in_vehicle and car.driver == null, "vehicle exit")
	car.interact(player)
	player.die()
	check(not player.is_in_vehicle and car.driver == null, "respawn releases driver")
	car.interact(player)
	car.queue_free()
	await get_tree().process_frame
	check(not is_instance_valid(proxy), "vehicle collision cleanup")
	check(not player.is_in_vehicle, "driver released on vehicle removal")

func check_enemy(player) -> void:
	GameManager.set_player(null)
	var enemy: Imp = preload("res://Assets/enemies/imp.tscn").instantiate()
	enemy.position = Vector3(100, 0, 0)
	add_child(enemy)
	GameManager.set_player(player)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(enemy.player == player, "enemy finds late player")
	enemy.player = player
	enemy.start_attack()
	enemy.die()
	await get_tree().create_timer(0.4).timeout
	check(find_children("*", "Fireball", false, false).is_empty(), "death cancels pending attack")

func _timeout() -> void:
	printerr("FAIL regression scene timed out")
	get_tree().quit(1)
