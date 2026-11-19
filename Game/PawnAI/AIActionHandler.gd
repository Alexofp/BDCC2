extends RefCounted
class_name AIActionHandler

var pawn:CharacterPawn
var ai:PawnAI
#var goalHandler:AIGoalHandler

var action:AIAction2Base
var lowestAction:AIAction2Base
var actions:Array[AIAction2Base]

func setPawn(_pawn:CharacterPawn):
	if(pawn):
		pawn.tree_exiting.disconnect(onPawnDelete)
	pawn = _pawn
	pawn.tree_exiting.connect(onPawnDelete)
	ai = pawn.ai
	#goalHandler = pawn.ai.goalHandler

func onPawnDelete():
	if(pawn):
		pawn.tree_exiting.disconnect(onPawnDelete)
	pawn = null
	ai = null
	#goalHandler = null

func updateAction():
	if(!action):
		setAction(AIAction.basicAI())
	else:
		action.onAIEventFinal(AIEventUpdate.new())

func onActionResult(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	setAction(null)
	if(!action):
		updateAction()
	return false

# Called often
func processHandler(_dt:float):
	if(lowestAction):
		lowestAction.processActionFinal(_dt)
	#var theAction:AIAction2Base = action
	#while(theAction): # being able to track the lowest-most action would be nice
	#	if(theAction.subAction):
	#		theAction = theAction.subAction
	#	else:
	#		theAction.processAction(_dt)

# Should be called once every second roughly
func processRare(_dt:float):
	if(!action):
		updateAction()
	
	var theAction:AIAction2Base = action
	while(theAction):
		if(theAction.subAction):
			if(theAction.flags & theAction.FLAG_THINK_WHILE_SUBACTION):
				theAction.thinkFinal()
		else:
			theAction.thinkFinal()
		theAction = theAction.subAction
	
	checkCombatMode()

func sendAIEventDownTheChain(_event:AIEvent) -> bool:
	if(!action):
		return false
	var theAction:AIAction2Base = action
	while(theAction):
		if(theAction.onAIEventFinal(_event)):
			return true
		theAction = theAction.subAction
	return true

func sendAIEventUpTheChain(_event:AIEvent) -> bool:
	if(!lowestAction):
		return false
	var theAction:AIAction2Base = lowestAction
	while(theAction):
		if(theAction.onAIEventFinal(_event)):
			return true
		theAction = theAction.parentAction
	return true
	
func findMostLowestAIAction() -> AIAction2Base:
	var theAction:AIAction2Base = action
	while(theAction):
		if(theAction.subAction):
			theAction = theAction.subAction
		else:
			return theAction
	return theAction

func onAIEvent(_aiEvent:AIEvent) -> bool:
	return false

func stopAll():
	setAction(null)

func setAction(_action:AIAction2Base, _tryCombine:bool = true) -> bool:
	if(_action == action):
		return false
		
	if(_tryCombine && action && _action && action.id == _action.id && action.tag == _action.tag):
		if(action.tryCombine(_action)):
			return true
		
	if(action):
		action.onEndFinal()
		action.onPawnDelete()
	action = _action
	if(action):
		#subAction.parentAction = self
		action.setPawn(pawn)
		action.onStartFinal()
	
	lowestAction = findMostLowestAIAction()
	return true

func checkCombatMode():
	if(pawn.isControlledByAnyPlayer()):
		return
	if(!lowestAction):
		pawn.exitCombatMode()
		return
	if(lowestAction.shouldBeInCombatMode()):
		pawn.enterCombatMode()
	else:
		pawn.exitCombatMode()

func getDebugTexts() -> Array[String]:
	var resultTexts:Array[String]
	
	var theAction:AIAction2Base = action
	var preText:String = ""
	while(theAction):
		resultTexts.append(preText+theAction.id+": "+theAction.getDebugText())
		preText += "-"
		theAction = theAction.subAction
	return resultTexts
	

func saveData() -> Dictionary:
	return {
		action = {id=action.id,data=action.saveData()} if action else {},
	}

func loadData(_data:Dictionary):
	actions.clear()
	lowestAction = null
	var theActionEntry:Dictionary = SAVE.loadDict(_data, "action")
	if(theActionEntry.is_empty()):
		action = null
	else:
		var theID:String = SAVE.loadStr(theActionEntry, "id")
		var theData:Dictionary = SAVE.loadDict(theActionEntry, "data")
		
		var theAction:AIAction2Base = GlobalRegistry.createAIAction2(theID)
		if(!theAction):
			action = null
		else:
			action = theAction
			action.setPawn(pawn)
			theAction.loadData(theData)
	lowestAction = findMostLowestAIAction()
	
