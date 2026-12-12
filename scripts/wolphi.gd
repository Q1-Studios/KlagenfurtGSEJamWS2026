extends CharacterBody3D
class_name Wolphi

@onready var navgiation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var player_detection_cast: ShapeCast3D = $PlayerDetectionCast

enum { PATROLLING, CHASING, ATTACKING }

const SPEED: float = 0.75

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
	
	match current_state:
		PATROLLING:
			patrol(delta)
		CHASING:
			chase_player(delta)
		ATTACKING:
			attack_player(delta)

	
	
func patrol(_delta: float) -> void:
	#TODO: How does the idle patrolling look like?
	velocity = patrol_vector.normalized() * SPEED
	look_at(global_position + velocity)
	move_and_slide()
	
func chase_player(_delta: float) -> void:
	target_player = get_target_player()
	if not target_player or not is_instance_valid(target_player):
		print("Player lost! Switching to patrol mode")
		target_player = null
		current_state = PATROLLING
		return;	
	
	# Navigation
	navgiation_agent.target_position = target_player.global_position
	var next_nav_point = navgiation_agent.get_next_path_position()
	velocity = (next_nav_point - global_position) * SPEED
	
	# Rotation
	var look_direction = Vector3(
		target_player.global_position.x, 
		global_position.y, 
		target_player.global_position.z
	);
	
	look_at(look_direction)
	
	move_and_slide()
	
func attack_player(_delta: float) -> void:
	pass;
	
func _on_player_detection_area_body_entered(body: Node3D) -> void:
	if current_state == PATROLLING and not target_player and body is Player:
		print("Player detected! Switching to chase mode") 
		target_player = body as Player
		current_state = CHASING


func _on_player_detection_area_body_exited(body: Node3D) -> void:
	if body == target_player and not get_target_player():
		print("Player lost! Switching to patrol mode")
		target_player = null;
		current_state = PATROLLING
		
		
func get_target_player() -> Player:
	if not is_inside_tree() || not is_instance_valid(player_detection_cast):
		return null
	
	player_detection_cast.force_shapecast_update()
	
	if not player_detection_cast.is_colliding():
		return null;
	
	var potential_new_target: Player = null
	for i in range(player_detection_cast.get_collision_count()):
		var collider = player_detection_cast.get_collider(i)
		print("Colliding with %s" % collider.get_class())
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
		


func _on_collision_detection_area_body_entered(_body: Node3D) -> void:
	if current_state == PATROLLING:
		patrol_vector = patrol_vector * -1
