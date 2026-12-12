extends "res://scripts/interactible.gd"
class_name BerryBush

@export var berryScene: PackedScene
@onready var interactibleScene = get_parent()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func damage_self(damage_amount) -> void:
	health = health - damage_amount
	print(health)
	if health == 0:
		var newBerry = berryScene.instantiate()
		interactibleScene.add_child(newBerry)
		newBerry.global_position = global_position
		queue_free()
