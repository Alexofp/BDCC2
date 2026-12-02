extends AIAction2Base

var lookNode:Node3D
var onlyTurn:bool = false

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["ln"] = GI.getUniqueIDOf(lookNode)
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	lookNode = GI.getNodeByUniqueID(SAVE.loadArray(_data, "ln"))

func _init() -> void:
	id = "LookAt"

func tryCombine(_otherAction:AIAction2Base) -> bool:
	lookNode = _otherAction.lookNode
	onlyTurn = _otherAction.onlyTurn
	return true

func isPossible() -> bool:
	if(lookNode):
		return true
	return false

func think():
	if(!lookNode):
		impossibleAction()
		return
	if(pawn.isDoingSex()):
		return
	lookAtNode(lookNode, 2.5, true, !onlyTurn)
