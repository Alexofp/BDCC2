extends AIAction2Base

var target:Node3D
var actionID:String = ""
var actionArgs:Array
var tryCount:int = 0
var waitingForAction:bool = false
var shouldRun:bool = true

func resetForAnotherTry():
	tryCount = 0
	waitingForAction = false

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["ta"] = GI.getUniqueIDOf(target)
	theData["aid"] = actionID
	theData["args"] = actionArgs
	theData["tc"] = tryCount
	theData["wfa"] = waitingForAction
	theData["sr"] = shouldRun
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	target = GI.getNodeByUniqueID(SAVE.loadArray(_data, "ta"))
	actionID = SAVE.loadStr(_data, "aid")
	actionArgs = SAVE.loadArray(_data, "args")
	tryCount = SAVE.loadInt(_data, "tc")
	waitingForAction = SAVE.loadBool(_data, "wfa")
	shouldRun = SAVE.loadBool(_data, "sr")

func tryCombine(_otherAction:AIAction2Base) -> bool:
	if(target != _otherAction.target):
		return false
	actionID = _otherAction.actionID
	actionArgs = _otherAction.actionArgs
	shouldRun = _otherAction.shouldRun
	return true

func _init() -> void:
	id = "DoAction"
	flags = FLAG_THINK_WHILE_SUBACTION

func setActionToDo(_target:Node3D, _actionID:String, _actionArgs:Array):
	target = _target
	actionID = _actionID
	actionArgs = _actionArgs

func isPossible() -> bool:
	if(!target || target.is_queued_for_deletion()):
		return false
	return true

func think():
	if(!target || target.is_queued_for_deletion()):
		impossibleAction()
		return
	if(waitingForAction):
		if(!pawn.isDoingAnyDelayedActions()):
			didFailShouldTryAgain()
		return
	if(getDistSquaredTo(target.global_position) >= 25.0):
		setAction(AIAction.goTo(target.global_position, shouldRun, 5.0, 3.0))
		return
	if(hasSubAction() || pawn.isDoingAnyDelayedActions()):
		return

	if(!pawn.doInteractEntryDo(InteractEntryDo.create(actionID, actionArgs), target)):
		didFailShouldTryAgain()
		return
	if(didWeEnd()):
		return
	if(pawn.isDoingAnyDelayedActions()):
		waitingForAction = true
		return
	completeAction()

func onAIEvent(_aiEvent:AIEvent) -> bool:
	if(waitingForAction && _aiEvent is AIEventDelayedActionEnded):
		if(_aiEvent.entry.action.id == actionID && _aiEvent.entry.target.node == target):
			if(_aiEvent.result):
				completeAction()
			else:
				didFailShouldTryAgain()
			return true
	return false

func didFailShouldTryAgain() -> bool:
	waitingForAction = false
	tryCount += 1
	if(tryCount >= 2):
		failAction()
		return false
	return true

func getDebugText() -> String:
	return "DoAction:"+str(actionID)
