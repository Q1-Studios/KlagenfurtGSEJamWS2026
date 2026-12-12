extends CharacterBody3D
class_name Player

signal health_update(health: float)
signal endurance_update(endurance: float)

@export_category("Misc")
@export var player_number: int = 1;
@export var active_hand: InventoryEnums.ITEMS

@export_category("Movement")
@export var movement_speed: float = 4.0
@export var sprint_multiplier: float = 1.5
@export var base_endurance: float = 100
@export var endurance_decline: float = 20.0
@export var endurance_increase: float = 5.0
@export var regain_endurance_cooldown_sec: float = 1.0

@export_category("Health")
@export var base_health: float = 100.0

@onready var childRayCast = $PlayerRaycast
@onready var regain_endurance_timer: Timer = $RegainEnduranceTimer
@onready var inventory_array = []


var playerId: String = str("player", player_number);
var health: float
var endurance: float

func _ready() -> void:
	playerId = str("player", player_number)
	active_hand = InventoryEnums.ITEMS.EMPTY
	health = base_health
	endurance = base_endurance
	regain_endurance_timer.timeout.connect(_on_regain_endurance_timer_timeout)
	regain_endurance_timer.start(regain_endurance_cooldown_sec)
	#print(active_hand, " player call")

func _physics_process(delta: float) -> void:
	
	if not is_downed():
		move_player(delta)
	get_input_Interaction()
	print_inventory()
	
func move_player(delta: float) -> void:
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

	if is_sprinting() and endurance > 0:
		regain_endurance_timer.stop()
		velocity.x = velocity.x * sprint_multiplier
		velocity.z = velocity.z * sprint_multiplier
		update_endurance(-endurance_decline * delta)
	elif regain_endurance_timer.is_stopped():
		regain_endurance_timer.start(regain_endurance_cooldown_sec)

	move_and_slide()
	
func get_input_dir() -> Vector2:
	return Input.get_vector(
		str(playerId, "_down"),
		str(playerId, "_up"),  
		str(playerId, "_left"),
		str(playerId, "_right")
	)
	
func is_sprinting() -> bool:
	return Input.is_action_pressed("%s_sprint" % playerId)

func take_damage(dmg: float) -> void:
	update_health(-dmg)
	if is_downed():
		print("Player %s down" % playerId)
		rotate_z(deg_to_rad(90))
		
func update_health(val: float) -> void:
	health = clamp(0, health + val, base_health)
	health_update.emit(health)
	
func is_downed() -> bool:
	return health <= 0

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

func update_endurance(val: float) -> void:
	endurance = clamp(0, endurance + val, base_endurance)
	endurance_update.emit(endurance)
	#print("%s Endurance: %s" % [playerId, str(endurance)])

func _on_regain_endurance_timer_timeout() -> void:
	update_endurance(endurance_increase)
