extends RayCast3D

var parentPlayer
var heldItem

var INVENTORY_MAX_SIZE: int = 3
var currentInvSize: int
var playerInv: Array

var DAMAGE_AMOUNT: int = 10
signal damageResource(DAMAGE_AMOUNT, enumType)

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
	
	print(collider)
	
	if parentPlayer.active_hand == null:
		print("active hand was null (This print is in raycast)")
		return
	
	match parentPlayer.active_hand:
		InventoryEnums.ITEMS.PICKAXE:
			if collider is Rock:
				(collider as Rock).damage_self(DAMAGE_AMOUNT)
				#emit_signal("damageResource", DAMAGE_AMOUNT, InventoryEnums.ITEMS.STONE)
				
		InventoryEnums.ITEMS.AXE:
			if collider is OurTree:
				(collider as OurTree).damage_self(DAMAGE_AMOUNT)
				#emit_signal("damageResource", DAMAGE_AMOUNT, InventoryEnums.ITEMS.WOOD)
				
		_:
			if collider is BerryBush:
				#emit_signal("damageResource", DAMAGE_AMOUNT, InventoryEnums.ITEMS.BERRY)
				(collider as BerryBush).damage_self(DAMAGE_AMOUNT)



	if is_instance_of(collider, Pickup):
		match collider.name:
			"Plank":
				print("collected plank")
				pickupItem(InventoryEnums.ITEMS.WOOD)
				collider.queue_free()
				
			"Cobble":
				print("collected cobble")
				pickupItem(InventoryEnums.ITEMS.STONE)
				collider.queue_free()
				
			"Berry":
				print("collected berry")
				pickupItem(InventoryEnums.ITEMS.BERRY)
				collider.queue_free()


func pickupItem(pickupEnum):
	playerInv = parentPlayer.inventory_array
	currentInvSize = playerInv.size()
	print("current inv size = ", currentInvSize)
	if currentInvSize >= INVENTORY_MAX_SIZE:
		return

	var itemTuple = Vector2(pickupEnum, 1)
	var itemTuplePos: int = 0
	for tuple in playerInv:
		if tuple.x == pickupEnum:
			print("looking at item ", tuple)
			tuple.y = tuple.y + 1
			print("updated item ", tuple)
			itemTuple = tuple
			break
		itemTuplePos = itemTuplePos + 1
	playerInv.remove_at(itemTuplePos)
	playerInv.append(itemTuple)
