extends RefCounted
class_name PawnAI

const DEBUG_AI := true
const DEBUG_RELATIONSHIPS := false

var pawn:CharacterPawn
var vision:PawnVision
var actionHandler: AIActionHandler = AIActionHandler.new()

#var bigUpdateTime:float = 0.0 # Unused because processRare now called inside the pawn
#var nextBigUpdateAt:float = 1.0

var goingToMoveTarget:bool = false
var currentMoveTarget:Vector3
var shouldRunToTarget:bool = false
var shouldRunDistance:float = 5.0

var goalHandler:AIGoalHandler = AIGoalHandler.new()

func saveData() -> Dictionary:
	return {
		gmt = goingToMoveTarget,
		cmt = currentMoveTarget,
		srtt = shouldRunToTarget,
		srd = shouldRunDistance,
		vision = vision.saveData(),
		goals = goalHandler.saveData(),
	}

# Must be loaded late
func loadData(_data:Dictionary):
	goingToMoveTarget = SAVE.loadBool(_data, "gmt")
	currentMoveTarget = SAVE.loadVec3(_data, "cmt")
	shouldRunToTarget = SAVE.loadBool(_data, "srtt")
	shouldRunDistance = SAVE.loadFloat(_data, "srd")
	vision.loadData(SAVE.loadDict(_data, "vision"))
	goalHandler.loadData(SAVE.loadDict(_data, "goals"))
	
	if(goingToMoveTarget):
		pawn.getNavAgent().target_position = currentMoveTarget
	else:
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

func goTowards(_pos:Vector3, shouldRun:bool=false, _shouldRunDist:float = 5.0, _stopDistance:float = 1.0):
	shouldRunToTarget = shouldRun
	shouldRunDistance = _shouldRunDist
	
	if(currentMoveTarget.distance_squared_to(_pos) < 0.1 || !pawn):
		#pawn.getNavAgent().target_position = currentMoveTarget
		goingToMoveTarget = true
		return
	
	goingToMoveTarget = true
	currentMoveTarget = _pos
	pawn.getNavAgent().target_desired_distance = _stopDistance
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
	thePawn.getNavAgent().get_next_path_position() # To make it update
	goingToMoveTarget = false
	#pawn.getNavAgent().target_position = getPawn().global_position
	#pawn.getNavAgent().set_velocity_forced(Vector3.ZERO)

func isMoveTargetReachable() -> bool:
	if(!goingToMoveTarget):
		return true
	return pawn.getNavAgent().is_target_reachable()

func isMoveTargetReached() -> bool:
	if(!goingToMoveTarget):
		return true
	return pawn.getNavAgent().is_navigation_finished()#is_target_reached()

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
		actionHandler.stopAll()
		return
	
	if(pawn.isDollSpawned()):
		pawn.getDoll().reset_input()
	actionHandler.processHandler(_dt)
	
	#if(!isPC):
	var theNavAgent:NavigationAgent3D = pawn.getNavAgent()

	#var current_agent_position: Vector3 = pawn.global_position
	var next_path_position: Vector3 = pawn.getNavAgentNextPathPosAvoidance()#theNavAgent.get_next_path_position()
	if theNavAgent.is_navigation_finished():
		goingToMoveTarget = false
		return
	
	var theDist:float = pawn.global_position.distance_squared_to(currentMoveTarget)
	var _shouldRun:bool = false
	if(shouldRunToTarget && (theDist >= shouldRunDistance*shouldRunDistance)):
		_shouldRun = true
	
	goTowardsRaw(next_path_position, _dt, _shouldRun)

func teleportToNextPathPosition() -> bool:
	var theNavAgent:NavigationAgent3D = pawn.getNavAgent()
	if theNavAgent.is_navigation_finished():
		return false
	var next_path_position: Vector3 = theNavAgent.get_next_path_position()
	pawn.teleport(next_path_position)
	return true

func processRare(_dt:float):
	if(pawn.isControlledByAnyPlayer() || pawn.isDoingSex()):
		#actionHandler.stopAll()
		return
	goalHandler.processRare(_dt)
	actionHandler.processRare(_dt)
	processUseItems(_dt)

# Called every 10 seconds or so
func processVeryRare(_dt:float):
	goalHandler.processVeryRare(_dt)

func isControlledByUs():
	return pawn.isControlledByUs()

func isLeashed() -> bool:
	return pawn.isLeashedByAnyone()

func getDebugText() -> String:
	var resultTexts:Array[String]
	
	resultTexts.append_array(actionHandler.getDebugTexts())
	resultTexts.append(vision.getDebugString())
	
	return ""+Util.join(resultTexts, "\n")

func isSitting() -> bool:
	return pawn.isSittingSomewhere()

func isDoingDelayedActions() -> bool:
	return pawn.isDoingAnyDelayedActions()

func onInteractionChange(_interaction:InteractionBase):
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventInteractionUpdate.create(_interaction))

func onInteractionStateChange(_interaction:InteractionBase):
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventInteractionUpdate.create(_interaction))

func onGettingHit(_attack:AttackContext):
	if(!Network.isServer()):
		return
	actionHandler.sendAIEventUpTheChain(AIEventGotHit.create(_attack))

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
		actionHandler.setInterruptAction(AIAction.annoyedAt(_action.user))
		#Social: Do an interrupt ai action instead?
		#GM.main.interactionSystem.startInteraction("Annoyed", {
		#	main = pawn,
		#	target = _action.user,
		#})

func onCurrentAIGoalSwitch(_goal:AIGoalBase):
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
	goalHandler.onDelayedActionEnd(_entry, _res)
	actionHandler.sendAIEventUpTheChain(AIEventDelayedActionEnded.create(_entry, _res))

func onAction(_action:PawnActionBase, _context:PawnActionContext):
	if(!Network.isServer()):
		return
	goalHandler.onAction(_action, _context)

func processUseItems(_dt:float):
	var theInv:Inventory = pawn.getInventory()
	if(!theInv || theInv.aiCheckedItems.is_empty() || pawn.isDoingSomething() || pawn.isDoingSex()):
		return
	
	#var totalScore:float = 0.0
	var maxScore:float = 0.0
	var possibleActions:Array = []
	var possibleScores:Array[float] = []
	
	var theContext:ItemUseContext = ItemUseContext.makeSelf(getPawn())
	
	for theItem:ItemBase in theInv.aiCheckedItems:
		var theActions:Array[Dictionary] = theItem.getItemActionsFinal(theContext)
		
		for theActionEntry:Dictionary in theActions:
			if(theItem.canDoItemActionReason(theContext, theActionEntry) != ItemBase.ITEM_USE_OK):
				continue
			var theScore:float = theActionEntry.get(ItemBase.A_AI_SCORE, 0.0)
			theScore = theItem.getItemActionAIScore(theContext, theActionEntry.get(ItemBase.A_ACTION, ""), theScore, theActionEntry)
			if(theScore <= 0.0):
				continue
			#totalScore += theScore
			maxScore = maxf(theScore, maxScore)
			
			possibleActions.append([theItem, theActionEntry])
			possibleScores.append(theScore)
	
	if(possibleActions.is_empty()):
		return
	#if(totalScore < 1.0 && !RNG.chance(totalScore*100.0)):
	if(maxScore < 1.0 && !RNG.chance(maxScore*100.0)):
		return
	var thePickedActionAndItemEntry:Array = RNG.pickWeighted(possibleActions, possibleScores)
	var theItem:ItemBase = thePickedActionAndItemEntry[0]
	var thePickedActionEntry:Dictionary = thePickedActionAndItemEntry[1]
	
	theItem.tryDoItemAction(theContext, thePickedActionEntry)
