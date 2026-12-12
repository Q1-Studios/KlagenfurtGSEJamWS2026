extends CharacterBody3D
class_name Player

@export_category("Misc")
@export var player_number: int = 1;
@export var active_hand: InventoryEnums.ITEMS

@export_category("Movement")
@export var movement_speed: float = 4.0
@export var sprint_multiplier: float = 1.5

@export_category("Health")
@export var base_health: float = 100.0


@onready var childRayCast = $PlayerRaycast
@onready var inventory_array = []

var playerId: String = str("player", player_number);
var health: float

func _ready() -> void:
	playerId = str("player", player_number)
	active_hand = InventoryEnums.ITEMS.EMPTY
	health = base_health
	#print(active_hand, " player call")

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := get_input_dir()
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed
	else:
		velocity.x = move_toward(velocity.x, 0, movement_speed)
		velocity.z = move_toward(velocity.z, 0, movement_speed)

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

func take_damage(dmg: float) -> void:
	health = max(0, health - dmg)
	
	if health <= 0:
		print("Player %s down" % playerId)
		queue_free()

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
