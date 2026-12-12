@tool
extends Node3D

@export var fogPillar: PackedScene
@export var fog_noise_texture: NoiseTexture3D

@export var height: int = 20
@export var width: int = 30
@export var noiseIntensity: float = 10.0
@export var noiseAnimSpeed: float = 0.5
var fogPillarMatrix: Array[Array] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	numpy_zeroes(fogPillarMatrix, width, height)
	#print(fogPillarMatrix)
	
	for i in range(width):
		for j in range(height):
			var fp = fogPillar.instantiate()
			fp.position = Vector3(0,j,i)
			fogPillarMatrix[i][j] = fp
			add_child(fp)

func numpy_zeroes(array, row, col) -> void:
	# maybe you can read out someone's heap when omitting this line
	array.clear() # = [] reassigns new object and fcks the by reference ;-;

	for i in range(row):
		var rowgen = []
		for j in range(col):
			rowgen.append(0)
		array.append(rowgen)
		
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
var t: float = 0.0
func _process(delta: float) -> void:
	t += delta*noiseAnimSpeed
	for i in range(width):
		for j in range(height):
			fogPillarMatrix[i][j].position.x = fog_noise_texture.noise.get_noise_3d(i,j,t)*noiseIntensity
			#print(fogPillarMatrix[i][j].position.x)
						
