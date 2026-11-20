extends AIAction2Base

var retryAction:AIAction2Base
var tryCount:int = 0
var tryCountMax:int = 3

func resetForAnotherTry():
	tryCount = 0
	if(retryAction):
		retryAction.resetForAnotherTryFinal()

func _init() -> void:
	id = "RetryOnFail"
	flags = FLAG_NO_END_IF_SUBACTION_FAIL

func tryCombine(_otherAction:AIAction2Base) -> bool:
	if(retryAction.id == _otherAction.retryAction.id && retryAction.tag == _otherAction.retryAction.tag && retryAction.tryCombine(_otherAction.retryAction)):
		tryCountMax = _otherAction.tryCountMax
		return true
	return false

func onStart():
	setAction(retryAction)

func tryAgainOnFail():
	tryCount += 1
	if(tryCount >= tryCountMax):
		failAction()
		return
	setAction(null)
	if(!retryAction):
		return
	retryAction.resetForAnotherTryFinal()
	setAction(retryAction)

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == STATUS_COMPLETED):
		completeAction(_args)
		return true
	
	tryAgainOnFail()
	return true

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tc"] = tryCount
	theData["tcm"] = tryCountMax
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	retryAction = subAction
	tryCount = SAVE.loadInt(_data, "tc")
	tryCountMax = SAVE.loadInt(_data, "tcm")
