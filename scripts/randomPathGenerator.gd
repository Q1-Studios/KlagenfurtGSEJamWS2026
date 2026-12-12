class_name PathGenerator
extends Node2D

var astar_grid := AStarGrid2D.new()
var start: Vector2i
var end: Vector2i
var path_blocking_chance: int
var path: Array[Vector2i] = []
var open := {}          

func _ready():
	return
	generate_path(Vector2i(120, 30), Vector2i(0, 0), Vector2i(110, 0), 30)
	showPath()

func generate_path(grid: Vector2i, start_pos: Vector2i, end_pos: Vector2i, wigglyness: int):
	start = start_pos
	end = end_pos
	path_blocking_chance = wigglyness
	_initialize_grid(grid)
	path = astar_grid.get_id_path(start, end)
	_find_path()
	return path
	
	

func _initialize_grid(grid: Vector2i):
	astar_grid.region = Rect2i(Vector2i.ZERO, grid)
	astar_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	astar_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	astar_grid.update()
	astar_grid.fill_solid_region(astar_grid.region, false)
	open.clear()

	for x in grid.x:
		for y in grid.y:
			var p := Vector2i(x, y)
			if p != start and p != end:
				open[p] = true

func _find_path():
	while not open.is_empty():
		var pos := _pick_position()
		open.erase(pos)
		astar_grid.set_point_solid(pos)

		if pos not in path:
			continue                      

		var new_path := astar_grid.get_id_path(start, end)
		if new_path.is_empty():
			astar_grid.set_point_solid(pos, false)   
		else:
			path = new_path

func _pick_position() -> Vector2i:
	if randi_range(1, 100) <= path_blocking_chance:
		var candidates := path.filter(func(p): return open.has(p))
		if not candidates.is_empty():
			return candidates.pick_random()
	return open.keys().pick_random()

const CELL := 64  # pixels per cell

func showPath():
	var region := astar_grid.region

	for x in range(region.position.x, region.end.x):
		for y in range(region.position.y, region.end.y):
			var p := Vector2i(x, y)
			var col := Color(0.15, 0.15, 0.15) if astar_grid.is_point_solid(p) else Color(0.9, 0.9, 0.9)
			draw_rect(Rect2(Vector2(p) * CELL, Vector2(CELL, CELL)), col)

	
	if path.size() > 1:
		var pts := PackedVector2Array()
		for p in path:
			draw_rect(Rect2(Vector2(p) * CELL, Vector2(CELL, CELL)), Color(0.3, 0.6, 1.0, 0.6))
			pts.append(Vector2(p) * CELL + Vector2(CELL, CELL) * 0.5)
		draw_polyline(pts, Color(0.1, 0.3, 0.9), 2.0)

	
	draw_rect(Rect2(Vector2(start) * CELL, Vector2(CELL, CELL)), Color.GREEN)
	draw_rect(Rect2(Vector2(end) * CELL, Vector2(CELL, CELL)), Color.RED)
