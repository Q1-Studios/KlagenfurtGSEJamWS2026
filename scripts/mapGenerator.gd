extends Node3D

@export var terrain_nose_texture: NoiseTexture2D
var terrain_nose: Noise

@export var width: int = 30
@export var length: int = 120

var hut_position: Vector3i
var start_position: Vector3i

var safe_tiles: Array[Vector3i]

@onready var grid_map: GridMap = $GridMap

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	terrain_nose = terrain_nose_texture.noise
	
	start_position = Vector3i(randi_range(1, width-1), 1, randi_range(2, 5))
	generate_world()
	place_objects()
	
func generate_world():
	# Generate goal hut
		# z -> len - (2 <-> 5)
		# x -> random
		hut_position = Vector3i(randi_range(1, width-1), 1, randi_range(length-5, length-2))
	
	# guaranteed path
		# biased random walk + 1 buffer around protected
		var safe_path = $PathGenerator.generate_path(Vector2i(length, width), Vector2i(start_position[2], start_position[0]), Vector2i(hut_position[2], hut_position[0]), 30)
		print(safe_path)
		for tile in safe_path:
			for dx in [0, 1]:
				for dz in [0, 1]:
					var safe_tile = Vector3i(tile[1]+dx, 0, tile[0]+dz)
					#var safe_tile = Vector3i(tile[1], 0, tile[0])
					if safe_tile not in safe_tiles:
						safe_tiles.append(safe_tile)
	
	
	# hard blocks + water (count water tiles and ensure resources to cross on protected path)
		# -> 2d perlin or simplex noise (low frequency)
	
	# resources
		# noise layer -> check resources for final resource count, add more if neccessar
		# high frequency


func place_objects():
	var item_id: int = grid_map.mesh_library.find_item_by_name("ziglane")

	for tile in safe_tiles:
		grid_map.set_cell_item(tile, item_id)
		
	print(start_position)
	print(start_position in safe_tiles)
	print(safe_tiles)
	
	$Player2.position = grid_map.map_to_local(start_position) #+ Vector3i.UP*2
	$Player.position = grid_map.map_to_local(hut_position) #+ Vector3i.UP*2
	print($Player2.position)
