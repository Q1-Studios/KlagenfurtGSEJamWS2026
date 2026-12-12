extends CharacterBody3D
class_name Wolphi

@onready var navgiation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var player_detection_cast: ShapeCast3D = $PlayerDetectionCast

enum { PATROLLING, CHASING, ATTACKING }

const PATROL_SPEED: float = 2.0
const CHASE_SPEED: float = 4.0
const ROTATION_SPEED = 8.0

var current_state = PATROLLING
var target_player: Player = null
var patrol_vector: Vector3


func _ready() -> void:
	patrol_vector = get_initial_patrol_vector()
	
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
	
	# Navigation
	navgiation_agent.target_position = target_player.global_position
	var next_nav_point = navgiation_agent.get_next_path_position()
	velocity = (next_nav_point - global_position).normalized() * CHASE_SPEED
	
	# Rotation
	rotation.y = lerp_angle(rotation.y, atan2(-velocity.x, -velocity.z), delta * ROTATION_SPEED)
	move_and_slide()
	
func attack_player(_delta: float) -> void:
	pass;
		
		
func get_target_player() -> Player:
	if not is_inside_tree() || not is_instance_valid(player_detection_cast):
		return null
	
	player_detection_cast.force_shapecast_update()
	
	if not player_detection_cast.is_colliding():
		return null;
	
	var potential_new_target: Player = null
	for i in range(player_detection_cast.get_collision_count()):
		var collider = player_detection_cast.get_collider(i)
		if not collider:
			continue;
			
		if target_player == collider:
			# targeted player still visible,  so keep chasing
			return target_player	
			
		if collider is Player:
			# collides with another player, so update targeted player
			potential_new_target = collider
		
	# if another player in sight, turn to him
	return potential_new_target

func is_target_player_visible() -> bool:
	
	if not target_player:
		return false
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, target_player.global_position)
	var result = space_state.intersect_ray(query)
	
	if not result:
		return false
		
	var collider = result["collider"]
	print(str("Hit a point with ray cast: ", collider.get_class()))
	
	if not collider is Player:
		return false
		
	return true
		
	


func _on_collision_detection_area_body_entered(body: Node3D) -> void:
	if current_state == PATROLLING and not body is Player:
		patrol_vector = patrol_vector * -1
