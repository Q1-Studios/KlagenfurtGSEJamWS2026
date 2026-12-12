extends Node3D

# Called when the node enters the scene tree for the first time.

@export var plankScene: PackedScene
@export var cobbleScene: PackedScene

func _ready() -> void:
	get_node("Player/PlayerRaycast").spawnPickup.connect(spawnPickup)
	pass # Replace with function body.

var playerPosition
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	playerPosition = get_node("Player").position

func spawnPickup(position, type) -> void:
	match type:
		InventoryEnums.ITEMS.WOOD:
			var newPlank = plankScene.instantiate()
			add_child(newPlank)
			newPlank.position = to_local(playerPosition)
		InventoryEnums.ITEMS.STONE:
			var newCobble = cobbleScene.instantiate()
			add_child(newCobble)
			newCobble.position = to_local(playerPosition)
	pass
