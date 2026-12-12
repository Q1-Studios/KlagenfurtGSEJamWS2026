extends Node3D

@export var terrain_noise_texture: NoiseTexture2D
@export var rock_noise_texture: NoiseTexture2D
@export var wood_noise_texture: NoiseTexture2D
@export var bush_noise_texture: NoiseTexture2D
@export var healing_noise_texture: NoiseTexture2D

var terrain_noise: Noise
var rock_noise: Noise
var wood_noise: Noise
var bush_noise: Noise
var healing_noise: Noise

var width: int = 30
var length: int = 120

var hut_position: Vector3i
var start_position: Vector3i

@export var water_threshhold = -0.1
@export var indestructible_percentage = 0.1
@export var rock_threshhold = 0.1
@export var wood_threshhold = 0.1
@export var bush_threshhold = 0.1
@export var healing_thresshold = 0.1
@export var replace = false

var safe_path
var safe_tiles: Array[Vector3i]
var water_tiles: Array[Vector3i]
var indestructible_tiles: Array[Vector3i]
var rock_tiles: Array[Vector3i]
var wood_tiles: Array[Vector3i]
var bush_tiles: Array[Vector3i]
var healing_tiles: Array[Vector3i]

@onready var grid_map: GridMap = $GridMap

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	terrain_noise = terrain_noise_texture.noise
	rock_noise = rock_noise_texture.noise
	wood_noise = wood_noise_texture.noise
	bush_noise = bush_noise_texture.noise
	healing_noise = healing_noise_texture.noise
	
	start_position = Vector3i(randi_range(1, width-1), 1, randi_range(2, 5))
	
	hut_position = Vector3i(randi_range(1, width-1), 1, randi_range(length-5, length-2))
	safe_path = $PathGenerator.generate_path(Vector2i(length, width), Vector2i(start_position[2], start_position[0]), Vector2i(hut_position[2], hut_position[0]), 30)
	
	generate_world(1)
	place_objects()
	
func _process(_delta: float) -> void:
	if replace:
		replace = false
		water_tiles = []
		indestructible_tiles = []
		grid_map.clear()
		generate_world(1)
		place_objects()
	
func generate_world(difficulty_modifier: float):
	# Generate goal hut
		# z -> len - (2 <-> 5)
		# x -> random
	#hut_position = Vector3i(randi_range(1, width-1), 1, randi_range(length-5, length-2))
	
	# guaranteed path
		# biased random walk + 1 buffer around protected
	#var safe_path = $PathGenerator.generate_path(Vector2i(length, width), Vector2i(start_position[2], start_position[0]), Vector2i(hut_position[2], hut_position[0]), 30)
	#print(safe_path)
	for tile in safe_path:
		for dx in [0, 1]:
			for dz in [0, 1]:
				var safe_tile = Vector3i(tile[1]+dx, 0, tile[0]+dz)
				#var safe_tile = Vector3i(tile[1], 0, tile[0])
				if safe_tile not in safe_tiles:
					safe_tiles.append(safe_tile)
	
	
	# hard blocks + water (count water tiles and ensure resources to cross on protected path)
		# -> 2d perlin or simplex noise (low frequency)
	
	var noise_arr = []
	var rock_noise_arr = []
	var wood_noise_arr = []
	var bush_noise_arr = []
	var healing_noise_arr = []
	
	
	for x in range(0, length):
		for y in range(0, width):
			var noise_val = terrain_noise.get_noise_2d(x, y)
			noise_arr.append(noise_val)
			rock_noise_arr.append(rock_noise.get_noise_2d(x, y))
			wood_noise_arr.append(wood_noise.get_noise_2d(x, y))
			bush_noise_arr.append(bush_noise.get_noise_2d(x, y))
			healing_noise_arr.append(healing_noise.get_noise_2d(x, y))
	
	var noise_min = noise_arr.min()
	var noise_diff = noise_arr.max()-noise_min
	#print(noise_arr.min())
	#print(noise_arr.max())
	
	for x in range(0, length):
		for y in range(0, width):
			var noise = noise_arr[width*x + y]
			#if noise < noise_min + (noise_diff*water_threshhold):
			if noise < water_threshhold:
				water_tiles.append(Vector3i(y, 0, x))
			
			#if noise > noise_min + noise_diff - (noise_diff * indestructible_percentage * difficulty_modifier):
			if noise > indestructible_percentage:
				indestructible_tiles.append(Vector3i(y, 1, x))
				
			if rock_noise_arr[width*x + y] > rock_threshhold:
				rock_tiles.append(Vector3i(y, 1, x))

			if wood_noise_arr[width*x + y] > wood_threshhold:
				wood_tiles.append(Vector3i(y, 1, x))				

			if bush_noise_arr[width*x + y] > bush_threshhold:
				bush_tiles.append(Vector3i(y, 1, x))
				
			if healing_noise_arr[width*x + y] > healing_thresshold:
				healing_tiles.append(Vector3i(y, 1, x))
				
		
	
	# resources
		# noise layer -> check resources for final resource count, add more if neccessar
		# high frequency

func place_objects():
	var safe_id: int = grid_map.mesh_library.find_item_by_name("ziglane")
	var water_id: int = grid_map.mesh_library.find_item_by_name("hole1")
	var indestructible_id: int = grid_map.mesh_library.find_item_by_name("capflat")
	var rock_id = grid_map.mesh_library.find_item_by_name("bridgelane")
	var wood_id = grid_map.mesh_library.find_item_by_name("pondlane")
	var bush_id = grid_map.mesh_library.find_item_by_name("cap")
	var healing_id = grid_map.mesh_library.find_item_by_name("hole2")
	var floor = grid_map.mesh_library.find_item_by_name("4way")
	
	# TODO: fix ordering otherwise overrides
	for tile in rock_tiles: 
		grid_map.set_cell_item(tile, rock_id)
		grid_map.set_cell_item(tile-Vector3i.UP, floor)
	
	for tile in wood_tiles: 
		grid_map.set_cell_item(tile, wood_id)
		grid_map.set_cell_item(tile-Vector3i.UP, floor)
	
	for tile in bush_tiles:
		grid_map.set_cell_item(tile, bush_id)
		grid_map.set_cell_item(tile-Vector3i.UP, floor)
	
	for tile in healing_tiles:
		grid_map.set_cell_item(tile, healing_id)
		grid_map.set_cell_item(tile-Vector3i.UP, floor)
	
	for tile in water_tiles:
		grid_map.set_cell_item(tile, water_id)
		grid_map.set_cell_item(tile+Vector3i.UP, grid_map.INVALID_CELL_ITEM)
	
	for tile in indestructible_tiles:
		grid_map.set_cell_item(tile, indestructible_id)

	for tile in safe_tiles:
		grid_map.set_cell_item(tile, safe_id)
		if grid_map.get_cell_item(tile+Vector3i.UP) == indestructible_id:
			grid_map.set_cell_item(tile+Vector3i.UP, grid_map.INVALID_CELL_ITEM)
	
		

	$Player2.position = grid_map.map_to_local(start_position) #+ Vector3i.UP*2
	$Player.position = grid_map.map_to_local(hut_position) #+ Vector3i.UP*2
