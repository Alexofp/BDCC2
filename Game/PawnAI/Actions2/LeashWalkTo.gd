extends AIAction2Base

var targetPawnID:String = ""
var targetLoc:Vector3

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tp"] = targetPawnID
	theData["tl"] = targetLoc
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	targetPawnID = SAVE.loadStr(_data, "tp")
	targetLoc = SAVE.loadVec3(_data, "tl")

func getTargetPawn() -> CharacterPawn:
	return GM.pawnRegistry.getPawn(targetPawnID)

func _init() -> void:
	id = "LeashWalkTo"
	flags = FLAG_THINK_WHILE_SUBACTION

func setTargetPawn(_pawn:CharacterPawn):
	targetPawnID = _pawn.getID() if _pawn else ""

func setTargetPawnID(_id:String):
	targetPawnID = _id

func tryCombine(_otherAction:AIAction2Base) -> bool:
	targetPawnID = _otherAction.targetPawnID
	targetLoc = _otherAction.targetLoc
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
		
	if(!pawn.isLeashingPawn(theTarget)):
		setAction(AIAction.leashPawn(theTarget))
		return
		
	if(theTarget.isDefeated()):
		if(!theTarget.isDoingSomething()):
			setAction(AIAction.doAction(theTarget, "DefeatedHelpGetUp"))
			return
		else:
			setAction(AIAction.followPawn(theTarget, 3.0))
		return
	
	setAction(AIAction.goTo(targetLoc).setTag("complete"))
	
func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == STATUS_COMPLETED && _action.tag == "complete"):
		completeAction()
		return true
	return false
