extends Beast
class_name Wolphi

@export_category("Movement")
@export var PATROL_SPEED: float = 2.0
@export var CHASE_SPEED: float = 4.0
@export var ROTATION_SPEED: float = 8.0

@export_category("Attack")
@export var DAMAGE: float = 34.0
@export var ATTACK_RANGE: float = 2.0
@export var ATTACK_COOLDOWN_SEC: float = 0.75

@export_category("Health")
@export var BASE_HEALTH: float = 100.0

@onready var navgiation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var player_detection_cast: ShapeCast3D = $PlayerDetectionCast
@onready var attack_cooldown_timer: Timer = $AttackCooldown

enum { PATROLLING, CHASING, ATTACKING }

var current_state = PATROLLING
var target_player: Player = null
var patrol_vector: Vector3
var health: float


func _ready() -> void:
	patrol_vector = get_initial_patrol_vector()
	health = BASE_HEALTH
	attack_cooldown_timer.one_shot = true
	attack_cooldown_timer.start(ATTACK_COOLDOWN_SEC)
	
func get_initial_patrol_vector() -> Vector3:
	var num = randi() % 100
	if num < 25:
		return Vector3.FORWARD
	elif num < 50:
		return Vector3.RIGHT
	elif num < 75:
		return Vector3.BACK
	else:
		return Vector3.LEFT

func _physics_process(delta: float) -> void:
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	#check if player is in target	
	target_player = get_target_player()
	
	match current_state:
		PATROLLING:
			patrol(delta)
		CHASING:
			chase_player(delta)
		ATTACKING:
			attack_player(delta)

	
	
func patrol(delta: float) -> void:
	if is_target_player_visible():
		current_state = CHASING
	
	velocity = patrol_vector.normalized() * PATROL_SPEED
	rotation.y = lerp_angle(rotation.y, atan2(-velocity.x, -velocity.z), delta * ROTATION_SPEED)
	move_and_slide()
	
func chase_player(delta: float) -> void:
	if not target_player or not is_instance_valid(target_player) or not is_target_player_visible():
		print("Player lost! Switching to patrol mode")
		target_player = null
		current_state = PATROLLING
		return;	
	
	if is_target_player_within_attack_range():
		current_state = ATTACKING
	
	# Navigation
	navgiation_agent.target_position = target_player.global_position
	var next_nav_point = navgiation_agent.get_next_path_position()
	velocity = (next_nav_point - global_position).normalized() * CHASE_SPEED
	
	# Rotation
	rotation.y = lerp_angle(rotation.y, atan2(-velocity.x, -velocity.z), delta * ROTATION_SPEED)
	move_and_slide()
	
func attack_player(_delta: float) -> void:
	if not is_target_player_within_attack_range() or target_player.is_downed():
		current_state = CHASING
		return
		
	if target_player.is_downed():
		current_state = PATROLLING
		return
	
	if not attack_cooldown_timer.is_stopped():
		return
	
	print("Attacking player for %s damage" % str(DAMAGE))
	target_player.take_damage(DAMAGE)
	attack_cooldown_timer.start(ATTACK_COOLDOWN_SEC)
		
		
func get_target_player() -> Player:
	if not is_inside_tree() or not is_instance_valid(player_detection_cast):
		return null
	
	player_detection_cast.force_shapecast_update()
	
	if not player_detection_cast.is_colliding():
		return null;
	
	var potential_new_target: Player = null
	for i in range(player_detection_cast.get_collision_count()):
		var collider = player_detection_cast.get_collider(i)
		if not collider:
			continue;
			
		if target_player == collider and not target_player.is_downed():
			# targeted player still visible,  so keep chasing
			return target_player	
			
		if collider is Player and not (collider as Player).is_downed():
			# collides with another player, so update targeted player
			potential_new_target = collider
		
	# if another player in sight, turn to him
	return potential_new_target

func is_target_player_visible() -> bool:
	if not target_player or not is_instance_valid(target_player) or target_player.is_downed():
		return false
	
	# spawn single ray cast to see if player is still visible
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, target_player.global_position)
	var result = space_state.intersect_ray(query)
	
	if not result:
		return false
		
	var collider = result["collider"]
	if not collider is Player:
		return false
		
	return true

func is_target_player_within_attack_range() -> bool:
	if not target_player or not is_instance_valid(target_player):
		return false
	
	return global_position.distance_to(target_player.global_position) <= ATTACK_RANGE
	
func _on_collision_detection_area_body_entered(body: Node3D) -> void:
	if current_state == PATROLLING:
		if body is Player and not (body as Player).is_downed():
			return;
		
		patrol_vector = patrol_vector * -1
