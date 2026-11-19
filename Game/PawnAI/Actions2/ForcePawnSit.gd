extends AIAction2Base

var targetPawnID:String = ""
var targetProp:PropHandlerBase

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tp"] = targetPawnID
	theData["tpr"] = GI.getUniqueIDOf(targetProp)
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	targetPawnID = SAVE.loadStr(_data, "tp")
	targetProp = GI.getNodeByUniqueID(SAVE.loadArray(_data, "tpr"))

func getTargetPawn() -> CharacterPawn:
	return GM.pawnRegistry.getPawn(targetPawnID)

func _init() -> void:
	id = "ForcePawnSit"
	flags = FLAG_THINK_WHILE_SUBACTION

func setTargetPawn(_pawn:CharacterPawn):
	targetPawnID = _pawn.getID() if _pawn else ""

func setTargetPawnID(_id:String):
	targetPawnID = _id

#func tryCombine(_otherAction:AIAction2Base) -> bool:
#	targetPawnID = _otherAction.targetPawnID
#	targetProp = _otherAction.targetProp
#	return true

func isPossible() -> bool:
	if(getTargetPawn() && targetProp):
		return true
	return false

func think():
	var theTarget := getTargetPawn()
	if(!theTarget || !targetProp):
		impossibleAction()
		return
	if(hasSubAction()):
		return
	var theSlots := targetProp.getAllFreeSitterSlots()
	if(theSlots.is_empty()):
		failAction()
		return
	if(hasSubAction()):
		return
	setAction(AIAction.plan([
		AIAction.retryOnFail( AIAction.leashAndWalkPawn(theTarget, targetProp.global_position) ),
		AIAction.retryOnFail( AIAction.doAction(targetProp, "SitPropLeashed", [RNG.pick(theSlots),"",targetPawnID]) ),
		AIAction.unleashPawn(theTarget),
	]))
	#if(subAction):
	#	return
	#setAction(AIAction.leashAndWalkPawn(theTarget, targetProp.global_position).setTag("bring"))
	
func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == STATUS_COMPLETED):
		completeAction()
		return true
	#if(_status == STATUS_COMPLETED && _action.tag == "bring"):
	#	var theTargetPawn := getTargetPawn()
	#	if(!pawn.isLeashingPawn(theTargetPawn)):
	#		return true
	#	var theSlots := targetProp.getAllFreeSitterSlots()
	#	if(theSlots.is_empty()):
	#		failAction()
	#		return true
	#	pawn.doInteractEntryDo(InteractEntryDo.create("SitPropLeashed", [RNG.pick(theSlots),"",targetPawnID]), targetProp)
	#	if(!pawn.isLeashingPawn(theTargetPawn)):
	#		completeAction()
	#	else:
	#		setAction(AIAction.unleashPawn(theTargetPawn).setTag("complete"))
	#	return true
	#if(_status == STATUS_COMPLETED && _action.tag == "complete"):
	#	completeAction()
	#	return true
	return false
