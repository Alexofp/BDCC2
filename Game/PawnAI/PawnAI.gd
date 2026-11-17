extends RefCounted
class_name PawnAI

const DEBUG_AI := true
const DEBUG_RELATIONSHIPS := false

var pawn:CharacterPawn
var vision:PawnVision
var actionHandler: AIActionHandler = AIActionHandler.new()

#var bigUpdateTime:float = 0.0 # Unused because processRare now called inside the pawn
#var nextBigUpdateAt:float = 1.0

var currentMoveTarget:Vector3
var shouldRunToTarget:bool = false
var shouldRunDistance:float = 5.0

var aiAction:AIActionBase
var lowestAIAction:AIActionBase

var goalHandler:AIGoalHandler = AIGoalHandler.new()

func saveData() -> Dictionary:
	return {
		cmt = currentMoveTarget,
		srtt = shouldRunToTarget,
		srd = shouldRunDistance,
		vision = vision.saveData(),
		goals = goalHandler.saveData(),
	}

# Must be loaded late
func loadData(_data:Dictionary):
	currentMoveTarget = SAVE.loadVec3(_data, "cmt")
	shouldRunToTarget = SAVE.loadBool(_data, "srtt")
	shouldRunDistance = SAVE.loadFloat(_data, "srd")
	vision.loadData(SAVE.loadDict(_data, "vision"))
	goalHandler.loadData(SAVE.loadDict(_data, "goals"))
	
	aiAction = null # Trying to save/load these is too much work. Might as well just let the goal give us a new action
	lowestAIAction = null
	#lowestAIAction = findLowestAIAction()
	
	#pawn.getNavAgent().target_position = currentMoveTarget
	stopWalking()

func _init() -> void:
	pass

func setPawn(_thePawn:CharacterPawn):
	assert(!pawn, "Pawn already assigned!")
	pawn = _thePawn
	goalHandler.setAI(self)
	actionHandler.setPawn(pawn)
	pawn.tree_exiting.connect(func():
		pawn = null
	)
	vision = PawnVision.new()
	vision.setPawn(_thePawn)

func getPawn() -> CharacterPawn:
	return pawn

func getDoll() -> DollController:
	if(!pawn):
		return null
	return pawn.getDoll()
	
func getNavAgent() -> NavigationAgent3D:
	if(!pawn):
		return null
	return pawn.getNavAgent()

func hasDoll() -> bool:
	return getDoll() != null

func goTowardsRaw(_pos:Vector3, _dt:float, shouldRun:bool=false):
	if(pawn.isControlledByAnyPlayer()):
		return
	pawn.goTowardsRaw(_pos, _dt, shouldRun)

func goTowards(_pos:Vector3, shouldRun:bool=false, _shouldRunDist:float = 5.0):
	shouldRunToTarget = shouldRun
	shouldRunDistance = _shouldRunDist
	
	if(currentMoveTarget.distance_squared_to(_pos) < 0.1 || !pawn):
		#pawn.getNavAgent().target_position = currentMoveTarget
		return
	
	currentMoveTarget = _pos
	pawn.getNavAgent().target_position = currentMoveTarget

func lookTowardsRaw(_pos:Vector3):
	if(pawn.isControlledByAnyPlayer()):
		return
	if(pawn.state.isControllingLookDir() || pawn.isDoingSex()):
		return
	var theDoll := pawn.getDoll()
	if(theDoll):
		theDoll.targetLookDir = _pos - theDoll.global_position

func stopWalking():
	var thePawn:CharacterPawn = getPawn()
	if(!thePawn):
		return
	goTowards(thePawn.global_position)
	#pawn.getNavAgent().target_position = getPawn().global_position
	#pawn.getNavAgent().set_velocity_forced(Vector3.ZERO)

func doJump():
	if(!pawn):
		return
	var theDoll := pawn.getDoll()
	if(!theDoll):
		return
	theDoll.doJump()

func processAI(_dt:float):
	if(!pawn):
		return
	#vision.processVision(_dt) # Called inside the pawn now
	if(pawn.isControlledByAnyPlayer() || pawn.isDoingSex()):
		#stopAction()
		actionHandler.stopAll()
		return
	
	if(pawn.isDollSpawned()):
		pawn.getDoll().reset_input()
	actionHandler.processHandler(_dt)
	#if(aiAction):
	#	aiAction.processActionFinal(_dt)
	#	checkAction()

	
	#bigUpdateTime += _dt # Called inside the pawn now
	#if(bigUpdateTime >= nextBigUpdateAt):
	#	nextBigUpdateAt = 1.0
	#	processRare(bigUpdateTime)
	#	bigUpdateTime = 0.0
	
	#if(!isPC):
	var theNavAgent:NavigationAgent3D = pawn.getNavAgent()

	#var current_agent_position: Vector3 = pawn.global_position
	var next_path_position: Vector3 = pawn.getNavAgentNextPathPosAvoidance()#theNavAgent.get_next_path_position()
	if theNavAgent.is_navigation_finished():
		return
	
	var theDist:float = pawn.global_position.distance_squared_to(currentMoveTarget)
	var _shouldRun:bool = false
	if(shouldRunToTarget && (theDist >= shouldRunDistance*shouldRunDistance)):
		_shouldRun = true
	
	goTowardsRaw(next_path_position, _dt, _shouldRun)
	#velocity = current_agent_position.direction_to(next_path_position) * movement_speed
	#move_and_slide()

func teleportToNextPathPosition() -> bool:
	var theNavAgent:NavigationAgent3D = pawn.getNavAgent()
	if theNavAgent.is_navigation_finished():
		return false
	var next_path_position: Vector3 = theNavAgent.get_next_path_position()
	pawn.teleport(next_path_position)
	return true

func processRare(_dt:float):
	if(pawn.isControlledByAnyPlayer()):
		stopAction()
		return
	if(pawn.isDefeated() && aiAction && aiAction.shouldTryToRecoverIfDefeated()):
		pawn.combatAI.recoverIfDefeated()
	
	actionHandler.processRare(_dt)
	
	#checkCombatMode()
	goalHandler.processRare(_dt)
	#var theTarget:DollController = GM.pcDoll
	#if(!theTarget):
		#return
	#
	#if(!aiAction):
		#startAction("GoTo", [theTarget.global_position])
		
	#var targetPos:Vector3 = theTarget.global_position
	#goTowards(targetPos, (pawn.global_position.distance_squared_to(currentMoveTarget) > 20.0))
	

func startAction(_id:String, _args:Array = []):
	var theAction:AIActionBase = GlobalRegistry.createAIAction(_id)
	if(!theAction):
		assert(false, "No ai action found: "+str(_id))
		return
	aiAction = theAction
	lowestAIAction = aiAction
	aiAction.setAI(self)
	aiAction.startFinal(_args)
	checkAction()

func checkAction():
	if(!aiAction):
		return
	if(!aiAction.hasEnded()):
		return
	stopAction()

func stopAction():
	if(!aiAction):
		return
	var theAction := aiAction
	aiAction = null
	lowestAIAction = null
	stopWalking()
	
	theAction.stopSubAction()
	theAction.onEnd()

func isDoingAction() -> bool:
	return aiAction != null

func isControlledByUs():
	return pawn.isControlledByUs()

func getActionID() -> String:
	if(!aiAction):
		return ""
	return aiAction.id

func isLeashed() -> bool:
	return !GM.leashSystem.getAllLeashesOfTargetNode(pawn).is_empty()

func getDebugText() -> String:
	var resultTexts:Array[String]
	
	#var theAction := aiAction
	#var preText:String = ""
	#while(theAction):
	#	resultTexts.append(preText+theAction.id+": "+theAction.getDebugText())
	#	preText += "-"
	#	theAction = theAction.subAction
	resultTexts.append_array(actionHandler.getDebugTexts())
	resultTexts.append(vision.getDebugString())
	
	return ""+Util.join(resultTexts, "\n")

func isSitting() -> bool:
	return !!GM.sitManager.getSeatOfPawn(getPawn())

func isDoingDelayedActions() -> bool:
	return !GM.actionSystem.getAllActionsOfUser(pawn).is_empty()

func onInteractionChange(_interaction:InteractionBase):
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventInteractionUpdate.create(_interaction))
	#if(!lowestAIAction):
	#	return
	#lowestAIAction.handleInteractionChangeFinal(_interaction)

func onInteractionStateChange(_interaction:InteractionBase):
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventInteractionUpdate.create(_interaction))
	#if(!lowestAIAction):
	#	return
	#lowestAIAction.handleInteractionStateChangeFinal(_interaction)

func onGettingHit(_attack:AttackContext):
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventGotHit.create(_attack))
	#if(!lowestAIAction):
	#	return
	#lowestAIAction.onGettingHitFinal(_attack)

#func checkCombatMode():
#	if(getPawn().isControlledByAnyPlayer()):
#		return
#	if(!lowestAIAction):
#		getPawn().exitCombatMode()
#		return
#	if(lowestAIAction.shouldBeInCombatMode()):
#		getPawn().enterCombatMode()
#	else:
#		getPawn().exitCombatMode()

func isPlayer() -> bool:
	return pawn.isControlledByAnyPlayer()

func reactDelayedAction(_action:ActionSystemEntry):
	if(isPlayer()):
		return
	var theTarget := _action.getTargetSpecific(pawn)
	if(!theTarget):
		return
	
	# interaction check
	var interactionAllow:bool = false
	var theInteraction := pawn.getInteraction()
	if(theInteraction):
		interactionAllow = theInteraction.shouldAllowDelayedActionFor(pawn, _action)
	
	# pawn ai goal check
	var goalAllow:bool = false
	for theGoal in goalHandler.goals:
		if(theGoal.shouldAllowDelayedAction(_action)):
			goalAllow = true
			break
	
	Log.Print("DECISION!!!")
	
	# Allowing it
	if(interactionAllow || goalAllow || pawn.shouldObey(_action.user)):
		theTarget.decideAllow()
		return
	
	theTarget.decideDeny()
	
	
	if(pawn.addAnnoyanceOrAddEnemy(_action.user, 0.7)):
		#pawn.combatAI.addEnemy(_action.user)
		pawn.sayReaction("AnnoyedStartFight", TalkGesture.None, _action.user)
		pass
	else:
		GM.main.interactionSystem.startInteraction("Annoyed", {
			main = pawn,
			target = _action.user,
		})

func getActionThatHandlesCombat() -> AIActionBase:
	if(!lowestAIAction):
		return null
	var theAction := lowestAIAction
	while(theAction):
		if(theAction.isHandlingCombat()):
			return theAction
		theAction = theAction.parentAction
	return null

func findLowestAIAction() -> AIActionBase:
	var theAction:AIActionBase = aiAction
	while(theAction && theAction.subAction):
		theAction = theAction.subAction
	return theAction

func onCurrentAIGoalSwitch(_goal:AIGoalBase):
	#var _newGoal := goalHandler.getCurrentGoal()
	
	#if(aiAction):
	#	aiAction.replan()
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventGoalSwitch.create(_goal))

#Social: Send this to the interactions/ai-goals?
func onDefeated(_cause:DefeatCause):
	pass

func onSeeNewPawn(_thePawn:CharacterPawn):
	goalHandler.onSeeNewPawn(_thePawn)

func onDelayedActionEnd(_entry:ActionSystemEntry, _res:bool):
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventDelayedActionEnded.create(_entry, _res))
