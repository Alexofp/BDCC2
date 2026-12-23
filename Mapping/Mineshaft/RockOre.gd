extends PropBasic

@onready var pointer: MeshInstance3D = %Pointer

func _ready() -> void:
	super._ready()
	
	if(!Engine.is_editor_hint()):
		pointer.visible = false
