class_name PlayerModel extends Node3D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var animation_tree: AnimationTree = $AnimationTree

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if not animation_tree:
		push_error("PlayerModel: AnimationTreeStateMaschine not found")
		return
	animation_tree.active = true
	animation_tree["parameters/BlendSpace1D/blend_position"] = 0.0

func _get_state_machine() -> AnimationNodeStateMachinePlayback:
	return animation_tree["parameters/playback"] as AnimationNodeStateMachinePlayback
	
func start_attacking() -> void:
	animation_tree["parameters/OneShot/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	
func set_movement_speed(val: float) -> void:
	if val > 0:
		print(str("MovementSpeed ", val))
	animation_tree["parameters/BlendSpace1D/blend_position"] = clamp(0, val, 1)
	
