extends PropBasic

@onready var pointer: MeshInstance3D = %Pointer
const CAVE_ROCK_MAT = preload("res://Mesh/Materials/Props/CaveRockMat.tres")
const CAVE_GOLD_ROCK_MAT = preload("res://Mesh/Materials/Props/CaveGoldRockMat.tres")
@export var rock:MeshInstance3D

func _ready() -> void:
	super._ready()
	
	if(!Engine.is_editor_hint()):
		pointer.visible = false

func _on_mining_handler_on_has_ore_changed(_hasOre: bool) -> void:
	if(!rock):
		await get_tree().process_frame
	
	if(rock):
		if(_hasOre):
			rock.set_surface_override_material(1, CAVE_GOLD_ROCK_MAT)
		else:
			rock.set_surface_override_material(1, CAVE_ROCK_MAT)
	else:
		pass
