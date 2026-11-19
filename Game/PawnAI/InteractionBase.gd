extends RefCounted
class_name InteractionBase

const ROLE_MAIN = 0
const ROLE_TARGET = 1
const ROLE_EXTRA = 2
const ROLE_EXTRA2 = 3

const CATEGORY_FRIENDLY:Array[String] = ["Friendly"]
const CATEGORY_LUSTY:Array[String] = ["Lusty"]
const CATEGORY_DOM:Array[String] = ["Domination"]
const CATEGORY_SUB:Array[String] = ["Submission"]
const CATEGORY_ORDER:Array[String] = ["Order"]
const CATEGORY_ORDER_POSING:Array[String] = ["Posing"]
const CATEGORY_MEAN:Array[String] = ["Mean"]
const CATEGORY_TEST:Array[String] = ["Test"]
const CATEGORY_DEBUG:Array[String] = ["Debug"]

var id:String = ""
var registerForInteractionType:Array[int]
var interactionPriority:float = 10.0 # Higher value means the interaction's actions will appear first

var roleToPawn:Dictionary[int, CharacterPawn]
var pawnToRole:Dictionary[CharacterPawn, int]

var state:String = ""
var elapsedTime:float = 0.0 # Time since last setState() call
var timeoutTime:float = 0.0 # Time since last action

var rareTimer:float = 0.0
var wasDeleted:bool = false

var subInteraction:InteractionBase
var parentInteraction:InteractionBase
var interactionTag:String = ""

var interactionQueue:Array = []

enum QueueEntry {
	Delay,
	Say,
	SayRaw,
	Event,
	SetState,
	LookAt,
	StopLookAt,
	StopInteraction,
	AddAffection,
	AddSocialEvent,
	SocialInteractionEnd,
	SocialInteractionDeny,
	SocialInteractionShowSuccess,
}

func saveData() -> Dictionary:
	var theRoleData:Dictionary[int, String]
	for _role:int in roleToPawn:
		theRoleData[_role] = roleToPawn[_role].getID()
	
	return {
		roles = theRoleData,
		state = state,
		et = elapsedTime,
		tt = timeoutTime,
		it = interactionTag,
		iq = interactionQueue,
		sub = {id=subInteraction.id, data=subInteraction.saveData()} if subInteraction else {},
	}

func loadData(_data:Dictionary):
	var _interactionBroke:bool = false
	roleToPawn.clear()
	pawnToRole.clear()
	
	var _isSubInteraction:bool = (parentInteraction != null)
	
	var theRoleData:Dictionary = SAVE.loadDict(_data, "roles")
	for _theRole:int in theRoleData:
		var thePawnID:String = theRoleData[_theRole]
		var thePawn:CharacterPawn = GM.main.pawn_registry.getPawn(thePawnID)
		if(!thePawn):
			_interactionBroke = true
			continue
		roleToPawn[_theRole] = thePawn
		pawnToRole[thePawn] = _theRole
		if(!_isSubInteraction):
			thePawn.interaction = self
	
	state = SAVE.loadStr(_data, "state")
	elapsedTime = SAVE.loadFloat(_data, "et")
	timeoutTime = SAVE.loadFloat(_data, "tt")
	interactionTag = SAVE.loadStr(_data, "it")
	interactionQueue = SAVE.loadArray(_data, "iq")
	rareTimer = RNG.randfRange(0.0, 0.5)
	
	var theSubInteractionData:Dictionary = SAVE.loadDict(_data, "sub")
	if(!theSubInteractionData.is_empty()):
		var theSubID:String = SAVE.loadStr(theSubInteractionData, "id")
		var theSubData:Dictionary = SAVE.loadDict(theSubInteractionData, "data")
		var theSubInteraction:InteractionBase = GlobalRegistry.createInteraction(theSubID)
		if(!theSubInteraction):
			wasDeleted = true
		else:
			subInteraction = theSubInteraction
			theSubInteraction.parentInteraction = self
			subInteraction.loadData(theSubData)
			if(subInteraction.wasDeleted):
				wasDeleted = true
	
	wasDeleted = _interactionBroke

func postRegistration():
	pass

func postCreation(_ref:InteractionBase):
	pass

func involve(_role:int, _pawn:CharacterPawn):
	if(!_pawn):
		assert(false, "PAWN IS NULL")
		return
	var isSubInteraction:bool = (parentInteraction != null)
	
	if(isSubInteraction):
		roleToPawn[_role] = _pawn
		pawnToRole[_pawn] = _role
		return
	
	GM.IS.stopAllInteractionsWith(_pawn)
	if(_pawn.hasInteraction()):
		assert(false, "PAWN ALREADY HAS AN INTERACTION "+str(_pawn.id))
		return
	
	roleToPawn[_role] = _pawn
	pawnToRole[_pawn] = _role
	_pawn.setInteraction(self)

func getRequiredRoles(_args:Array) -> Dictionary[int, String]:
	return {
	}

func checkRolesFilled(_requiredRoles:Dictionary[int, String], _roles:Dictionary) -> bool:
	if(_requiredRoles.size() != _roles.size()):
		return false
	for _roleID in _requiredRoles:
		var _roleStr:String = _requiredRoles[_roleID]
		if(!_roles.has(_roleStr)):
			return false
	return true

func startFinal(_roles:Dictionary, _args:Array) -> bool:
	var theRequiredRoles := getRequiredRoles(_args)
	if(!checkRolesFilled(theRequiredRoles, _roles)):
		assert(false, "BAD ROLES!")
		Log.error("INTERACTION "+id+" GOT BAD ROLES! "+str(_roles))
		#stopInteraction() # The interaction system will remove us
		return false
	for roleID in theRequiredRoles:
		var roleStr:String = theRequiredRoles[roleID]
		involve(roleID, _roles[roleStr])
	
	rareTimer = RNG.randfRange(0.0, 0.5)
	start(_roles, _args)
	replan()
	return true

func start(_roles:Dictionary, _args:Array):
	pass

func onEndFinal():
	for theRole:int in roleToPawn:
		var thePawn:CharacterPawn = roleToPawn[theRole]
		if(thePawn):
			thePawn.onInteractionEnd(self, theRole)
	stopSubInteraction()
	onEnd()

func onEnd():
	pass

func startSubInteraction(_tag:String, _interactionID:String, _roles:Dictionary[String, CharacterPawn], _args:Array = []) -> InteractionBase:
	stopSubInteraction()
	var theInteraction:InteractionBase = GlobalRegistry.createInteraction(_interactionID)
	if(!theInteraction):
		return null
	theInteraction.parentInteraction = self
	subInteraction = theInteraction
	subInteraction.interactionTag = _tag
	#interactions.append(theInteraction)
	if(!theInteraction.startFinal(_roles, _args)):
		#interactions.erase(theInteraction)
		theInteraction.parentInteraction = null
		subInteraction = null
		return null
	replan()
	return theInteraction

func processInteraction(_dt:float):
	if(subInteraction):
		subInteraction.processInteraction(_dt)
		
		rareTimer += _dt
		if(rareTimer >= 1.0):
			var theDeltaTime:float = rareTimer
			rareTimer = 0.0
			processRareAlways(theDeltaTime)
		return
	
	rareTimer += _dt
	if(rareTimer >= 1.0):
		var theDeltaTime:float = rareTimer
		rareTimer = 0.0
		var theFuncName:String = getStateFunc("processRare")
		if(has_method(theFuncName)):
			call(theFuncName, theDeltaTime)
		else:
			processRare(theDeltaTime)
		processRareAlways(theDeltaTime)
	
	elapsedTime += _dt
	if(!subInteraction && canDoActions()):
		timeoutTime += _dt
	
	processQueue(_dt)

func processRare(_dt:float):
	pass

func processRareAlways(_dt:float):
	pass

var tempActions:Array[InteractionAction]
func getActions(_role:int):
	pass

func addAction(_action:InteractionAction):
	_action.interaction = self
	tempActions.append(_action)

func doAction(_role:int, _action:InteractionAction):
	#print("MEOW")
	pass

func getInterruptActions(_role:int, _newPawn:CharacterPawn) -> Array:
	return [
		#interuptAction("startTalk", "Hey!", 0.0),
	]

func getInterruptActionsFor(_pawn:CharacterPawn, _newPawn:CharacterPawn) -> Array:
	if(!pawnToRole.has(_pawn)):
		return []
	return getInterruptActions(pawnToRole[_pawn], _newPawn)

func doInterruptAction(_role:int, _newPawn:CharacterPawn, _actionID:String, _args:Array):
	pass

func doInterruptActionFor(_pawn:CharacterPawn, _newPawn:CharacterPawn, _actionEntry:Dictionary):
	if(!pawnToRole.has(_pawn)):
		return
	doInterruptAction(pawnToRole[_pawn], _newPawn, _actionEntry["id"], _actionEntry["args"] if _actionEntry.has("args") else [])

func doActionFor(_pawn:CharacterPawn, _actionEntry:InteractionAction):
	if(subInteraction && _actionEntry.interaction == subInteraction):
		subInteraction.doActionFor(_pawn, _actionEntry)
		return
	if(_actionEntry.interaction != self):
		return
	# Can't do the action if we can't see it
	if(!_actionEntry.shouldShowAction(self, _pawn)):
		return
	
	if(!pawnToRole.has(_pawn)):
		return
	timeoutTime = 0.0
	var theFuncName := getStateFunc("do")
	if(has_method(theFuncName)):
		call(theFuncName, pawnToRole[_pawn], _actionEntry)
	else:
		doAction(pawnToRole[_pawn], _actionEntry)
	
	for otherPawn in pawnToRole:
		otherPawn.ai.goalHandler.handleInteractionAction(_pawn, self, _actionEntry)

func getStateFunc(_name:String) -> String:
	return state+"_"+_name

func getActionsFor(_pawn:CharacterPawn) -> Array[InteractionAction]:
	if(subInteraction):
		return subInteraction.getActionsFor(_pawn)
	
	if(!canDoActions()):
		return []
	
	if(!pawnToRole.has(_pawn)):
		return []
	tempActions = []
	var theFuncName := getStateFunc("actions")
	if(has_method(theFuncName)):
		call(theFuncName, pawnToRole[_pawn])
	else:
		getActions(pawnToRole[_pawn])
	return tempActions

func canDoActions() -> bool:
	if(!interactionQueue.is_empty()):
		return false
	return true

func getPawn(_role:int) -> CharacterPawn:
	if(!roleToPawn.has(_role)):
		return null
	return roleToPawn[_role]

func getChar(_role:int) -> BaseCharacter:
	if(!roleToPawn.has(_role)):
		return null
	return roleToPawn[_role].getCharacter()

func getInventory(_role:int) -> Inventory:
	var theChar := getChar(_role)
	if(!theChar):
		return null
	return theChar.inventory

func getCharID(_role:int) -> String:
	if(!roleToPawn.has(_role)):
		return ""
	return roleToPawn[_role].getCharID()

func getRoleOf(_pawn:CharacterPawn) -> int:
	if(!pawnToRole.has(_pawn)):
		return -1
	return pawnToRole[_pawn]

const TALK_DELAY:float = 2.0
func pushDelay(_delay:float = TALK_DELAY):
	interactionQueue.append([QueueEntry.Delay, _delay])

func pushSayRaw(_role:int, _text:String, _talkGesture:int = TalkGesture.Chat):
	interactionQueue.append([QueueEntry.SayRaw, _role, _text, _talkGesture])
	pushDelay()

func pushSay(_role:int, _text:String, _roleTarget:int = -1, _args:Dictionary[String, Variant] = {}, _talkGesture:int = TalkGesture.Chat):
	interactionQueue.append([QueueEntry.Say, _role, _text, _roleTarget, _args, _talkGesture])
	pushDelay()

func pushSayNoDelay(_role:int, _text:String, _roleTarget:int = -1, _args:Dictionary[String, Variant] = {}, _talkGesture:int = TalkGesture.Chat):
	interactionQueue.append([QueueEntry.Say, _role, _text, _roleTarget, _args, _talkGesture])

func pushLookAt(_role1:int, _role2:int):
	interactionQueue.append([QueueEntry.LookAt, _role1, _role2])

func pushStopLookAt(_role1:int):
	interactionQueue.append([QueueEntry.StopLookAt, _role1])
	
func pushStopInteraction():
	interactionQueue.append([QueueEntry.StopInteraction])
	
func pushAddAffection(_role1:int, _role2:int, _amount:float):
	interactionQueue.append([QueueEntry.AddAffection, _role1, _role2, _amount])
	
#func pushAddSocialEvent(_roleStarter:int, _roleTarget:int, _event:String, _outcome:int, _affection):
	#interactionQueue.append([QueueEntry.AddAffection, _role1, _role2, _amount])

func pushEvent(_eventID:String, _args:Array = []):
	interactionQueue.append([QueueEntry.Event, _eventID, _args])

func pushSetState(_state:String):
	interactionQueue.append([QueueEntry.SetState, _state])

func pushSocialEnd(_status:int = SocialInteractionHandler.STATUS_AGREE):
	interactionQueue.append([QueueEntry.SocialInteractionEnd, _status])

func pushSocialDenied():
	interactionQueue.append([QueueEntry.SocialInteractionDeny])

# Just shows text above the target's head
func pushSocialShowSuccess():
	interactionQueue.append([QueueEntry.SocialInteractionShowSuccess])

func clearPushQueue():
	interactionQueue.clear()

func onQueueEvent(_eventID:String, _args:Array):
	pass

func getState() -> String:
	return state

func setState(_newState:String): #, _doReplan:bool = true
	var oldState:String = state
	elapsedTime = 0.0
	timeoutTime = 0.0
	state = _newState
	#if(_doReplan):
	replan()
	if(state != oldState):
		clearUICategory()

func replan():
	for thePawn in pawnToRole:
		thePawn.ai.onInteractionStateChange(self)

func processQueue(_dt:float):
	while(!interactionQueue.is_empty()):
		var theEntry:Array = interactionQueue.front()
		var theType:int = theEntry[0]
		
		match theType:
			QueueEntry.Delay:
				theEntry[1] -= _dt
				if(theEntry[1] <= 0.0):
					interactionQueue.pop_front()
				break
			QueueEntry.SayRaw:
				sayText(theEntry[1], theEntry[2], theEntry[3])
				interactionQueue.pop_front()
			QueueEntry.Say:
				say(theEntry[1], theEntry[2], theEntry[3], theEntry[4], theEntry[5])
				interactionQueue.pop_front()
			QueueEntry.Event:
				onQueueEvent(theEntry[1], theEntry[2])
				interactionQueue.pop_front()
			QueueEntry.SetState:
				setState(theEntry[1])
				interactionQueue.pop_front()
			QueueEntry.LookAt:
				lookAt(theEntry[1], theEntry[2], theEntry[3] if theEntry.size() > 3 else false)
				interactionQueue.pop_front()
			QueueEntry.StopLookAt:
				stopLookAt(theEntry[1])
				interactionQueue.pop_front()
			QueueEntry.StopInteraction:
				stopInteraction()
				interactionQueue.pop_front()
			QueueEntry.AddAffection:
				addAffection(theEntry[1], theEntry[2], theEntry[3])
				interactionQueue.pop_front()
			QueueEntry.SocialInteractionEnd:
				socialInteractionEnd()
				interactionQueue.pop_front()
			QueueEntry.SocialInteractionDeny:
				socialInteractionEndDeny()
				interactionQueue.pop_front()
			QueueEntry.SocialInteractionShowSuccess:
				showInteractionSuccess()
				interactionQueue.pop_front()
			_:
				assert(false, "BAD QUEUE ENTRY TYPE")
				interactionQueue.pop_front()
	
func interuptAction(_id:String, _name:String, _score:float) -> Dictionary:
	return {
		id = _id,
		name = _name,
		score = _score,
	}
	
#, _target:int #needed?
#func action(_id:String, _name:String, _score:float) -> Dictionary:
	#return {
		#id = _id,
		#name = _name,
		#score = _score,
		##targetRole = _target,
	#}
func action(_id:String, _name:String, _score:float = 0.0) -> InteractionAction:
	return InteractionAction.create(_id, _name).setScore(_score)

func stopInteraction():
	if(wasDeleted || !GM.IS):
		return
	if(parentInteraction):
		parentInteraction.stopSubInteraction()
		return
	GM.IS.removeInteraction(self)

func stopSubInteraction():
	if(!subInteraction):
		return
	subInteraction.onEndFinal()
	var theInteraction := subInteraction
	subInteraction = null
	#theInteraction.onEndFinal()
	onSubInteractionEnd(theInteraction)
	theInteraction.parentInteraction = null
	theInteraction.wasDeleted = true
	replan()

func onSubInteractionEnd(_interaction:InteractionBase):
	pass

func isCharIDInvolved(_charID:String) -> bool:
	var thePawn := GM.pawnRegistry.getPawn(_charID)
	if(!thePawn):
		return false
	return pawnToRole.has(thePawn)

func isPawnInvolved(_pawn:CharacterPawn) -> bool:
	return pawnToRole.has(_pawn)

func getXSayLines(_amount:int, _roleSay:int, _reaction:String, _roleTarget:int = -1, _args:Dictionary[String, Variant] = {}) -> Array[String]:
	var thePawn := getPawn(_roleSay)
	if(!thePawn):
		return []
	var theContext := ReactionSystem.ReactionContext.new()
	theContext.main = thePawn.getCharacter()
	theContext.target = getPawn(_roleTarget).getCharacter() if _roleTarget >= 0 else null
	theContext.args = _args
	var theReactions := GM.main.reactionSystem.generateXReactions(_reaction, theContext, _amount)
	if(theReactions.is_empty()):
		return []
	var theLines:Array[String]
	for theReaction in theReactions:
		theLines.append(theReaction.line)
	return theLines

func getSay(_roleSay:int, _reaction:String, _roleTarget:int = -1, _args:Dictionary[String, Variant] = {}) -> String:
	var thePawn := getPawn(_roleSay)
	if(!thePawn):
		return _reaction
	var theContext := ReactionSystem.ReactionContext.new()
	theContext.main = thePawn.getCharacter()
	theContext.target = getPawn(_roleTarget).getCharacter() if _roleTarget >= 0 else null
	theContext.args = _args
	var theReaction := GM.main.reactionSystem.generateReaction(_reaction, theContext)
	if(!theReaction):
		Log.Printerr("# WRITE ME: "+_reaction+" #")
		return "#WRITE_ME: "+_reaction+"#"
	return theReaction.line

func say(_roleSay:int, _reaction:String, _roleTarget:int = -1, _args:Dictionary[String, Variant] = {}, _talkGesture:int = TalkGesture.Chat):
	sayText(_roleSay, getSay(_roleSay, _reaction, _roleTarget, _args), _talkGesture)

func sayText(_role:int, _text:String, _talkGesture:int = TalkGesture.Chat):
	#print(str(_role)+": "+_text)
	var thePawn := getPawn(_role)
	if(thePawn):
		thePawn.sayText(_text, _talkGesture)
	else:
		Log.error(str(id)+" NOT FOUND ROLE "+str(_role)+" TO SAY TEXT: "+str(_text))

func emoteText(_role:int, _text:String, _talkGesture:int = TalkGesture.None):
	var thePawn := getPawn(_role)
	if(thePawn):
		thePawn.emote(_text)
		if(_talkGesture != TalkGesture.None):
			thePawn.doTalkGesture(_talkGesture)
	else:
		Log.error(str(id)+" NOT FOUND ROLE "+str(_role)+" TO SAY TEXT: "+str(_text))

# Not multiplayer-synced
#func doTalkFaceAnim(_role:int, _len:float = 3.0):
	#var thePawn := getPawn(_role)
	#if(thePawn && thePawn.isDollSpawned()):
		#thePawn.getDoll().getDoll().doFaceTalkAnim(_len)

func doGesture(_role:int, _gestureID:String):
	var thePawn := getPawn(_role)
	if(thePawn):
		thePawn.playGesture(_gestureID)

func doTalkGesture(_role:int, _talkGesture:int = TalkGesture.Chat):
	var thePawn := getPawn(_role)
	if(thePawn):
		thePawn.doTalkGesture(_talkGesture)

func startAction(_role:int, actionID:String, args:Array = []):
	var thePawn:CharacterPawn = getPawn(_role)
	if(!thePawn):
		return
	var theAI:PawnAI = thePawn.getAI()
	theAI.startAction(actionID, args)

func stopAction(_role:int):
	var thePawn:CharacterPawn = getPawn(_role)
	if(!thePawn):
		return
	var theAI:PawnAI = thePawn.getAI()
	theAI.stopAction()

func startInteraction(_id:String, _roles:Dictionary, _args:Array = []):
	var rolesFinal:Dictionary[String, CharacterPawn] = {}
	for roleID in _roles:
		if(_roles[roleID] is int):
			rolesFinal[roleID] = getPawn(_roles[roleID])
		elif(_roles[roleID] is CharacterPawn):
			rolesFinal[roleID] = _roles[roleID]
		elif(_roles[roleID] is String):
			rolesFinal[roleID] = GM.pawnRegistry.getPawn(_roles[roleID])
	
	GM.IS.startInteraction(_id, rolesFinal, _args)

func getDistanceBetweenSquared(_role1:int, _role2:int) -> float:
	var pawn1:= getPawn(_role1)
	var pawn2:= getPawn(_role2)
	if(!pawn1 || !pawn2):
		return 99999.9
	return pawn1.global_position.distance_squared_to(pawn2.global_position)

func getDistanceBetween(_role1:int, _role2:int) -> float:
	var pawn1:= getPawn(_role1)
	var pawn2:= getPawn(_role2)
	if(!pawn1 || !pawn2):
		return 99999.9
	return pawn1.global_position.distance_to(pawn2.global_position)

func lookAt(_role1:int, _role2:int, lookBack:bool = false, _howLong:float = 5.0):
	var pawn1:= getPawn(_role1)
	var pawn2:= getPawn(_role2)
	if(!pawn1 || !pawn2):
		return
	var doll1:= pawn1.getDoll()
	var doll2:= pawn2.getDoll()
	if(doll1 && doll2):
		GM.dollHolder.askLookAtDoll(doll1, doll2, _howLong)
		if(lookBack):
			GM.dollHolder.askLookAtDoll(doll2, doll1, _howLong)

func stopLookAt(_role1:int):
	var pawn1:= getPawn(_role1)
	if(!pawn1):
		return
	var doll1:= pawn1.getDoll()
	if(doll1 && doll1.getDoll()):
		GM.dollHolder.askLookAtClear(doll1)

func thinkFor(_pawn:CharacterPawn, _action:AIAction2Base):
	if(subInteraction):
		subInteraction.thinkFor(_pawn, _action)
		return
	
	if(!pawnToRole.has(_pawn)):
		return
	var theRole := pawnToRole[_pawn]
	think(theRole, _pawn, _action)

func think(_role:int, _pawn:CharacterPawn, _action:AIAction2Base):
	pass

func onSubActionEndedFor(_pawn:CharacterPawn, _goalAction:AIAction2Base, _status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(subInteraction):
		return subInteraction.onSubActionEndedFor(_pawn, _goalAction, _status, _action, _args)
	if(!pawnToRole.has(_pawn)):
		return false
	var theRole := pawnToRole[_pawn]
	if(_status != AIAction2Base.STATUS_COMPLETED):
		return onSubActionFailed(theRole, _goalAction, _status, _action, _args)
	return onSubActionCompleted(theRole, _goalAction, _status, _action, _args)

func onSubActionCompleted(_role:int, _goalAction:AIAction2Base, _status:int, _action:AIAction2Base, _args:Array) -> bool:
	return false

func onSubActionFailed(_role:int, _goalAction:AIAction2Base, _status:int, _action:AIAction2Base, _args:Array) -> bool:
	stopInteraction()
	return true

func onAIEventFor(_pawn:CharacterPawn, _aiEvent:AIEvent) -> bool:
	if(subInteraction):
		if(subInteraction.onAIEventFor(_pawn, _aiEvent)):
			return true
	if(!pawnToRole.has(_pawn)):
		return false
	var theRole := pawnToRole[_pawn]
	return onAIEvent(theRole, _aiEvent)

func onAIEvent(_role:int, _aiEvent:AIEvent) -> bool:
	return false


func onActionResultFor(_pawn:CharacterPawn, _action:AIAction2Base, _status:int, _result:Array) -> bool:
	if(!pawnToRole.has(_pawn)):
		return false
	var theRole := pawnToRole[_pawn]
	return onActionResult(theRole, _pawn, _action, _status, _result)

func onActionResult(_role:int, _pawn:CharacterPawn, _action:AIAction2Base, _status:int, _result:Array) -> bool:
	return false

func onSubActionResult(_role:int, _pawn:CharacterPawn, _ai:PawnAI, _action:AIActionBase, _tag:String, _status:int, _result:Array):
	pass

func planFor(_pawn:CharacterPawn, _action:AIActionBase) -> AIPlan:
	if(subInteraction):
		return subInteraction.planFor(_pawn, _action)
	
	if(!pawnToRole.has(_pawn)):
		return null
	var theFuncName := getStateFunc("plan")
	if(has_method(theFuncName)):
		return call(theFuncName, pawnToRole[_pawn], _action)
	else:
		return plan(pawnToRole[_pawn], _action)

func plan(_role:int, _action:AIActionBase) -> AIPlan:
	return null

func onPlanCompletedFor(_pawn:CharacterPawn, _action:AIActionBase, _plan:AIPlan):
	if(subInteraction):
		return subInteraction.onPlanCompletedFor(_pawn, _action, _plan)

	if(!pawnToRole.has(_pawn)):
		return
	var theFuncName := getStateFunc("planDone")
	if(has_method(theFuncName)):
		call(theFuncName, pawnToRole[_pawn], _action, _plan)
	else:
		onPlanCompleted(pawnToRole[_pawn], _action, _plan)

func onPlanFailFor(_pawn:CharacterPawn, _action:AIActionBase, _plan:AIPlan, _failedAction:AIActionBase, _failStatus:int):
	if(subInteraction):
		return subInteraction.onPlanFailFor(_pawn, _action, _plan, _failedAction, _failStatus)

	if(!pawnToRole.has(_pawn)):
		return
	var theFuncName := getStateFunc("planFail")
	if(has_method(theFuncName)):
		call(theFuncName, pawnToRole[_pawn], _action, _plan, _failedAction, _failStatus)
	else:
		onPlanFail(pawnToRole[_pawn], _action, _plan, _failedAction, _failStatus)

func onPlanCompleted(_role:int, _action:AIActionBase, _plan:AIPlan):
	pass

func onPlanFail(_role:int, _action:AIActionBase, _plan:AIPlan, _failedAction:AIActionBase, _failStatus:int):
	pass

func isAnyoneInCombat() -> bool:
	for thePawn in pawnToRole:
		if(thePawn.isInCombat()):
			return true
	return false

func onGettingHitFor(_pawn:CharacterPawn, _attackContext:AttackContext) -> bool:
	if(subInteraction):
		if(subInteraction.onGettingHitFor(_pawn, _attackContext)):
			return true
	
	if(!pawnToRole.has(_pawn)):
		return false
	return onGettingHit(pawnToRole[_pawn], _attackContext)

func onGettingHit(_role:int, _attackContext:AttackContext) -> bool:
	#getPawn().combatAI.addEnemy(_attackContext.attacker)
	#startSubActionUnlessSameTag("Combat")
	return false

func isHandlingCombatFor(_pawn:CharacterPawn) -> bool:
	if(subInteraction):
		if(subInteraction.isHandlingCombatFor(_pawn)):
			return true
	
	if(!pawnToRole.has(_pawn)):
		return false
	return isHandlingCombat(pawnToRole[_pawn])

func isHandlingCombat(_role:int) -> bool:
	return false

func checkClose2(_role1:int, _role2:int, _dist:float = 5.0) -> bool:
	var thePawn1 := getPawn(_role1)
	var thePawn2 := getPawn(_role2)
	if(!thePawn1 || !thePawn2):
		return false
	if(thePawn1.global_position.distance_squared_to(thePawn2.global_position) <= _dist):
		return true
	return false

func checkTooFar(_dist:float = 7.0) -> bool:
	var allRoles:Array = roleToPawn.keys()
	if(allRoles.size() <= 1):
		return false
	var theDistSquared:float = _dist * _dist
	var theMainRole:int = allRoles.pop_front()
	var theMainPawn := getPawn(theMainRole)
	for _otherRole in allRoles:
		var theOtherPawn := getPawn(_otherRole)
		if(theMainPawn.global_position.distance_squared_to(theOtherPawn.global_position) > theDistSquared):
			return true
	return false

func checkTooFarAutoStop(_dist:float = 10.0) -> bool:
	if(checkTooFar(_dist)):
		stopInteraction()
		return true
	return false

func planFaceEachOther(_role1:int, _role2:int, _role:int, _action:AIActionBase) -> AIPlan:
	if(_role == _role1):
		return _action.makePlan().add("Face", [getPawn(_role2)])
	if(_role == _role2):
		return _action.makePlan().add("Face", [getPawn(_role1)])
	return null

func planApproachEachOther(_role1:int, _role2:int, _role:int, _action:AIActionBase) -> AIPlan:
	if(_role == _role1):
		return _action.makePlan().add("ApproachPawn", [getPawn(_role2)])
	if(_role == _role2):
		return _action.makePlan().add("ApproachPawn", [getPawn(_role1)])
	return null

func isInteractionQueueEmpty() -> bool:
	return interactionQueue.is_empty()

## How much time has passed since the start of the interaction or the last setState() call
func getElapsedTime() -> float:
	return elapsedTime

func addAffection(_role1:int, _role2:int, _am:float):
	var pawn1 := getPawn(_role1)
	var pawn2 := getPawn(_role2)
	if(!pawn1 || !pawn2):
		return
	pawn1.addAffection(pawn2, _am)

func addLust(_role1:int, _role2:int, _am:float):
	var pawn1 := getPawn(_role1)
	var pawn2 := getPawn(_role2)
	if(!pawn1 || !pawn2):
		return
	pawn1.addLust(pawn2, _am)

func addPowerBalance(_role1:int, _role2:int, _am:float):
	var pawn1:CharacterPawn = getPawn(_role1)
	var pawn2:CharacterPawn = getPawn(_role2)
	if(!pawn1 || !pawn2):
		return
	pawn1.addPowerBalance(pawn2, _am)

func addSmallText(_role:int, _text:String, _color:Color = Color.WHITE):
	var pawn1 := getPawn(_role)
	if(!pawn1):
		return
	pawn1.addSmallText(_text, _color)

func canDoSocialActionFinal(_c:SocialInteractionContext) -> bool:
	return false

func canDoSocialAction(_c:SocialInteractionContext) -> bool:
	return false

func getSocialActions(_c:SocialInteractionContext) -> Array[InteractionAction]:
	return []

func socialInteractionEnd():
	pass

func socialInteractionEndDeny():
	pass

func showInteractionSuccess():
	pass

func shouldAllowDelayedActionFor(_pawn:CharacterPawn, _action:ActionSystemEntry) -> bool:
	if(subInteraction):
		return subInteraction.shouldAllowDelayedActionFor(_pawn, _action)
	
	if(!pawnToRole.has(_pawn)):
		return false
	return shouldAllowDelayedAction(pawnToRole[_pawn], _action)

func shouldAllowDelayedAction(_role:int, _action:ActionSystemEntry) -> bool:
	return false

func onSexEngineResult(_result:SexEngineResult):
	pass

func pushSexEngineResult(_result:SexEngineResult):
	if(subInteraction):
		subInteraction.onSexEngineResult(_result)
		return
	
	onSexEngineResult(_result)

func sendAIGoalEvent(_role:int, _eventID:String, _args:Array = []):
	var thePawn := getPawn(_role)
	if(!thePawn):
		return
	thePawn.ai.goalHandler.handleInteractionEvent(self, _eventID, _args)

func isRoleAllowedToRecoverFromDefeat(_role:int) -> bool:
	return true

func isPawnAllowedToRecoverFromDefeat(_pawn:CharacterPawn) -> bool:
	if(!pawnToRole.has(_pawn)):
		return true
	return isRoleAllowedToRecoverFromDefeat(pawnToRole[_pawn])

func refreshDominance(_role:int, _roleDom:int):
	var thePawn := getPawn(_role)
	var theDomPawn := getPawn(_roleDom)
	if(!thePawn || !theDomPawn):
		return
	thePawn.submission.refreshDominanceOf(theDomPawn)

func isPlayer(_role:int) -> bool:
	var thePawn := getPawn(_role)
	if(thePawn.isControlledByAnyPlayer()):
		return true
	return false

func getAffection(_role1:int, _role2:int) -> float:
	var thePawn1 := getPawn(_role1)
	var thePawn2 := getPawn(_role2)
	if(!thePawn1 || !thePawn2):
		return 0.0
	return GM.main.relationshipSystem.getAffection(thePawn1.getCharID(), thePawn2.getCharID())

func addAnnoyanceMain(_mainAm:float):
	if(_mainAm > 0.0):
		getPawn(ROLE_MAIN).addAnnoyance(getPawn(ROLE_TARGET), _mainAm)
func addAnnoyanceTarget(_targetAm:float):
	if(_targetAm > 0.0):
		getPawn(ROLE_TARGET).addAnnoyance(getPawn(ROLE_MAIN), _targetAm)
func addAnnoyanceMainTarget(_mainAm:float, _targetAm:float):
	addAnnoyanceMain(_mainAm)
	addAnnoyanceTarget(_targetAm)

func canStartFight(_roleStarter:int, _roleTarget:int, _playerAlwaysCan:bool = true) -> bool:
	var _pawnStarter := getPawn(_roleStarter)
	var _pawnTarget := getPawn(_roleTarget)
	if(!_pawnStarter || !_pawnTarget):
		return false
	return _pawnStarter.canStartFight(_pawnTarget)

func doesSupportCombat() -> bool:
	return false

func addActionCooldown(_roleTarget:int, _roleMain:int, _cooldownID:String, _seconds:float = 600.0):
	GM.main.relationshipSystem.addActionCooldownPawns(getPawn(_roleTarget), getPawn(_roleMain), _cooldownID, _seconds)

func getActionCooldown(_roleTarget:int, _roleMain:int, _cooldownID:String) -> float:
	return GM.main.relationshipSystem.getActionCooldownPawns(getPawn(_roleTarget), getPawn(_roleMain), _cooldownID)

func hasActionCooldown(_roleTarget:int, _roleMain:int, _cooldownID:String) -> bool:
	return GM.main.relationshipSystem.getActionCooldownPawns(getPawn(_roleTarget), getPawn(_roleMain), _cooldownID) > 0.0

func isObeying(_roleSub:int, _roleDom:int) -> bool:
	var theSub:CharacterPawn = getPawn(_roleSub)
	var theDom:CharacterPawn = getPawn(_roleDom)
	if(!theSub || !theDom):
		return false
	return theSub.submission.isObeyingPawn(theDom)

# Clears the selected category of the UI
func clearUICategory():
	if(!subInteraction):
		return
	for _pawn:CharacterPawn in pawnToRole:
		GI.askPawnClearInteractUICategory(_pawn)

func addStatusEffect(_role:int, _effectID:String, _seconds:float, _args:Array = []):
	var theChar := getChar(_role)
	if(!theChar):
		return
	theChar.addStatusEffect(_effectID, _seconds, _args)

func removeStatusEffect(_role:int, _effectID:String):
	var theChar := getChar(_role)
	if(!theChar):
		return
	theChar.removeStatusEffect(_effectID)

func hasStatusEffect(_role:int, _effectID:String) -> bool:
	var theChar := getChar(_role)
	if(!theChar):
		return false
	return theChar.hasStatusEffect(_effectID)

func getTraitValueMult(_role:int, _traitValue:int) -> float:
	var thePawn:CharacterPawn = getPawn(_role)
	if(!thePawn):
		return 1.0
	return thePawn.getTraitValueMult(_traitValue)

func getTraitValueSum(_role:int, _traitValue:int) -> float:
	var thePawn:CharacterPawn = getPawn(_role)
	if(!thePawn):
		return 0.0
	return thePawn.getTraitValueSum(_traitValue)
