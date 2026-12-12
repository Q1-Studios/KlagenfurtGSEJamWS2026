class_name Player_Camera extends Camera3D

@export_category("Offset")
@export var camera_offset: Vector3 = Vector3(10, 0, 10)

@export_category("Movement")
@export var lerp_speed: float = 0.5

var players: Array[Player] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for player in get_tree().get_nodes_in_group("Players"):
		players.append(player as Player)
	
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(_delta: float) -> void:
	var pos_x: float = 0.0
	var pos_z: float = 0.0
	
	for player in players:
		pos_x += player.global_position.x
		pos_z += player.global_position.z
	pos_x /= players.size()
	pos_z /= players.size()
	
	var camera_position = Vector3(pos_x, global_position.y, pos_z) - camera_offset
	global_position = global_position.lerp(camera_position, lerp_speed)
	
