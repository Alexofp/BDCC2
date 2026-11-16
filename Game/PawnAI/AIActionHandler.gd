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
			if(theAction.flags & theAction.FLAG_THINK_ALWAYS):
				theAction.thinkFinal()
			theAction = theAction.subAction
		else:
			theAction.thinkFinal()
	
	checkCombatMode()

func findMostLowestAIAction() -> AIAction2Base:
	var theAction:AIAction2Base = action
	while(theAction):
		if(theAction.subAction):
			theAction = theAction.subAction
	return theAction

func onAIEvent(_aiEvent:AIEvent) -> bool:
	return false

func setAction(_action:AIAction2Base) -> bool:
	if(_action == action):
		return false
	if(_action):
		action.onEnd()
		action.onPawnDelete()
	action = _action
	if(action):
		#subAction.parentAction = self
		action.setPawn(pawn)
		action.onStart()
	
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
	
