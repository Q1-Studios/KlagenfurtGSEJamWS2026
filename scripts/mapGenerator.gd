extends Node3D

enum Tile { FLOOR, WATER, INDESTRUCTIBLE, TREE, STONE, BUSH, HEALING, COAL, IRON, HUT }

const NEIGHBORS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

@export_group("General")
@export var map_seed: int = 0 # 0 -> random seed
@export var difficulty: float = 1
@export var hut_size: float = 5
@export var auto_generate := true
@export var replace := false # debug regenerate map
@export var debug_print := false 

@export_group("Noise frequencies")
@export var lake_frequency := 0.05
@export var mountain_frequency := 0.055
@export var cluster_frequency := 0.05
@export var density_frequency := 0.22
@export var river_frequency := 0.07

@export_group("Water")
@export_range(0.0, 0.3) var lake_coverage_min := 0.03
@export_range(0.0, 0.3) var lake_coverage_max := 0.08
@export var min_lake_size := 6
@export var river_count_min := 1
@export var river_count_max := 3
@export var river_width_min := 1
@export var river_width_max := 3
@export var river_wobble := 6.0
@export var river_min_spacing := 25
@export var water_free_rows := 10 # no water this close to start / goal

@export_group("Indestructible")
@export_range(0.0, 1.0) var indestructible_base := 0.05 # land coverage at difficulty 0
@export_range(0.0, 1.0) var indestructible_per_difficulty := 0.05
@export_range(0.0, 1.0) var indestructible_max := 0.50
@export_range(0.0, 0.5) var stone_ring := 0.0 # stone ring around tountain

@export_group("Clusters")
@export_range(0.0, 1.0) var zone_split_a := 0.60 # A < split -> tree/bush side, else stone/? 
@export_range(0.0, 1.0) var zone_split_b := 0.62 # B < split -> tree/stone, else bush/?
@export_range(0.0, 0.5) var zoneBlendRange := 0.05 # width of the blended border
# D threshold, lower = denser
@export_range(0.0, 1.0) var tree_density := 0.3
@export_range(0.0, 1.0) var stone_density := 0.5
@export_range(0.0, 1.0) var bush_density := 0.5
@export_range(0.0, 1.0) var grassland_density := 0.8

@export_group("Rare resources")
@export_range(0.0, 1.0) var healing_in_bush_chance := 0.018
@export_range(0.0, 1.0) var healing_grassland_chance := 0.0005
@export_range(0.0, 1.0) var coal_chance := 0.25
@export var coal_min_depth := 1 # min distance from edge
@export_range(0.0, 1.0) var iron_chance := 0.2
@export var iron_min_depth := 2

@export_group("Bridges")
@export var bridge_wood := 2
@export var bridge_stone := 1
@export var resource_safety_factor := 1.5 

var width: int = 30
var length: int = 120

var hut_position: Vector3i
var start_position: Vector3i
var current_seed: int

var rng := RandomNumberGenerator.new()
var grid := PackedInt32Array() # Tile per cell, index = z * width + x
var safe := PackedByteArray() # 1 = on the safe path

var safe_path
var safe_tiles: Array[Vector3i]
var water_tiles: Array[Vector3i]
var indestructible_tiles: Array[Vector3i]
var rock_tiles: Array[Vector3i]
var wood_tiles: Array[Vector3i]
var bush_tiles: Array[Vector3i]
var healing_tiles: Array[Vector3i]
var coal_tiles: Array[Vector3i]
var iron_tiles: Array[Vector3i]
var hut_tiles: Array[Vector3i]

@onready var grid_map: GridMap = $GridMap


func _ready() -> void:
	if auto_generate:
		regenerate()


func _process(_delta: float) -> void:
	if replace:
		replace = false
		regenerate()


func new_level(new_difficulty: float, new_seed: int = 0) -> void:
	difficulty = new_difficulty
	map_seed = new_seed
	regenerate()


func regenerate() -> void:
	generate_world(difficulty)
	placeTiles()
	if debug_print:
		print(mapToString())
		print(getStats())


func generate_world(difficulty_modifier: float) -> void:
	current_seed = map_seed if map_seed != 0 else randi() % 1000000 + 1
	rng.seed = current_seed
	seed(current_seed) 

	var n := width * length
	grid.resize(n)
	grid.fill(Tile.FLOOR)
	safe.resize(n)
	safe.fill(0)

	start_position = Vector3i(rng.randi_range(1, width - 2), 1, rng.randi_range(2, 5))
	_generateSafePath()
	_generateWater()
	_generateMountains(difficulty_modifier)
	_generateClusters()
	_generateRareResources()
	_clearSpawnArea()
	_ensureResources()
	_mergeTileLists()



func _getid(x: int, z: int) -> int:
	return z * width + x


func _inBounds(x: int, z: int) -> bool:
	return x >= 0 and x < width and z >= 0 and z < length


func _createNoise(seed_offset: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = current_seed + seed_offset
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	noise.fractal_octaves = octaves
	return noise


func _ranked(noise: Noise) -> PackedFloat32Array:
	var n := width * length
	var values := PackedFloat32Array()
	values.resize(n)
	for z in length:
		for x in width:
			values[_getid(x, z)] = noise.get_noise_2d(x, z)
	var order := range(n)
	order.sort_custom(func(a, b): return values[a] < values[b])
	var ranked := PackedFloat32Array()
	ranked.resize(n)
	for r in n:
		ranked[order[r]] = float(r) / (n - 1)
	return ranked


func _isNearSpawn(x: int, z: int, radius: int) -> bool:
	for p in [start_position, hut_position]:
		if absi(p.x - x) <= radius and absi(p.z - z) <= radius:
			return true
	return false



func _generateSafePath() -> void:
	hut_position = Vector3i(rng.randi_range(1, width - 2), 1, rng.randi_range(length - 5, length - 2))
	safe_path = $PathGenerator.generate_path(
		Vector2i(length, width),
		Vector2i(start_position.z, start_position.x),
		Vector2i(hut_position.z, hut_position.x),
		30)
	for tile in safe_path: # tile = (z, x)
		for dx in [0, 1]:
			for dz in [0, 1]:
				var x: int = tile.y + dx
				var z: int = tile.x + dz
				if _inBounds(x, z):
					safe[_getid(x, z)] = 1



func _isWaterAllowed(z: int) -> bool:
	return z >= water_free_rows and z < length - water_free_rows


func _generateWater() -> void:
	var river_count := rng.randi_range(river_count_min, river_count_max)

	var coverage := rng.randf_range(lake_coverage_min, lake_coverage_max)
	if river_count == 0:
		coverage = maxf(coverage, (lake_coverage_min + lake_coverage_max) * 0.5)
	var lake_noise := _ranked(_createNoise(100, lake_frequency, 3))
	var candidates: Array = []
	for z in length:
		if _isWaterAllowed(z):
			for x in width:
				candidates.append(_getid(x, z))
	candidates.sort_custom(func(a, b): return lake_noise[a] < lake_noise[b])
	for k in int(candidates.size() * coverage):
		grid[candidates[k]] = Tile.WATER
	_removeSmallPuddles(Tile.WATER, min_lake_size)

	# rivers cross full width (force bridge)
	var centers: Array[int] = []
	var lo := water_free_rows + 3
	var hi := length - water_free_rows - 4
	for i in river_count:
		for attempt in 30:
			var c := rng.randi_range(lo, hi)
			if centers.all(func(o): return absi(o - c) >= river_min_spacing):
				centers.append(c)
				break
	var wobble := _createNoise(500, river_frequency, 2)
	for r in centers.size():
		var w := rng.randi_range(river_width_min, river_width_max)
		var prev_z0 := -1
		for x in width:
			var zc: float = centers[r] + wobble.get_noise_2d(x, r * 1000.0) * river_wobble * 2.0
			var z0 := roundi(zc - (w - 1) * 0.5)
			var z_from := z0 if prev_z0 < 0 else mini(z0, prev_z0)
			var z_to := z0 + w - 1 if prev_z0 < 0 else maxi(z0, prev_z0) + w - 1
			for z in range(z_from, z_to + 1):
				if _inBounds(x, z) and _isWaterAllowed(z):
					grid[_getid(x, z)] = Tile.WATER
			prev_z0 = z0


func _removeSmallPuddles(tile: Tile, min_size: int) -> void:
	var seen := PackedByteArray()
	seen.resize(width * length)
	for start in width * length:
		if grid[start] != tile or seen[start]:
			continue
		var blob: Array[int] = [start]
		seen[start] = 1
		var head := 0
		while head < blob.size():
			var i := blob[head]
			head += 1
			var x := i % width
			var z := i / width
			for d in NEIGHBORS:
				if _inBounds(x + d.x, z + d.y):
					var j := _getid(x + d.x, z + d.y)
					if grid[j] == tile and not seen[j]:
						seen[j] = 1
						blob.append(j)
		if blob.size() < min_size:
			for i in blob:
				grid[i] = Tile.FLOOR



func _generateMountains(difficulty_modifier: float) -> void:
	var mountain := _ranked(_createNoise(200, mountain_frequency, 3))
	var coverage := clampf(indestructible_base + indestructible_per_difficulty * difficulty_modifier,
		0.0, indestructible_max)

	var land_values: Array = []
	for i in width * length:
		if grid[i] != Tile.WATER:
			land_values.append(mountain[i])
	land_values.sort()
	var threshold: float = land_values[clampi(int((1.0 - coverage) * land_values.size()), 0, land_values.size() - 1)]
	if coverage <= 0.0:
		threshold = 2.0

	for z in length:
		for x in width:
			var i := _getid(x, z)
			if grid[i] == Tile.WATER:
				continue
			var m := mountain[i]
			if m >= threshold:
				# if on safe path change to stone
				grid[i] = Tile.STONE if safe[i] or _isNearSpawn(x, z, hut_size/2+3) else Tile.INDESTRUCTIBLE
			elif m >= threshold - stone_ring:
				grid[i] = Tile.STONE


func _blend(value: float, split: float) -> float:
	var distFromBorder := absf(value - split)
	if zoneBlendRange > 0.0 and distFromBorder < zoneBlendRange and rng.randf() < 0.5 * (1.0 - distFromBorder / zoneBlendRange):
		return 2.0 * split - value # 0.58 <-> 0.62
	return value


func _generateClusters() -> void:
	var a := _ranked(_createNoise(300, cluster_frequency, 2))
	var b := _ranked(_createNoise(400, cluster_frequency, 2))
	var d := _ranked(_createNoise(600, density_frequency, 2))

	for i in width * length:
		if grid[i] != Tile.FLOOR:
			continue
		var av := _blend(a[i], zone_split_a)
		var bv := _blend(b[i], zone_split_b)
		var dv := d[i]
		if av < zone_split_a and bv < zone_split_b:
			if dv > tree_density:
				grid[i] = Tile.TREE
		elif av >= zone_split_a and bv < zone_split_b:
			if dv > stone_density:
				grid[i] = Tile.STONE
		elif av < zone_split_a:
			if dv > bush_density:
				grid[i] = Tile.BUSH
		else:
			if dv > grassland_density:
				grid[i] = Tile.TREE if rng.randf() < 0.6 else Tile.BUSH


func _generateRareResources() -> void:
	var n := width * length

	var depth := PackedInt32Array()
	depth.resize(n)
	depth.fill(-1)
	var queue: Array[int] = []
	for i in n:
		if grid[i] != Tile.STONE and grid[i] != Tile.INDESTRUCTIBLE:
			depth[i] = 0
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var x := i % width
		var z := i / width
		for dir in NEIGHBORS:
			if _inBounds(x + dir.x, z + dir.y):
				var j := _getid(x + dir.x, z + dir.y)
				if depth[j] < 0:
					depth[j] = depth[i] + 1
					queue.append(j)

	for i in n:
		match grid[i]:
			Tile.STONE:
				if depth[i] >= iron_min_depth and rng.randf() < iron_chance:
					grid[i] = Tile.IRON
				elif depth[i] >= coal_min_depth and rng.randf() < coal_chance:
					grid[i] = Tile.COAL
			Tile.BUSH:
				if rng.randf() < healing_in_bush_chance:
					grid[i] = Tile.HEALING
			Tile.FLOOR:
				if rng.randf() < healing_grassland_chance:
					grid[i] = Tile.HEALING

func _clearSpawnArea() -> void:
	for z in length:
		for x in width:
			if _isNearSpawn(x, z, hut_size/2):
				grid[_getid(x, z)] = Tile.HUT
			elif _isNearSpawn(x, z, hut_size/2+1):
				grid[_getid(x, z)] = Tile.FLOOR


func _ensureResources() -> void:
	var crossings: Array = []
	var current: Array[int] = []
	for i in _min_bridge_route():
		if grid[i] == Tile.WATER:
			current.append(i)
		elif not current.is_empty():
			crossings.append(current)
			current = []

	var bridged := {}
	var bridges := 0
	for crossing in crossings:
		bridges += crossing.size()
		var region := _reachable(bridged)
		var wood := 0
		var stone := 0
		for i in width * length:
			if region[i]:
				if grid[i] == Tile.TREE:
					wood += 1
				elif grid[i] == Tile.STONE:
					stone += 1
		var want_wood := ceili(bridges * bridge_wood * resource_safety_factor)
		var want_stone := ceili(bridges * bridge_stone * resource_safety_factor)
		if debug_print:
			print("crossing of %d tiles: can reach wood %d/%d stone %d/%d" % [crossing.size(), wood, want_wood, stone, want_stone])
		if wood < want_wood:
			_growResource(region, Tile.TREE, want_wood - wood)
		if stone < want_stone:
			_growResource(region, Tile.STONE, want_stone - stone)
		for i in crossing:
			bridged[i] = true


# BFS from start to hut: land 0, water 1, indestructible -> no
func _min_bridge_route() -> Array[int]:
	var n := width * length
	var cost := PackedInt32Array()
	cost.resize(n)
	cost.fill(n)
	var parent := PackedInt32Array()
	parent.resize(n)
	parent.fill(-1)
	var s := _getid(start_position.x, start_position.z)
	var goal := _getid(hut_position.x, hut_position.z)
	cost[s] = 0
	var front: Array[int] = [s] # tiles reachable with current bridges
	var back: Array[int] = [] # tiles that need one more bridge
	while not front.is_empty() or not back.is_empty():
		if front.is_empty():
			front = back
			front.reverse()
			back = []
		var i: int = front.pop_back()
		var x := i % width
		var z := i / width
		for d in NEIGHBORS:
			if not _inBounds(x + d.x, z + d.y):
				continue
			var j := _getid(x + d.x, z + d.y)
			if grid[j] == Tile.INDESTRUCTIBLE:
				continue
			var step := 1 if grid[j] == Tile.WATER else 0
			if cost[i] + step < cost[j]:
				cost[j] = cost[i] + step
				parent[j] = i
				if step == 0:
					front.append(j)
				else:
					back.append(j)
	var route: Array[int] = []
	var i := goal
	while i != -1:
		route.append(i)
		i = parent[i]
	route.reverse()
	return route


func _reachable(bridged: Dictionary) -> PackedByteArray:
	var region := PackedByteArray()
	region.resize(width * length)
	var s := _getid(start_position.x, start_position.z)
	region[s] = 1
	var queue: Array[int] = [s]
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var x := i % width
		var z := i / width
		for d in NEIGHBORS:
			if _inBounds(x + d.x, z + d.y):
				var j := _getid(x + d.x, z + d.y)
				if region[j]:
					continue
				var t := grid[j]
				if t == Tile.INDESTRUCTIBLE or (t == Tile.WATER and not bridged.has(j)):
					continue
				region[j] = 1
				queue.append(j)
	return region



func _growResource(region: PackedByteArray, tile: Tile, amount: int) -> void:
	var preferedLocation: Array[int] = []
	var free: Array[int] = []
	for i in width * length:
		if not region[i] or grid[i] != Tile.FLOOR or _isNearSpawn(i % width, i / width, hut_size/2+1):
			continue
		free.append(i)
		for d in NEIGHBORS:
			var x := i % width + d.x
			var z := i / width + d.y
			if _inBounds(x, z) and grid[_getid(x, z)] == tile:
				preferedLocation.append(i)
				break
	var placed := 0
	while placed < amount:
		if preferedLocation.is_empty():
			free = free.filter(func(i): return grid[i] == Tile.FLOOR)
			if free.is_empty():
				return
			preferedLocation.append(free[rng.randi_range(0, free.size() - 1)])
		var k := rng.randi_range(0, preferedLocation.size() - 1)
		var i := preferedLocation[k]
		preferedLocation.remove_at(k)
		if grid[i] != Tile.FLOOR:
			continue
		grid[i] = tile
		placed += 1
		for d in NEIGHBORS:
			var x := i % width + d.x
			var z := i / width + d.y
			if _inBounds(x, z):
				var j := _getid(x, z)
				if region[j] and grid[j] == Tile.FLOOR and not _isNearSpawn(x, z, hut_size/2+1):
					preferedLocation.append(j)

func _mergeTileLists() -> void:
	for list in [
		safe_tiles, 
		water_tiles, 
		indestructible_tiles, 
		rock_tiles, 
		wood_tiles,
		bush_tiles, 
		healing_tiles, 
		coal_tiles, 
		iron_tiles,
		]:
		list.clear()
	var lists := {
		Tile.INDESTRUCTIBLE: indestructible_tiles, 
		Tile.TREE: wood_tiles, 
		Tile.STONE: rock_tiles,
		Tile.BUSH: bush_tiles, 
		Tile.HEALING: healing_tiles, 
		Tile.COAL: coal_tiles, 
		Tile.IRON: iron_tiles,
	}
	for z in length:
		for x in width:
			var i := _getid(x, z)
			if safe[i]:
				safe_tiles.append(Vector3i(x, 0, z))
			var t := grid[i]
			if t == Tile.WATER:
				water_tiles.append(Vector3i(x, 0, z))
			elif lists.has(t):
				lists[t].append(Vector3i(x, 1, z))


func placeTiles() -> void:
	grid_map.clear()
	var lib := grid_map.mesh_library
	
	var floor_id := lib.find_item_by_name("4way")
	var safe_id := lib.find_item_by_name("ziglane")
	var ids := {
		Tile.WATER: lib.find_item_by_name("hole1"),
		Tile.INDESTRUCTIBLE: lib.find_item_by_name("capflat"),
		Tile.STONE: lib.find_item_by_name("bridgelane"),
		Tile.TREE: lib.find_item_by_name("pondlane"),
		Tile.BUSH: lib.find_item_by_name("cap"),
		Tile.HEALING: lib.find_item_by_name("hole2"),
		Tile.COAL: lib.find_item_by_name("cornerbevel"),
		Tile.IRON: lib.find_item_by_name("cornersharp"),
		Tile.HUT: lib.find_item_by_name("skinnylane")
	}
	for z in length:
		for x in width:
			var i := _getid(x, z)
			var t := grid[i]
			var cell := Vector3i(x, 0, z)
			if t == Tile.WATER or t == Tile.HUT:
				grid_map.set_cell_item(cell, ids[t])
				continue
			grid_map.set_cell_item(cell, safe_id if safe[i] else floor_id)
			if t != Tile.FLOOR:
				grid_map.set_cell_item(cell + Vector3i.UP, ids[t])

	$Player2.position = grid_map.map_to_local(start_position)
	$Player.position = grid_map.map_to_local(hut_position)


func mapToString() -> String:
	var chars := {
		Tile.FLOOR: ".", 
		Tile.WATER: "~", 
		Tile.INDESTRUCTIBLE: "#", 
		Tile.TREE: "T",
		Tile.STONE: "o", 
		Tile.BUSH: "b", 
		Tile.HEALING: "+", 
		Tile.COAL: "c", 
		Tile.IRON: "i",
		Tile.HUT: "H"
	}
	var out := "seed %d\n" % current_seed
	for x in width:
		var row := ""
		for z in length:
			var i := _getid(x, z)
			if x == start_position.x and z == start_position.z:
				row += "S"
			elif x == hut_position.x and z == hut_position.z:
				row += "G"
			elif grid[i] == Tile.FLOOR and safe[i]:
				row += ":"
			else:
				row += chars[grid[i]]
		out += row + "\n"
	return out


func getStats() -> Dictionary:
	var counts := {}
	for t in Tile.keys():
		counts[t] = 0
	for t in grid:
		counts[Tile.keys()[t]] += 1
	return counts
