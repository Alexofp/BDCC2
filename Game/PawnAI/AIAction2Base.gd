extends RefCounted
class_name AIAction2Base

const DEBUG_AI_ACTIONS:bool = false

var id:String = ""
var tag:String = ""

var pawn:CharacterPawn
var actionHandler:AIActionHandlerSet
#var ai:PawnAI

var subAction:AIAction2Base
var parentAction:AIAction2Base

const STATUS_UNKNOWN:int = 0
const STATUS_COMPLETED:int = 1
const STATUS_FAILED:int = 2
const STATUS_IMPOSSIBLE:int = 3

var flags:int = 0
const FLAG_THINK_WHILE_SUBACTION:int = 1 # Call think() function even if we have a subAction
const FLAG_THINK_WHILE_QUEUE:int = 2
const FLAG_ALWAYS_COMBINE:int = 4
const FLAG_NO_END_IF_SUBACTION_FAIL:int = 8
const FLAG_THINK_ON_START:int = 16
const FLAG_THINK_WHILE_DOING_ACTION:int = 32

var queue:Array
const QUEUE_DELAY:int = 0
const QUEUE_EVENT:int = 1
const QUEUE_COMPLETE_STATUS:int = 2

## TO OVERRIDE ##

# Called before each think() but can also sometimes be called before the action even began to check if its possible
func isPossible() -> bool:
	return true

# Called roughly once every second
func think():
	pass

# Called every 50ms or so, don't put anything heavy here
func processAction(_dt:float):
	pass

func onStartFinal():
	if(isCurrent()):
		onStartBeingActive()
	onStart()
	if((flags & FLAG_THINK_ON_START) && isCurrent()):
		think()

# Always gets called so you must check if(isCurrent()): for important things
func onStart():
	pass

func onEndFinal():
	if(isCurrent()):
		onStopBeingActive()
	setAction(null)
	onEnd()
	
# Always gets called so you must check if(isCurrent()): for important things
func onEnd():
	pass

func onStartBeingActive():
	pass

func onStopBeingActive():
	pass

func onAIEvent(_aiEvent:AIEvent) -> bool:
	return false

func onSubActionEndedFinal(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	setAction(null)
	if(didWeEnd()): # setAction might call onStartBeingActive() which might end us
		return false
	if(!(flags & FLAG_NO_END_IF_SUBACTION_FAIL)):
		if(_status == STATUS_FAILED || _status == STATUS_IMPOSSIBLE):
			pushCompleteStatus(_status, _args)
			return true
	return onSubActionEnded(_status, _action, _args)

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	return false

func onQueueEvent(_event:String, _args:Array):
	pass

func shouldBeInCombatMode() -> bool:
	return false

func tryCombine(_otherAction:AIAction2Base) -> bool:
	if(flags & FLAG_ALWAYS_COMBINE):
		return true
	return false

func resetForAnotherTry():
	pass

func shouldInteractWithPropUI(_propUI:PropUI) -> bool:
	if(parentAction && parentAction.shouldInteractWithPropUI(_propUI)):
		return true
	return false

## END OVERRIDE ##

func setPawn(_pawn:CharacterPawn, _actionHandler:AIActionHandlerSet):
	if(pawn):
		pawn.tree_exiting.disconnect(onPawnDelete)
	pawn = _pawn
	actionHandler = _actionHandler
	pawn.tree_exiting.connect(onPawnDelete)
	actionHandler.actions.append(self)

func onPawnDelete():
	if(pawn):
		pawn.tree_exiting.disconnect(onPawnDelete)
		actionHandler.actions.erase(self)
	pawn = null
	parentAction = null

func setAction(_action:AIAction2Base, _tryCombine:bool = true):
	if(subAction == _action):
		return
		
	if(_tryCombine && subAction && _action && subAction.id == _action.id):
		if(subAction.tryCombine(_action)):
			return
		
	var _hadSubAction:bool = (subAction != null)
	if(subAction):
		#subAction.onStopBeingActive()
		subAction.onEndFinal()
		subAction.onPawnDelete()
	elif(_action):
		onStopBeingActive()
	subAction = _action
	if(subAction):
		subAction.parentAction = self
		subAction.setPawn(pawn, actionHandler)
		subAction.onStartFinal()
		#subAction.onBecomeActive()
	elif(_hadSubAction):
		onStartBeingActive()
	
	if(pawn):
		if(!subAction):
			actionHandler.lowestAction = self
		else:
			actionHandler.lowestAction = actionHandler.findMostLowestAIAction()

func getSubActionID() -> String:
	if(!subAction):
		return ""
	return subAction.id

func getSubActionTag() -> String:
	if(!subAction):
		return ""
	return subAction.tag

func hasSubAction() -> bool:
	if(subAction):
		return true
	return false

func resetForAnotherTryFinal():
	queue.clear()
	resetForAnotherTry()

func onAIEventFinal(_aiEvent:AIEvent) -> bool:
	return onAIEvent(_aiEvent)

func completeAction(_args:Array = []):
	internal_sendActionStatusToParent(STATUS_COMPLETED, _args)

func failAction(_args:Array = []):
	internal_sendActionStatusToParent(STATUS_FAILED, _args)

func impossibleAction(_args:Array = []):
	internal_sendActionStatusToParent(STATUS_IMPOSSIBLE, _args)

const STATUS_TO_TEXT:Dictionary[int, String] = {
	STATUS_COMPLETED: "COMPLETED",
	STATUS_FAILED: "FAILED",
	STATUS_IMPOSSIBLE: "IMPOSSIBLE",
}

func internal_sendActionStatusToParent(_status:int, _args:Array = []) -> bool:
	if(DEBUG_AI_ACTIONS && OS.is_debug_build()):
		Log.Print("- "+pawn.getID()+":"+id+(("(tag="+tag+"): ") if !tag.is_empty() else ": ")+STATUS_TO_TEXT.get(_status, "error"))
	if(_status != STATUS_COMPLETED):
		pass
	if(parentAction):
		return parentAction.onSubActionEndedFinal(_status, self, _args)
	if(actionHandler):
		return actionHandler.onActionResult(_status, self, _args)
	return false

func internal_sendAIEvent(_event:AIEvent) -> bool:
	if(parentAction):
		return parentAction.onAIEventFinal(_event)
	if(actionHandler):
		return actionHandler.onAIEvent(_event)
	return false
	
func setTag(_tag:String) -> AIAction2Base:
	tag = _tag
	return self

# Helper funcs below

func goTowards(_pos:Vector3, _run:bool = false, _stopDistance:float = 1.0):
	pawn.ai.goTowards(_pos, _run, 5.0, _stopDistance)

func stopWalking():
	pawn.ai.stopWalking()

func doJump():
	pawn.ai.doJump()

func lookAtPawn(_otherPawn:CharacterPawn, _howLong:float, _turnTowardsThem:bool = true):
	if(_turnTowardsThem):
		pawn.ai.lookTowardsRaw(_otherPawn.global_position)
	var theDoll := pawn.getDoll()
	var theTargetDoll := _otherPawn.getDoll()
	if(theDoll && theTargetDoll):
		GM.dollHolder.askLookAtDoll(theDoll, theTargetDoll, _howLong)

func lookAtNode(_theNode:Node3D, _howLong:float, _turnTowardsThem:bool = true, _lookAtThem:bool = true):
	if(!_theNode):
		return
	if(_turnTowardsThem):
		pawn.ai.lookTowardsRaw(_theNode.global_position)
	var theDoll := pawn.getDoll()
	if(theDoll && _lookAtThem):
		GM.dollHolder.askLookAt(theDoll, _theNode, _howLong)

func getInteraction() -> InteractionBase:
	return pawn.getInteraction()

func getPos() -> Vector3:
	return pawn.global_position

func getPosNoY() -> Vector3:
	var thePos := pawn.global_position
	thePos.y = 0.0
	return thePos

func isSitting() -> bool:
	return pawn.isSittingSomewhere()#!!GM.sitManager.getSeatOfPawn(pawn)

func getDebugText() -> String:
	return ""

func strSmart(_val:Variant) -> String:
	if(_val is float):
		return str(Util.roundF(_val, 2))
	if(_val is Vector3):
		return "("+str(Util.roundF(_val.x, 1))+","+str(Util.roundF(_val.y, 1))+","+str(Util.roundF(_val.z, 1))+")"
	
	return str(_val)

func pushDelay(_seconds:float):
	queue.append([QUEUE_DELAY, _seconds])

# Only put simple stuff into args (numbers, strings, etc, no references)
func pushEvent(_id:String, _args:Array = []):
	queue.append([QUEUE_EVENT, _id, _args])
	
func pushCompleteStatus(_status:int = STATUS_COMPLETED, _args:Array = []):
	queue.append([QUEUE_COMPLETE_STATUS, _status, _args])



func clearQueue():
	queue.clear()

func processQueue(_dt:float) -> bool:
	if(queue.is_empty()):
		return false
	while(!queue.is_empty()):
		var theEntry:Array = queue.front()
		var theQueueType:int = theEntry[0]
		if(theQueueType == QUEUE_DELAY):
			theEntry[1] -= _dt
			if(theEntry[1] > 0.0):
				return true
			queue.pop_front()
		elif(theQueueType == QUEUE_EVENT):
			queue.pop_front()
			onQueueEvent(theEntry[1], theEntry[2])
		elif(theQueueType == QUEUE_COMPLETE_STATUS):
			queue.pop_front()
			internal_sendActionStatusToParent(theEntry[1], theEntry[2])
	return false

func processActionFinal(_dt:float):
	if(processQueue(_dt)):
		return
	processAction(_dt)

func thinkFinal():
	if(!(flags & FLAG_THINK_WHILE_QUEUE) && !queue.is_empty()):
		return
	if(!(flags & FLAG_THINK_WHILE_DOING_ACTION) && pawn.isDoingAnyDelayedActions()):
		return
	think()

func getDistSquaredTo(_pos:Vector3) -> float:
	return pawn.global_position.distance_squared_to(_pos)

func didWeEnd() -> bool:
	if(!pawn):
		return true
	return false

func isCurrent() -> bool:
	if(!actionHandler):
		return false
	return actionHandler.current

func saveData() -> Dictionary:
	return {
		t = tag,
		q = queue,
		s = {id=subAction.id,data=subAction.saveData()} if subAction else {},
	}

func loadData(_data:Dictionary):
	tag = SAVE.loadStr(_data, "t")
	queue = SAVE.loadArray(_data, "q")
	
	var theSubEntry:Dictionary = SAVE.loadDict(_data, "s")
	if(theSubEntry.is_empty()):
		subAction = null
	else:
		var theID:String = SAVE.loadStr(theSubEntry, "id")
		var theData:Dictionary = SAVE.loadDict(theSubEntry, "data")
		
		var theAction:AIAction2Base = GlobalRegistry.createAIAction2(theID)
		if(!theAction):
			subAction = null
		else:
			subAction = theAction
			subAction.setPawn(pawn, actionHandler)
			theAction.loadData(theData)
