extends AIAction2Base

var targetPawn:String = ""

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tp"] = targetPawn
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	targetPawn = SAVE.loadStr(_data, "tp")

func getTargetPawn() -> CharacterPawn:
	return GM.pawnRegistry.getPawn(targetPawn)

func _init() -> void:
	id = "ApproachPawn"
	flags = FLAG_THINK_WHILE_SUBACTION

func setTargetPawn(_pawn:CharacterPawn):
	targetPawn = _pawn.getID() if _pawn else ""

func setTargetPawnID(_id:String):
	targetPawn = _id

func tryCombine(_otherAction:AIAction2Base) -> bool:
	targetPawn = _otherAction.targetPawn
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
	if(pawn.isDoingSex() || theTarget.isDoingSex()):
		return
	setAction(AIAction.goTo(theTarget.global_position))
	
	var theDoll:DollController = pawn.getDoll()
	var theTargetDoll:DollController = theTarget.getDoll()
	if(theDoll && theTargetDoll && getDistSquaredTo(theTargetDoll.global_position) < 25.0 && pawn.canSeePawn(theTarget)):
		GM.dollHolder.askLookAtDoll(theDoll, theTargetDoll, 2.0)

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == STATUS_COMPLETED):
		completeAction()
		return true
	return false
