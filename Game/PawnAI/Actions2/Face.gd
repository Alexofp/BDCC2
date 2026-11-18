extends AIAction2Base

var targetPawnID:String = ""

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tp"] = targetPawnID
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	targetPawnID = SAVE.loadStr(_data, "tp")

func getTargetPawn() -> CharacterPawn:
	return GM.pawnRegistry.getPawn(targetPawnID)

func _init() -> void:
	id = "Face"

func setTargetPawn(_pawn:CharacterPawn):
	targetPawnID = _pawn.getID() if _pawn else ""

func setTargetPawnID(_id:String):
	targetPawnID = _id

func tryCombine(_otherAction:AIAction2Base) -> bool:
	targetPawnID = _otherAction.targetPawnID
	return true

func isPossible() -> bool:
	if(getTargetPawn()):
		return true
	return false

func think():
	var theTarget := getTargetPawn()
	if(!theTarget):
		impossibleAction()
		return
	if(pawn.isDoingSex()):# || theTarget.isDoingSex()):
		return
	pawn.ai.lookTowardsRaw(theTarget.global_position)

	var theDoll := pawn.getDoll()
	var theTargetDoll := theTarget.getDoll()
	if(theDoll && theTargetDoll):
		GM.dollHolder.askLookAtDoll(theDoll, theTargetDoll, 2.5)
