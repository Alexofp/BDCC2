@tool
extends Area3D

@export var areaSize:Vector3 = Vector3(2.0, 1.0, 0.2): set = onSizeChange
@onready var collision_shape_3d: CollisionShape3D = %CollisionShape3D

signal onPawnEnter(_pawn:CharacterPawn)
signal onPawnExit(_pawn:CharacterPawn)

func onPawnEnterFunc(_pawn:CharacterPawn):
	onPawnEnter.emit(_pawn)

func onPawnExitFunc(_pawn:CharacterPawn):
	onPawnExit.emit(_pawn)

func onSizeChange(_val:Vector3):
	if(!is_inside_tree()):
		return
	areaSize = _val
	%CollisionShape3D.shape.size = areaSize
	%CollisionShape3D.position.y = areaSize.y*0.5

func _on_area_entered(_area: Area3D) -> void:
	if(Engine.is_editor_hint()):
		return
	if(_area is PawnInteractor):
		if(_area):
			onPawnEnterFunc(_area.pawn)

func _on_area_exited(_area: Area3D) -> void:
	if(Engine.is_editor_hint()):
		return
	if(_area is PawnInteractor):
		if(_area):
			onPawnExitFunc(_area.pawn)
