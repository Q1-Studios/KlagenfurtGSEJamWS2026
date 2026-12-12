extends CharacterBody3D
class_name Player

signal health_update(health: float)
signal endurance_update(endurance: float)

@export_category("Misc")
@export var player_number: int = 1;
@export var active_hand: InventoryEnums.ITEMS

@export_category("Movement")
@export var movement_speed: float = 8.0
@export var sprint_multiplier: float = 2.0
@export var rotation_speed: float = TAU * 2

@export_category("Health")
@export var base_health: float = 100.0
@export var base_endurance: float = 100
@export var endurance_decline: float = 20.0
@export var endurance_increase: float = 5.0
@export var regain_endurance_cooldown_sec: float = 1.0

@onready var childRayCast = $PlayerRaycast
@onready var regain_endurance_timer: Timer = $RegainEnduranceTimer
@onready var player_model: PlayerModel = $PlayerChar

@onready var inventory_array = [Vector2(1.0, 1.0)]


var playerId: String = str("player", player_number);
var health: float
var endurance: float

func _ready() -> void:
	playerId = str("player", player_number)
	active_hand = InventoryEnums.ITEMS.AXE
	health = base_health
	endurance = base_endurance
	regain_endurance_timer.timeout.connect(_on_regain_endurance_timer_timeout)
	regain_endurance_timer.start(regain_endurance_cooldown_sec)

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
	
	var movement_direction = Vector2(velocity.x, -velocity.z)
	var horizontal_velocity: float = movement_direction.length()
	if not is_downed():
		var relative_velocity: float = horizontal_velocity / (movement_speed * sprint_multiplier)
		player_model.set_movement_speed(relative_velocity)
	else:
		player_model.set_movement_speed(0)

	# Rotation
	if horizontal_velocity > 0:
		player_model.rotation.y = rotate_toward(player_model.rotation.y, movement_direction.angle(), rotation_speed * delta)
		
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
		player_model.animation_tree.active = false
		rotate_z(deg_to_rad(90))
		rotate_x(deg_to_rad(-90))
		
func update_health(val: float) -> void:
	health = clamp(0, health + val, base_health)
	health_update.emit(health)
	
func is_downed() -> bool:
	return health <= 0

func get_input_Interaction() -> void:
	if Input.is_action_pressed(str(playerId, "_interact")):
		childRayCast.set_enabled(true)
		player_model.start_attacking()
	else: 
		childRayCast.set_enabled(false)

func print_inventory() -> void:
	# please add player 2/ general multiplayer support
	if Input.is_action_pressed("inventory"):
		print(inventory_array.size())
		for itemTuple in inventory_array:
			#print(InventoryEnums.ITEMS.keys()[itemTuple.x])
			print(InventoryEnums.ITEMS.keys()[itemTuple.x], " count ", itemTuple.y)

func update_endurance(val: float) -> void:
	endurance = clamp(0, endurance + val, base_endurance)
	endurance_update.emit(endurance)
	#print("%s Endurance: %s" % [playerId, str(endurance)])

func _on_regain_endurance_timer_timeout() -> void:
	update_endurance(endurance_increase)
