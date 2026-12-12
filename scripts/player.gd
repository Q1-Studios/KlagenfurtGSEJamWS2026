extends CharacterBody3D
class_name Player

@export var player_number: int = 1;

@onready var childRayCast = $PlayerRaycast

@onready var inventory_array = []

@export var active_hand: InventoryEnums.ITEMS


const SPEED = 5.0

var playerId: String = str("player", player_number);

func _ready() -> void:
	playerId = str("player", player_number)
	active_hand = InventoryEnums.ITEMS.EMPTY
	#print(active_hand, " player call")

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := get_input_dir()
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	get_input_Interaction()
	print_inventory()
	
func get_input_dir() -> Vector2:
	return Input.get_vector(
		str(playerId, "_down"),
		str(playerId, "_up"),  
		str(playerId, "_left"),
		str(playerId, "_right")
	)

func get_input_Interaction() -> void:
	if Input.is_action_pressed(str(playerId, "_interact")):
		childRayCast.set_enabled(true)
	else: 
		childRayCast.set_enabled(false)

func print_inventory() -> void:
	# please add player 2/ general multiplayer support
	if Input.is_action_pressed("inventory"):
		for x in inventory_array:
			print(InventoryEnums.ITEMS.keys()[x])
