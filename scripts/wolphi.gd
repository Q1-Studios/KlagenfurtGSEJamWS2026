extends CharacterBody3D
class_name Wolphi

@onready var navgiationAgent = $NavigationAgent3D

enum { PATROLLING, CHASING, ATTACKING }

var current_state = PATROLLING
var target_player: Player = null
const SPEED = 4.0


func _physics_process(delta: float) -> void:
	match current_state:
		PATROLLING:
			patrol(delta)
		CHASING:
			chase_player(delta)
		ATTACKING:
			attack_player(delta)

	
	
func patrol(delta: float) -> void:
	#TODO: How does the idle patrolling look like?
	return;
	
func chase_player(delta: float) -> void:
	if not target_player or not is_instance_valid(target_player):
		current_state = PATROLLING
		return;
		
	
	
	pass;
	
func attack_player(delta: float) -> void:
	pass;
	


func _on_shape_cast_3d_child_entered_tree(node: Node) -> void:
	#TODO: Check if player entered and follow player
	if current_state == PATROLLING and not target_player and node is Player:
		print("Player detected! Switching to chase mode") 
		target_player = node as Player
		current_state = CHASING


func _on_shape_cast_3d_child_exiting_tree(node: Node) -> void:
	#TODO: Check if player exited and return to patrolling
	pass # Replace with function body.
