extends AIAction2Base

var curAction:int = 0
var actions:Array[AIAction2Base]

func resetForAnotherTry():
	curAction = 0
	for theAction:AIAction2Base in actions:
		theAction.resetForAnotherTryFinal()

func _init() -> void:
	id = "Plan"
	flags = FLAG_ALWAYS_COMBINE

func setActions(_ar:Array[AIAction2Base]):
	actions = _ar

func tryCombine(_otherAction:AIAction2Base) -> bool:
	if(actions.size() != _otherAction.actions.size()):
		return false
	for _i:int in actions.size():
		if(actions[_i].id != _otherAction.actions[_i].id || !actions[_i].tryCombine(_otherAction.actions[_i])):
			return false
	return true

func onStart():
	checkNextAction()

func checkNextAction():
	if(subAction):
		return
	if(curAction >= actions.size()):
		completeAction()
		return
	setAction(actions[curAction])
	curAction += 1
	#actions.pop_front()

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	checkNextAction()
	return true

func getDebugText() -> String:
	return "Size:"+str(actions.size())

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	
	var theActions:Array[Dictionary] = []
	for theAction:AIAction2Base in actions:
		theActions.append({
			id = theAction.id,
			data = theAction.saveData(),
		})
	theData["ac"] = theActions
	theData["ca"] = curAction
	
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	actions.clear()
	
	var theActions:Array[Dictionary] = SAVE.loadArrayOfDicts(_data, "ac")
	for theActionEntry:Dictionary in theActions:
		var theID:String = SAVE.loadStr(theActionEntry, "id")
		var theData:Dictionary = SAVE.loadDict(theActionEntry, "data")
		
		var theAction:AIAction2Base = GlobalRegistry.createAIAction2(theID)
		if(!theAction):
			continue
		theAction.loadData(theData)
		actions.append(theAction)
	curAction = SAVE.loadInt(_data, "ca")
