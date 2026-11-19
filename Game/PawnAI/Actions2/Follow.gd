extends AIAction2Base

var targetPawnID:String = ""
var followDistance:float = 5.0
var faceIfClose:bool = true

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tp"] = targetPawnID
	theData["fd"] = followDistance
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	targetPawnID = SAVE.loadStr(_data, "tp")
	followDistance = SAVE.loadFloat(_data, "fd")

func getTargetPawn() -> CharacterPawn:
	return GM.pawnRegistry.getPawn(targetPawnID)

func _init() -> void:
	id = "Follow"
	flags = FLAG_THINK_WHILE_SUBACTION

func setTargetPawn(_pawn:CharacterPawn, _dist:float = 5.0):
	targetPawnID = _pawn.getID() if _pawn else ""
	followDistance = _dist

func setTargetPawnID(_id:String, _dist:float = 5.0):
	targetPawnID = _id
	followDistance = _dist

func tryCombine(_otherAction:AIAction2Base) -> bool:
	targetPawnID = _otherAction.targetPawnID
	followDistance = _otherAction.followDistance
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
	if(getDistSquaredTo(theTarget.global_position) <= followDistance*followDistance):
		if(faceIfClose):
			setAction(AIAction.facePawn(theTarget))
		return
	setAction(AIAction.goTo(theTarget.global_position, true, 5.0, followDistance))
	
