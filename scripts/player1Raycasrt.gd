extends RayCast3D

var parentPlayer
var heldItem



signal spawnPickup(position, type)
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	parentPlayer = get_parent()
	
	
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if is_colliding():
		collision_logic()

func collision_logic() -> void:
	# print(get_collider(), get_collision_point())
	var collider = get_collider()
	var collisionPoint = get_collision_point()
	
	if parentPlayer.active_hand == null:
		print("active hand was null (This print is in raycast)")
		return
		
	match parentPlayer.active_hand:
		InventoryEnums.ITEMS.PICKAXE:
			if collider is Rock:
				collider.queue_free()
				
				emit_signal("spawnPickup", collisionPoint, InventoryEnums.ITEMS.STONE)
				
		InventoryEnums.ITEMS.AXE:
			if collider is OurTree:
				collider.queue_free()
				
				emit_signal("spawnPickup", collisionPoint, InventoryEnums.ITEMS.WOOD)
				
		_:
			print("Default hand")
			if collider is BerryBush:
				print("bery")
				collider.queue_free()
				
				emit_signal("spawnPickup", collisionPoint, InventoryEnums.ITEMS.BERRY)


	if is_instance_of(collider, Pickup):
		match collider.name:
			"Plank":
				print("collected plank")
				parentPlayer.inventory_array.append(InventoryEnums.ITEMS.WOOD)
				collider.queue_free()
				
			"Cobble":
				print("collected cobble")
				parentPlayer.inventory_array.append(InventoryEnums.ITEMS.STONE)
				collider.queue_free()
				
			"Berry":
				print("collected berry")
				parentPlayer.inventory_array.append(InventoryEnums.ITEMS.BERRY)
				collider.queue_free()
