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
	id = "LeashPawn"
	flags = FLAG_THINK_WHILE_SUBACTION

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

func onStartBeingActive():
	if(pawn.isLeashingPawn(getTargetPawn())):
		completeAction()
		return

func think():
	var theTarget := getTargetPawn()
	if(!theTarget):
		impossibleAction()
		return
	if(pawn.isLeashingPawn(getTargetPawn())):
		completeAction()
		return
	
	if(getDistSquaredTo(theTarget.global_position) >= 16.0):
		setAction(AIAction.goTo(theTarget.global_position, true, 5.0, 4.0))
	else:
		setAction(AIAction.doAction(theTarget, "Leash"))

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(pawn.isLeashingPawn(getTargetPawn())):
		completeAction()
		return true
	failAction()
	return false
